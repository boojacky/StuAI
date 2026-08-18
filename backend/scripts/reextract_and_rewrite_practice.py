"""Re-extract textbook text for existing courses, then rewrite practice only.

Usage (in backend container or local with DATABASE_URL):
  python -m scripts.reextract_and_rewrite_practice
  python scripts/reextract_and_rewrite_practice.py [--course-id UUID] [--skip-rewrite]
"""

from __future__ import annotations

import argparse
import asyncio
import uuid
from pathlib import Path
from typing import Any, Dict, List, Optional
from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.orm.attributes import flag_modified

from app.core.db import get_session_factory
from app.models.base import utcnow_naive
from app.models.course import Course, CourseChapter, CourseExercise
from app.services.course_generation_service import (
    build_source_outline,
    excerpt_for_chapter,
    generate_chapter_exercises,
    is_thin_or_seed_source,
    resolve_chapter_foci,
)
from app.services.course_rag_service import index_course_source_text, retrieve_textbook_snippets
from app.services.pdf_extract_service import (
    extract_pdf_text,
    is_usable_textbook_text,
    textbook_text_quality,
)

SOURCE_STORE_CHARS = 180_000
SUPPORTED_EXTS = {".pdf", ".txt", ".md", ".docx", ".pptx", ".html", ".htm", ".xml"}


def _extension(name: str) -> str:
    return Path(name).suffix.lower()


def _collect_files(protected: Path) -> List[Path]:
    if not protected.exists():
        return []
    if protected.is_file():
        return [protected] if _extension(protected.name) in SUPPORTED_EXTS else []
    files = sorted(
        p for p in protected.rglob("*") if p.is_file() and _extension(p.name) in SUPPORTED_EXTS
    )
    # If a PDF already has a companion .ocr.txt / .txt, prefer the text and skip slow OCR.
    text_stems = {
        p.stem.replace(".ocr", "").lower()
        for p in files
        if _extension(p.name) in {".txt", ".md"} and p.stat().st_size > 500
    }
    filtered: List[Path] = []
    for path in files:
        if _extension(path.name) == ".pdf":
            stem = path.stem.lower()
            if stem in text_stems or f"{stem}.ocr" in {p.stem.lower() for p in files if p.suffix.lower() == ".txt"}:
                print(f"  skip pdf OCR (text companion exists): {path.name}")
                continue
        filtered.append(path)
    return filtered or files


def _extract_one(path: Path) -> tuple[str, Dict[str, Any]]:
    ext = _extension(path.name)
    if ext == ".pdf":
        return extract_pdf_text(path)
    if ext in {".txt", ".md", ".html", ".htm", ".xml"}:
        text = path.read_text(encoding="utf-8", errors="ignore")
        return text, {"engine": "text", "char_count": len(text), "used_ocr": False}
    # Best-effort: reuse pdf helper only for pdf; others left empty here.
    return "", {"engine": "unsupported", "char_count": 0, "used_ocr": False}


async def reextract_course(db, course: Course) -> Dict[str, Any]:
    protected = Path(course.protected_file_path or "")
    files = _collect_files(protected)
    if not files:
        return {"ok": False, "error": f"no files under {protected}"}

    chunks: List[str] = []
    metas: List[Dict[str, Any]] = []
    for path in files:
        text, meta = await asyncio.to_thread(_extract_one, path)
        metas.append({"file": path.name, **meta})
        usable = is_usable_textbook_text(text) or (
            len(text.strip()) >= 200 and textbook_text_quality(text) >= 0.28
        )
        print(
            f"  file={path.name} engine={meta.get('engine')} chars={len(text)} "
            f"quality={round(textbook_text_quality(text), 3)} usable={usable} "
            f"ocr={meta.get('used_ocr')} pages_text={meta.get('pages_text')} pages_ocr={meta.get('pages_ocr')}"
        )
        if usable:
            prefix = f"# 文件：{path.name}\n\n" if len(files) > 1 else ""
            chunks.append(f"{prefix}{text.strip()}")

    if not chunks:
        return {"ok": False, "error": "extract produced no usable text", "files": metas}

    source_text = "\n\n---\n\n".join(chunks)[:SOURCE_STORE_CHARS]
    used_ocr = any(bool(m.get("used_ocr")) for m in metas)
    mode = "ocr" if used_ocr else "textbook_extract"
    thin = is_thin_or_seed_source(source_text)
    if thin:
        mode = "seed_template"

    layout = dict(course.ai_layout or {})
    layout["source_text"] = source_text
    layout["source_extraction"] = {
        "mode": mode,
        "is_thin": thin,
        "char_count": len(source_text),
        "files": metas,
        "reextracted_at": utcnow_naive().isoformat(),
    }
    course.ai_layout = layout
    course.source_outline = build_source_outline(source_text)
    flag_modified(course, "ai_layout")
    flag_modified(course, "source_outline")
    await db.flush()
    indexed = await index_course_source_text(db, course.id, source_text)
    await db.commit()
    return {
        "ok": True,
        "mode": mode,
        "thin": thin,
        "chars": len(source_text),
        "indexed_chunks": indexed,
        "sample": source_text[:400],
        "files": metas,
    }


async def rewrite_practice_only(db, course: Course) -> Dict[str, Any]:
    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    source_text = str(layout.get("source_text") or "")
    chapters = (
        await db.execute(
            select(CourseChapter)
            .where(CourseChapter.course_id == course.id)
            .order_by(CourseChapter.order_index, CourseChapter.created_at)
        )
    ).scalars().all()

    results = []
    for chapter in chapters:
        foci = resolve_chapter_foci(chapter.title or "", chapter.key_points or [])
        excerpt = excerpt_for_chapter(source_text, chapter.title or "") if source_text else ""
        snippets: List[str] = []
        try:
            query = " ".join([chapter.title or "", *foci[:5]]).strip()
            hits = await retrieve_textbook_snippets(
                db,
                course.id,
                query,
                chapter_title=chapter.title,
                top_k=6,
            )
            snippets = [h.text for h in hits if getattr(h, "text", None)]
        except Exception as exc:
            print(f"  rag warn {chapter.title}: {exc}")

        print(
            f"  rewrite practice: {chapter.order_index} {chapter.title} "
            f"excerpt={len(excerpt)} snippets={len(snippets)} foci={foci[:3]}"
        )
        exercises = await generate_chapter_exercises(
            course_title=course.title or "",
            chapter_title=chapter.title or "",
            key_points=foci,
            source_excerpt=excerpt,
            textbook_snippets=snippets,
        )
        await db.execute(delete(CourseExercise).where(CourseExercise.chapter_id == chapter.id))
        saved = 0
        for idx, ex in enumerate(exercises or [], start=1):
            if not ex.get("stem"):
                continue
            meta_ex: Dict[str, Any] = {
                "source": "reextract-and-rewrite-practice",
                "version": "practice-v4-grounded",
            }
            if ex.get("explanation"):
                meta_ex["explanation"] = str(ex["explanation"]).strip()
            db.add(
                CourseExercise(
                    id=uuid.uuid4(),
                    course_id=course.id,
                    chapter_id=chapter.id,
                    item_type=str(ex.get("item_type") or "mcq")[:32],
                    stem=str(ex.get("stem")),
                    options=ex.get("options"),
                    answer_key=ex.get("answer_key"),
                    rubric=ex.get("rubric"),
                    hints=ex.get("hints") or [],
                    difficulty=int(ex.get("difficulty") or 2),
                    order_index=idx,
                    llm_generation_meta=meta_ex,
                )
            )
            saved += 1
        await db.commit()
        results.append({"chapter": chapter.title, "exercises": saved})
        print(f"  saved {saved} exercises for {chapter.title}")

    course.updated_at = utcnow_naive()
    await db.commit()
    return {"chapters": results}


async def main(course_id: Optional[str], skip_rewrite: bool) -> None:
    factory = await get_session_factory()
    async with factory() as db:
        query = select(Course).order_by(Course.created_at.desc())
        if course_id:
            query = select(Course).where(Course.id == UUID(course_id))
        courses = (await db.execute(query)).scalars().all()
        if not courses:
            raise SystemExit("no courses found")

        for course in courses:
            print("\n==== course", course.id, course.title, "====")
            print("protected:", course.protected_file_path)
            result = await reextract_course(db, course)
            print("reextract:", {k: v for k, v in result.items() if k != "sample"})
            if result.get("sample"):
                print("sample:", repr(result["sample"][:300]))
            if not result.get("ok"):
                print("SKIP rewrite — extract failed")
                continue
            if result.get("thin"):
                print("WARN: still thin after extract; practice may be weakly grounded")
            if skip_rewrite:
                print("skip rewrite as requested")
                continue
            rewrite = await rewrite_practice_only(db, course)
            print("rewrite:", rewrite)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--course-id", default=None)
    parser.add_argument("--skip-rewrite", action="store_true")
    args = parser.parse_args()
    asyncio.run(main(args.course_id, args.skip_rewrite))

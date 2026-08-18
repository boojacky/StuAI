"""OCR scanned textbook pages with progress, then rewrite course chapters."""

from __future__ import annotations

import asyncio
import time
import uuid
from pathlib import Path
from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.orm.attributes import flag_modified

from app.core.db import get_session_factory
from app.models.base import utcnow_naive
from app.models.course import Course, CourseChapter, CourseExercise
from app.services.course_generation_service import (
    build_source_outline,
    excerpt_for_chapter,
    generate_chapter_bundle,
    is_thin_or_seed_source,
)

COURSE_ID = UUID("d4907d29-624a-4214-b847-b11e5b15f06e")
PDF_PATH = Path(
    "/app/uploads/protected/courses/d4907d29-624a-4214-b847-b11e5b15f06e/"
    "概率论与数理统计_第五版_浙江大学-compressed.pdf"
)
OCR_TEXT_PATH = PDF_PATH.with_suffix(".ocr.txt")
SOURCE_STORE_CHARS = 180_000
# Cover front matter + early chapters; full 443-page OCR is too slow for one shot.
MAX_OCR_PAGES = 55
RENDER_SCALE = 1.35


def ocr_pdf_pages(path: Path, max_pages: int = MAX_OCR_PAGES) -> str:
    import fitz
    from rapidocr_onnxruntime import RapidOCR

    ocr = RapidOCR()
    doc = fitz.open(str(path))
    total = min(len(doc), max_pages)
    chunks: list[str] = []
    started = time.time()
    print(f"OCR start pages=0..{total - 1} of {len(doc)}")

    for index in range(total):
        page = doc[index]
        pix = page.get_pixmap(matrix=fitz.Matrix(RENDER_SCALE, RENDER_SCALE), alpha=False)
        result, _ = ocr(pix.tobytes("png"))
        lines = []
        if result:
            lines = [str(item[1]).strip() for item in result if len(item) > 1 and str(item[1]).strip()]
        if lines:
            chunk = "\n".join(lines)
            chunks.append(f"\n\n===== 第{index + 1}页 =====\n{chunk}")
        elapsed = time.time() - started
        print(
            f"page {index + 1}/{total} lines={len(lines)} "
            f"chars={sum(len(c) for c in chunks)} elapsed={elapsed:.0f}s",
            flush=True,
        )
        if sum(len(c) for c in chunks) >= SOURCE_STORE_CHARS:
            print("char budget reached, stop OCR")
            break

    doc.close()
    text = "\n".join(chunks).strip()
    OCR_TEXT_PATH.write_text(text, encoding="utf-8")
    print(f"OCR saved {OCR_TEXT_PATH} chars={len(text)}")
    return text


async def rewrite_course(text: str, *, used_ocr: bool) -> None:
    thin = is_thin_or_seed_source(text)
    mode = "seed_template" if thin or len(text.strip()) < 80 else ("ocr" if used_ocr else "textbook_extract")
    print("rewrite mode", mode, "thin", thin, "chars", len(text))

    factory = await get_session_factory()
    async with factory() as db:
        course = (await db.execute(select(Course).where(Course.id == COURSE_ID))).scalar_one()
        layout = dict(course.ai_layout or {})
        layout["source_text"] = text[:SOURCE_STORE_CHARS]
        layout["source_extraction"] = {
            "mode": mode,
            "is_thin": thin,
            "char_count": len(text),
            "files": [{"file": PDF_PATH.name, "engine": "rapidocr", "used_ocr": used_ocr, "char_count": len(text)}],
        }
        layout["generation_source"] = "deepseek-chapter-bundle"
        layout["template_version"] = "practice-v3"
        layout["summary"] = f"《{course.title}》基于上传教材 OCR 原文生成精讲、练习与题解。"
        course.ai_layout = layout
        course.protected_file_path = str(PDF_PATH.parent)
        course.source_file_name = PDF_PATH.name
        course.source_outline = build_source_outline(text if not thin else course.title)
        course.template_version = "practice-v3"
        course.description = layout["summary"]
        flag_modified(course, "ai_layout")
        flag_modified(course, "source_outline")
        await db.commit()

        chapters = (
            await db.execute(
                select(CourseChapter)
                .where(CourseChapter.course_id == COURSE_ID)
                .order_by(CourseChapter.order_index)
            )
        ).scalars().all()

        for chapter in chapters:
            excerpt = excerpt_for_chapter(text, chapter.title) if text else ""
            print(f"\n=== rewrite {chapter.order_index} {chapter.title} excerpt={len(excerpt)} ===", flush=True)
            bundle = await generate_chapter_bundle(
                course_title=course.title,
                chapter_title=chapter.title,
                order_index=int(chapter.order_index or 1),
                source_excerpt=excerpt,
                existing_summary=chapter.summary or "",
                existing_content=chapter.content or "",
                key_points=chapter.key_points or [],
            )
            chapter.summary = bundle.get("summary")
            chapter.content = bundle.get("content")
            chapter.learning_objectives = bundle.get("learning_objectives") or []
            chapter.key_points = bundle.get("key_points") or []
            chapter.activities = bundle.get("activities") or []
            chapter.estimated_minutes = int(bundle.get("estimated_minutes") or 45)

            await db.execute(delete(CourseExercise).where(CourseExercise.chapter_id == chapter.id))
            for idx, ex in enumerate(bundle.get("exercises") or [], start=1):
                if not ex.get("stem"):
                    continue
                meta_ex = {"source": "deepseek-chapter-bundle", "version": "practice-v3"}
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
            await db.commit()
            print("saved", chapter.title, "exercises", len(bundle.get("exercises") or []), flush=True)

        course.updated_at = utcnow_naive()
        await db.commit()
        print("DONE", flush=True)


async def main() -> None:
    if not PDF_PATH.exists():
        raise SystemExit(f"missing {PDF_PATH}")

    if OCR_TEXT_PATH.exists() and OCR_TEXT_PATH.stat().st_size > 2000:
        text = OCR_TEXT_PATH.read_text(encoding="utf-8")
        print("reuse cached OCR", OCR_TEXT_PATH, "chars", len(text))
    else:
        text = await asyncio.to_thread(ocr_pdf_pages, PDF_PATH, MAX_OCR_PAGES)

    await rewrite_course(text, used_ocr=True)


if __name__ == "__main__":
    asyncio.run(main())

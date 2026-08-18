"""Ingest textbook PDF into existing course, then rewrite chapters from extract."""

from __future__ import annotations

import asyncio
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
from app.services.pdf_extract_service import extract_pdf_text

COURSE_ID = UUID("d4907d29-624a-4214-b847-b11e5b15f06e")
PDF_PATH = Path(
    "/app/uploads/protected/courses/d4907d29-624a-4214-b847-b11e5b15f06e/"
    "概率论与数理统计_第五版_浙江大学-compressed.pdf"
)
SOURCE_STORE_CHARS = 180_000


async def main() -> None:
    if not PDF_PATH.exists():
        raise SystemExit(f"PDF missing: {PDF_PATH}")

    print("extracting", PDF_PATH, "size", PDF_PATH.stat().st_size)
    text, meta = await asyncio.to_thread(extract_pdf_text, PDF_PATH)
    print("extract_meta", meta)
    print("chars", len(text))
    print("sample", repr(text[:500]))

    thin = is_thin_or_seed_source(text)
    mode = "seed_template" if thin or len(text.strip()) < 80 else (
        "ocr" if meta.get("used_ocr") else "textbook_extract"
    )
    print("mode", mode, "thin", thin)

    factory = await get_session_factory()
    async with factory() as db:
        course = (await db.execute(select(Course).where(Course.id == COURSE_ID))).scalar_one()
        layout = dict(course.ai_layout or {})
        layout["source_text"] = (text or "")[:SOURCE_STORE_CHARS]
        layout["source_extraction"] = {
            "mode": mode,
            "is_thin": thin,
            "char_count": len(text or ""),
            "files": [{"file": PDF_PATH.name, **meta}],
        }
        layout["generation_source"] = "deepseek-chapter-bundle"
        layout["template_version"] = "practice-v3"
        course.ai_layout = layout
        course.protected_file_path = str(PDF_PATH.parent)
        course.source_file_name = PDF_PATH.name
        course.source_outline = build_source_outline(text or course.title)
        course.template_version = "practice-v3"
        flag_modified(course, "ai_layout")
        flag_modified(course, "source_outline")
        await db.commit()

        if thin or len(text.strip()) < 280:
            print("WARN: extract too thin; chapters will still regenerate from anchors")
        else:
            print("OK: textbook text stored; regenerating chapters from excerpts")

        chapters = (
            await db.execute(
                select(CourseChapter)
                .where(CourseChapter.course_id == COURSE_ID)
                .order_by(CourseChapter.order_index)
            )
        ).scalars().all()

        for chapter in chapters:
            excerpt = excerpt_for_chapter(text, chapter.title) if text else ""
            print(f"\n=== rewrite {chapter.order_index} {chapter.title} excerpt={len(excerpt)} ===")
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
                        id=__import__("uuid").uuid4(),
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
            print("saved chapter", chapter.title, "exercises", len(bundle.get("exercises") or []))

        course.updated_at = utcnow_naive()
        await db.commit()
        print("\nDONE mode=", mode, "chars=", len(text))


if __name__ == "__main__":
    asyncio.run(main())

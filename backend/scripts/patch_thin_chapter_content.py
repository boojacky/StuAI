"""One-shot: write rich textbook fallback into a thin chapter."""
from __future__ import annotations

import asyncio
import uuid

from app.core.db import get_session_factory
from app.models.course import CourseChapter
from app.services.chapter_latex import normalize_chapter_content_latex
from app.services.course_generation_service import (
    build_rich_chapter_fallback,
    is_thin_chapter_content,
)

CHAPTER_ID = uuid.UUID("1be58c7b-4dc7-42bf-8b47-50189c6a7200")


async def main() -> None:
    factory = await get_session_factory()
    async with factory() as db:
        chapter = await db.get(CourseChapter, CHAPTER_ID)
        if not chapter:
            print("chapter not found")
            return
        print("title:", chapter.title)
        print("before_thin:", is_thin_chapter_content(chapter.content or ""))
        print("before_len:", len(chapter.content or ""))
        content = normalize_chapter_content_latex(
            build_rich_chapter_fallback(chapter.title or "", chapter.key_points or [])
        )
        chapter.content = content
        chapter.summary = (
            f"围绕{chapter.title}，掌握分布函数、离散/连续分布与随机变量函数的分布。"
        )
        await db.commit()
        print("after_thin:", is_thin_chapter_content(content))
        print("after_len:", len(content))
        print("ok")


if __name__ == "__main__":
    asyncio.run(main())

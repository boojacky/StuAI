import asyncio
from sqlalchemy import select
from app.core.database import get_session
from app.models.course import Course
from app.services.course_rag_service import index_course_source_text


async def main():
    async with get_session() as db:
        result = await db.execute(select(Course))
        courses = list(result.scalars().all())
        total = 0
        for course in courses:
            layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
            text = str(layout.get("source_text") or "").strip()
            if not text:
                continue
            n = await index_course_source_text(
                db, course.id, text, source_file=course.source_file_name
            )
            total += n
            print(f"indexed {course.id}: {n} chunks")
        await db.commit()
        print(f"done, chunks={total}")


if __name__ == "__main__":
    asyncio.run(main())

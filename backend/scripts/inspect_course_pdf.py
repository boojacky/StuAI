"""Inspect course protected PDF and text extractability."""
from __future__ import annotations

import asyncio
from pathlib import Path
from uuid import UUID

from sqlalchemy import select, text

from app.core.db import get_session_factory
from app.models.course import Course

COURSE_ID = UUID("d4907d29-624a-4214-b847-b11e5b15f06e")


async def main() -> None:
    factory = await get_session_factory()
    async with factory() as db:
        course = (
            await db.execute(select(Course).where(Course.id == COURSE_ID))
        ).scalar_one()
        print("title:", course.title)
        print("protected:", course.protected_file_path)
        cols = (
            await db.execute(
                text(
                    "SELECT column_name FROM information_schema.columns "
                    "WHERE table_name='courses' ORDER BY ordinal_position"
                )
            )
        ).fetchall()
        print("course cols:", [c[0] for c in cols])

        p = Path(course.protected_file_path or "")
        print("path exists:", p.exists())
        if p.exists():
            files = sorted(p.rglob("*"))
            for f in files[:40]:
                if f.is_file():
                    print(f"  FILE {f} ({f.stat().st_size})")
                else:
                    print(f"  DIR  {f}")

            pdfs = [f for f in files if f.is_file() and f.suffix.lower() == ".pdf"]
            if pdfs:
                pdf = pdfs[0]
                try:
                    from pypdf import PdfReader

                    reader = PdfReader(str(pdf))
                    print("pages:", len(reader.pages))
                    sample = ""
                    for i, page in enumerate(reader.pages[:5]):
                        t = page.extract_text() or ""
                        print(f"page{i} chars:", len(t.strip()))
                        if t.strip() and not sample:
                            sample = t.strip()[:400]
                    print("sample:", repr(sample[:400]))
                except Exception as exc:
                    print("pypdf error:", exc)


if __name__ == "__main__":
    asyncio.run(main())

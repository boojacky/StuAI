"""Backfill exercise explanations for an existing course via DeepSeek."""

from __future__ import annotations

import asyncio
import json
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm.attributes import flag_modified

from app.core.config import settings
from app.core.db import get_session_factory
from app.models.course import Course, CourseChapter, CourseExercise
from app.services.llm_json_utils import parse_llm_json
from app.services.llm_service import LLMServiceFactory

COURSE_ID = UUID("d4907d29-624a-4214-b847-b11e5b15f06e")


def _create_llm():
    return LLMServiceFactory.create(
        api_base_url=settings.deepseek_base_url,
        api_key=settings.deepseek_api_key,
        model_name=settings.deepseek_model,
        timeout=90,
        max_tokens=1200,
        temperature=0.3,
    )


async def explain_one(service, exercise: CourseExercise, chapter_title: str) -> str:
    payload = {
        "chapter_title": chapter_title,
        "item_type": exercise.item_type,
        "stem": exercise.stem,
        "options": exercise.options,
        "answer_key": exercise.answer_key,
        "rubric": exercise.rubric,
        "rules": [
            "写一段中文题解（80-180字）：解题思路、关键步骤、为何正确",
            "使用 Unicode 数学符号，禁止 LaTeX",
            '只返回 JSON：{"explanation":"..."}',
        ],
    }
    raw, _ = await service.raw_completion(
        [
            {"role": "system", "content": "你是高校概率论助教，只输出题解 JSON。"},
            {"role": "user", "content": json.dumps(payload, ensure_ascii=False)},
        ],
        temperature=0.3,
        max_tokens=900,
        timeout_override=90,
        use_json_mode=True,
    )
    data = parse_llm_json(raw)
    if isinstance(data, dict):
        text = str(data.get("explanation") or "").strip()
        if text:
            return text
    return str(raw).strip()[:500]


async def main() -> None:
    if not settings.deepseek_api_key:
        raise SystemExit("DEEPSEEK_API_KEY missing")

    factory = await get_session_factory()
    service = _create_llm()
    updated = 0
    async with factory() as db:
        course = (await db.execute(select(Course).where(Course.id == COURSE_ID))).scalar_one()
        chapters = (
            await db.execute(
                select(CourseChapter)
                .where(CourseChapter.course_id == COURSE_ID)
                .order_by(CourseChapter.order_index)
            )
        ).scalars().all()
        chapter_map = {c.id: c.title for c in chapters}

        layout = dict(course.ai_layout or {})
        layout["source_extraction"] = {
            "mode": "seed_template",
            "is_thin": True,
            "char_count": len(str(layout.get("source_text") or "")),
            "files": [],
            "note": "原上传 PDF 未持久化/未抽出正文；内容按教材目录知识体系由 AI 编写。重新上传后可基于原文。",
        }
        course.ai_layout = layout
        flag_modified(course, "ai_layout")

        exercises = (
            await db.execute(select(CourseExercise).where(CourseExercise.course_id == COURSE_ID))
        ).scalars().all()

        for exercise in exercises:
            meta = dict(exercise.llm_generation_meta or {})
            if str(meta.get("explanation") or "").strip():
                continue
            title = chapter_map.get(exercise.chapter_id, course.title)
            try:
                explanation = await explain_one(service, exercise, title)
            except Exception as exc:
                print("fail", exercise.id, exc)
                continue
            if not explanation:
                continue
            meta["explanation"] = explanation
            meta["version"] = "practice-v3"
            exercise.llm_generation_meta = meta
            flag_modified(exercise, "llm_generation_meta")
            updated += 1
            print("ok", updated, title[:20], explanation[:40])

        await db.commit()
    print("updated_explanations", updated)


if __name__ == "__main__":
    asyncio.run(main())

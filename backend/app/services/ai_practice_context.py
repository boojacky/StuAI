"""
按当前学习进度解析刷题主题，并收集已做过的题干用于去重。
"""
from __future__ import annotations

import logging
from dataclasses import dataclass
from typing import List, Optional
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.learning_path import UserLearningPath
from app.models.subject import Attempt, ExerciseItem, Subject
from app.services.learning_path_models import LearningPath

logger = logging.getLogger(__name__)


@dataclass
class LearningPracticeContext:
    """从用户当前学习路线解析出的刷题上下文"""
    topic: str
    source_task_title: str
    source_task_id: str
    source_day: Optional[int] = None
    source_chapter_title: Optional[str] = None
    learning_path_id: Optional[str] = None
    learning_path_version: Optional[int] = None
    learning_path_version_name: Optional[str] = None
    preferred_question_type: str = "mcq"
    annotation: str = ""


_TASK_TYPE_TO_QUESTION = {
    "concept": "mcq",
    "exercise": "coding",
    "project": "short_answer",
    "review": "fill_blank",
}


def _preferred_type_for_subject(subject_key: str, task_type: str) -> str:
    """非编程学科不要默认出 coding。"""
    non_coding = {
        "advanced_math",
        "probability",
        "linear_algebra",
        "statistics",
        "ai_literacy",
    }
    mapped = _TASK_TYPE_TO_QUESTION.get(task_type, "mcq")
    if subject_key in non_coding and mapped == "coding":
        return "short_answer" if task_type == "exercise" else "mcq"
    if subject_key == "machine_learning" and mapped == "coding":
        return "mcq"
    return mapped


async def resolve_learning_practice_context(
    db: AsyncSession,
    user_id: UUID,
    subject_key: str,
) -> Optional[LearningPracticeContext]:
    """
    取用户当前学科激活学习路线中「第一个未完成任务」作为刷题主题。
    学到哪，就按哪一课出题。
    """
    stmt = select(UserLearningPath).where(
        UserLearningPath.user_id == user_id,
        UserLearningPath.subject_key == subject_key,
        UserLearningPath.is_active == True,  # noqa: E712
        UserLearningPath.archived_at.is_(None),
    )
    result = await db.execute(stmt)
    record = result.scalar_one_or_none()
    if not record or not record.data:
        return None

    try:
        path = LearningPath(**record.data)
    except Exception as exc:
        logger.warning("[AI Practice] 解析学习路线失败: %s", exc)
        return None

    current_day = path.current_day or 1
    # 优先当前天未完成任务，否则扫全路线找第一个未完成
    ordered_days = sorted(path.days or [], key=lambda d: d.day)
    candidate_days = [d for d in ordered_days if d.day >= current_day] + [
        d for d in ordered_days if d.day < current_day
    ]

    for day in candidate_days:
        for task in day.tasks or []:
            if task.completed:
                continue
            topic = (task.title or "").strip() or day.theme or path.goal
            return LearningPracticeContext(
                topic=topic,
                source_task_title=task.title,
                source_task_id=task.id,
                source_day=day.day,
                source_chapter_title=day.theme,
                learning_path_id=str(path.id),
                learning_path_version=record.version,
                learning_path_version_name=record.version_name,
                preferred_question_type=_preferred_type_for_subject(subject_key, task.type),
                annotation=f"{day.theme} · {task.title}" if day.theme else task.title,
            )

    # 全部完成：用最近一天主题继续刷巩固题
    if ordered_days:
        last = ordered_days[-1]
        last_task = (last.tasks or [None])[-1]
        topic = (last_task.title if last_task else None) or last.theme or path.goal
        return LearningPracticeContext(
            topic=topic,
            source_task_title=(last_task.title if last_task else last.theme) or topic,
            source_task_id=(last_task.id if last_task else f"day-{last.day}-review"),
            source_day=last.day,
            source_chapter_title=last.theme,
            learning_path_id=str(path.id),
            learning_path_version=record.version,
            learning_path_version_name=record.version_name,
            preferred_question_type="mcq",
            annotation=f"{last.theme} · 巩固练习" if last.theme else "巩固练习",
        )

    if path.goal:
        return LearningPracticeContext(
            topic=path.goal,
            source_task_title=path.goal,
            source_task_id=f"goal-{path.id}",
            learning_path_id=str(path.id),
            learning_path_version=record.version,
            learning_path_version_name=record.version_name,
            preferred_question_type="mcq",
            annotation=path.goal,
        )
    return None


async def get_recent_stems_for_user(
    db: AsyncSession,
    user_id: UUID,
    subject_key: str,
    *,
    topic_hint: Optional[str] = None,
    limit: int = 40,
) -> List[str]:
    """收集用户近期见过的题干，供 AI 去重。"""
    subject_result = await db.execute(select(Subject).where(Subject.key == subject_key))
    subject = subject_result.scalar_one_or_none()
    if not subject:
        return []

    # 优先：用户作答过的题
    attempted = await db.execute(
        select(ExerciseItem.stem)
        .join(Attempt, Attempt.exercise_item_id == ExerciseItem.id)
        .where(
            Attempt.user_id == user_id,
            ExerciseItem.subject_id == subject.id,
        )
        .order_by(Attempt.created_at.desc())
        .limit(limit)
    )
    stems = [s for s in attempted.scalars().all() if s]

    # 补充：同学科近期 AI 生成题（即使还没做）
    if len(stems) < limit:
        remaining = limit - len(stems)
        q = (
            select(ExerciseItem.stem)
            .where(ExerciseItem.subject_id == subject.id)
            .order_by(ExerciseItem.created_at.desc())
            .limit(remaining * 2)
        )
        if topic_hint:
            q = q.where(ExerciseItem.source_annotation.ilike(f"%{topic_hint[:40]}%"))
        extra = await db.execute(q)
        seen = {s.strip() for s in stems}
        for stem in extra.scalars().all():
            if stem and stem.strip() not in seen:
                stems.append(stem)
                seen.add(stem.strip())
            if len(stems) >= limit:
                break

    return stems[:limit]

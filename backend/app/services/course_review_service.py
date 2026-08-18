"""班级课程掌握度复习：间隔调度（借鉴 DeepTutor CONCEPT 序列）。"""

from __future__ import annotations

from datetime import datetime, timedelta
from typing import List, Optional
from uuid import UUID

from sqlalchemy import and_, delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.base import utcnow_naive
from app.models.course import Course, CourseAttempt, CourseChapter, CourseExercise, CourseReviewItem

# 单位：天。答对推进、答错回退；到顶后连续答对可视为掌握。
REVIEW_INTERVALS_DAYS = [0, 1, 3, 7, 14, 30]


def _clamp_index(index: int) -> int:
    return max(0, min(index, len(REVIEW_INTERVALS_DAYS) - 1))


def _next_review_at(interval_index: int, *, now: Optional[datetime] = None) -> datetime:
    now = now or utcnow_naive()
    days = REVIEW_INTERVALS_DAYS[_clamp_index(interval_index)]
    return now + timedelta(days=days)


async def apply_attempt_to_review(
    db: AsyncSession,
    *,
    user_id: UUID,
    course_id: UUID,
    chapter_id: UUID,
    exercise_id: UUID,
    is_correct: bool,
) -> Optional[CourseReviewItem]:
    """根据一次作答更新复习队列。答错入队/回退；答对推进；到顶后标记掌握。"""
    result = await db.execute(
        select(CourseReviewItem).where(
            and_(
                CourseReviewItem.user_id == user_id,
                CourseReviewItem.exercise_id == exercise_id,
            )
        )
    )
    item = result.scalar_one_or_none()
    now = utcnow_naive()

    if item is None:
        if is_correct:
            return None
        item = CourseReviewItem(
            user_id=user_id,
            course_id=course_id,
            chapter_id=chapter_id,
            exercise_id=exercise_id,
            interval_index=0,
            consecutive_correct=0,
            consecutive_wrong=1,
            review_count=0,
            next_review_at=now,
            last_result="wrong",
            mastered=False,
        )
        db.add(item)
        await db.flush()
        return item

    item.updated_at = now
    if is_correct:
        was_at_max = item.interval_index >= len(REVIEW_INTERVALS_DAYS) - 1
        item.consecutive_wrong = 0
        item.consecutive_correct += 1
        item.last_result = "correct"
        if item.consecutive_correct >= 2:
            item.interval_index = _clamp_index(item.interval_index + 2)
            item.consecutive_correct = 0
        else:
            item.interval_index = _clamp_index(item.interval_index + 1)
        item.next_review_at = _next_review_at(item.interval_index, now=now)
        # 已到最长间隔后再答对 → 视为掌握
        if was_at_max:
            item.mastered = True
            item.next_review_at = now + timedelta(days=3650)
    else:
        item.consecutive_correct = 0
        item.consecutive_wrong += 1
        item.last_result = "wrong"
        item.mastered = False
        item.interval_index = _clamp_index(item.interval_index - 1)
        if item.consecutive_wrong >= 2:
            item.interval_index = 0
            item.consecutive_wrong = 0
        item.next_review_at = now  # 错了马上可再练

    await db.flush()
    return item


async def record_review_submission(
    db: AsyncSession,
    *,
    item: CourseReviewItem,
    is_correct: bool,
) -> CourseReviewItem:
    item.review_count = int(item.review_count or 0) + 1
    await apply_attempt_to_review(
        db,
        user_id=item.user_id,
        course_id=item.course_id,
        chapter_id=item.chapter_id,
        exercise_id=item.exercise_id,
        is_correct=is_correct,
    )
    await db.refresh(item)
    return item


async def list_due_reviews(
    db: AsyncSession,
    user_id: UUID,
    *,
    limit: Optional[int] = None,
    course_id: Optional[UUID] = None,
    chapter_id: Optional[UUID] = None,
) -> List[CourseReviewItem]:
    now = utcnow_naive()
    conditions = [
        CourseReviewItem.user_id == user_id,
        CourseReviewItem.mastered.is_(False),
        CourseReviewItem.next_review_at <= now,
    ]
    if course_id is not None:
        conditions.append(CourseReviewItem.course_id == course_id)
    if chapter_id is not None:
        conditions.append(CourseReviewItem.chapter_id == chapter_id)
    query = (
        select(CourseReviewItem)
        .where(and_(*conditions))
        .order_by(CourseReviewItem.next_review_at.asc())
    )
    if limit is not None and limit > 0:
        query = query.limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def count_due_reviews(
    db: AsyncSession,
    user_id: UUID,
    *,
    course_id: Optional[UUID] = None,
    chapter_id: Optional[UUID] = None,
) -> int:
    from sqlalchemy import func

    now = utcnow_naive()
    conditions = [
        CourseReviewItem.user_id == user_id,
        CourseReviewItem.mastered.is_(False),
        CourseReviewItem.next_review_at <= now,
    ]
    if course_id is not None:
        conditions.append(CourseReviewItem.course_id == course_id)
    if chapter_id is not None:
        conditions.append(CourseReviewItem.chapter_id == chapter_id)
    result = await db.execute(select(func.count(CourseReviewItem.id)).where(and_(*conditions)))
    return int(result.scalar() or 0)


async def count_review_stats(db: AsyncSession, user_id: UUID) -> dict:
    """学情摘要：到期 / 队列中 / 已掌握。"""
    from sqlalchemy import func

    now = utcnow_naive()
    due = await count_due_reviews(db, user_id)
    queued_result = await db.execute(
        select(func.count(CourseReviewItem.id)).where(
            and_(
                CourseReviewItem.user_id == user_id,
                CourseReviewItem.mastered.is_(False),
            )
        )
    )
    mastered_result = await db.execute(
        select(func.count(CourseReviewItem.id)).where(
            and_(
                CourseReviewItem.user_id == user_id,
                CourseReviewItem.mastered.is_(True),
            )
        )
    )
    return {
        "due_count": due,
        "queued_count": int(queued_result.scalar() or 0),
        "mastered_count": int(mastered_result.scalar() or 0),
        "as_of": now.isoformat(),
    }


async def batch_review_stats_for_users(
    db: AsyncSession,
    user_ids: List[UUID],
    *,
    course_ids: Optional[List[UUID]] = None,
) -> dict:
    """
    教师端批量掌握度统计。
    返回:
      {
        "by_user": { user_id: {due_count, queued_count, mastered_count, weak_chapters: [...] } },
        "class_totals": {due_count, queued_count, mastered_count},
        "weak_chapters": [{chapter_id, chapter_title, open_count}]  # 班级 Top3
      }
    """
    from collections import defaultdict
    from sqlalchemy import case, func

    empty = {
        "by_user": {},
        "class_totals": {"due_count": 0, "queued_count": 0, "mastered_count": 0},
        "weak_chapters": [],
    }
    if not user_ids:
        return empty

    now = utcnow_naive()
    conditions = [CourseReviewItem.user_id.in_(user_ids)]
    if course_ids:
        conditions.append(CourseReviewItem.course_id.in_(course_ids))

    count_rows = await db.execute(
        select(
            CourseReviewItem.user_id,
            func.coalesce(
                func.sum(
                    case(
                        (
                            and_(
                                CourseReviewItem.mastered.is_(False),
                                CourseReviewItem.next_review_at <= now,
                            ),
                            1,
                        ),
                        else_=0,
                    )
                ),
                0,
            ).label("due_count"),
            func.coalesce(
                func.sum(case((CourseReviewItem.mastered.is_(False), 1), else_=0)),
                0,
            ).label("queued_count"),
            func.coalesce(
                func.sum(case((CourseReviewItem.mastered.is_(True), 1), else_=0)),
                0,
            ).label("mastered_count"),
        )
        .where(and_(*conditions))
        .group_by(CourseReviewItem.user_id)
    )

    by_user: dict = {}
    for user_id, due_count, queued_count, mastered_count in count_rows.all():
        by_user[user_id] = {
            "due_count": int(due_count or 0),
            "queued_count": int(queued_count or 0),
            "mastered_count": int(mastered_count or 0),
            "weak_chapters": [],
        }

    # 确保名单学生都有默认值
    for uid in user_ids:
        if uid not in by_user:
            by_user[uid] = {
                "due_count": 0,
                "queued_count": 0,
                "mastered_count": 0,
                "weak_chapters": [],
            }

    weak_rows = await db.execute(
        select(
            CourseReviewItem.user_id,
            CourseReviewItem.chapter_id,
            CourseChapter.title,
            func.count(CourseReviewItem.id).label("open_count"),
        )
        .select_from(CourseReviewItem)
        .join(CourseChapter, CourseChapter.id == CourseReviewItem.chapter_id)
        .where(and_(*conditions, CourseReviewItem.mastered.is_(False)))
        .group_by(CourseReviewItem.user_id, CourseReviewItem.chapter_id, CourseChapter.title)
    )

    class_chapter_counts: dict = defaultdict(int)
    class_chapter_titles: dict = {}
    user_chapters: dict = defaultdict(list)

    for user_id, chapter_id, title, open_count in weak_rows.all():
        count = int(open_count or 0)
        item = {
            "chapter_id": chapter_id,
            "chapter_title": title or "章节",
            "open_count": count,
        }
        user_chapters[user_id].append(item)
        class_chapter_counts[chapter_id] += count
        class_chapter_titles[chapter_id] = title or "章节"

    for user_id, items in user_chapters.items():
        items.sort(key=lambda x: -x["open_count"])
        by_user[user_id]["weak_chapters"] = items[:3]

    class_weak = [
        {
            "chapter_id": cid,
            "chapter_title": class_chapter_titles[cid],
            "open_count": class_chapter_counts[cid],
        }
        for cid in class_chapter_counts
    ]
    class_weak.sort(key=lambda x: -x["open_count"])

    totals = {
        "due_count": sum(v["due_count"] for v in by_user.values()),
        "queued_count": sum(v["queued_count"] for v in by_user.values()),
        "mastered_count": sum(v["mastered_count"] for v in by_user.values()),
    }
    return {
        "by_user": by_user,
        "class_totals": totals,
        "weak_chapters": class_weak[:3],
    }


async def backfill_from_wrong_attempts(db: AsyncSession, user_id: UUID) -> int:
    """把历史错题补进复习队列（仅尚未入队的）。"""
    existing = await db.execute(
        select(CourseReviewItem.exercise_id).where(CourseReviewItem.user_id == user_id)
    )
    have = {row[0] for row in existing.all()}

    result = await db.execute(
        select(CourseAttempt)
        .where(
            and_(
                CourseAttempt.user_id == user_id,
                CourseAttempt.is_correct.is_(False),
            )
        )
        .order_by(CourseAttempt.created_at.desc())
        .limit(200)
    )
    created = 0
    seen: set[UUID] = set()
    for attempt in result.scalars().all():
        if attempt.exercise_id in have or attempt.exercise_id in seen:
            continue
        seen.add(attempt.exercise_id)
        await apply_attempt_to_review(
            db,
            user_id=user_id,
            course_id=attempt.course_id,
            chapter_id=attempt.chapter_id,
            exercise_id=attempt.exercise_id,
            is_correct=False,
        )
        created += 1
    return created


def _public_options(options: Optional[list]) -> Optional[list]:
    """到期队列脱敏：去掉 is_correct，避免答题前泄题。"""
    if not isinstance(options, list):
        return options
    cleaned = []
    for opt in options:
        if not isinstance(opt, dict):
            cleaned.append(opt)
            continue
        cleaned.append(
            {
                "key": opt.get("key"),
                "label": opt.get("label"),
                "text": opt.get("text"),
            }
        )
    return cleaned


async def load_review_payloads(
    db: AsyncSession,
    items: List[CourseReviewItem],
    *,
    reveal_answers: bool = False,
    user_id: Optional[UUID] = None,
) -> List[dict]:
    if not items:
        return []
    exercise_ids = [i.exercise_id for i in items]
    chapter_ids = list({i.chapter_id for i in items})
    course_ids = list({i.course_id for i in items})
    owner_id = user_id or items[0].user_id

    exercises = {
        e.id: e
        for e in (
            await db.execute(select(CourseExercise).where(CourseExercise.id.in_(exercise_ids)))
        ).scalars().all()
    }
    chapters = {
        c.id: c
        for c in (
            await db.execute(select(CourseChapter).where(CourseChapter.id.in_(chapter_ids)))
        ).scalars().all()
    }
    courses = {
        c.id: c
        for c in (await db.execute(select(Course).where(Course.id.in_(course_ids)))).scalars().all()
    }

    # 最近一次错答，用来在复习卡上说明「为什么会出现在这里」
    last_wrong_by_exercise: dict[UUID, str] = {}
    wrong_attempts = (
        await db.execute(
            select(CourseAttempt)
            .where(
                and_(
                    CourseAttempt.user_id == owner_id,
                    CourseAttempt.exercise_id.in_(exercise_ids),
                    CourseAttempt.is_correct.is_(False),
                )
            )
            .order_by(CourseAttempt.created_at.desc())
        )
    ).scalars().all()
    for attempt in wrong_attempts:
        if attempt.exercise_id in last_wrong_by_exercise:
            continue
        text = (attempt.response or "").strip()
        if text:
            last_wrong_by_exercise[attempt.exercise_id] = text[:200]

    payloads: List[dict] = []
    for item in items:
        exercise = exercises.get(item.exercise_id)
        chapter = chapters.get(item.chapter_id)
        course = courses.get(item.course_id)
        if not exercise:
            continue
        explanation = None
        if isinstance(exercise.llm_generation_meta, dict):
            explanation = exercise.llm_generation_meta.get("explanation")
        exercise_payload = {
            "id": exercise.id,
            "item_type": exercise.item_type,
            "stem": exercise.stem,
            "options": exercise.options if reveal_answers else _public_options(exercise.options),
            "difficulty": exercise.difficulty,
            "order_index": exercise.order_index,
        }
        if reveal_answers:
            exercise_payload["answer_key"] = exercise.answer_key
            exercise_payload["rubric"] = exercise.rubric
            exercise_payload["hints"] = exercise.hints
            exercise_payload["explanation"] = explanation
        else:
            exercise_payload["answer_key"] = None
            exercise_payload["rubric"] = None
            exercise_payload["hints"] = None
            exercise_payload["explanation"] = None
        payloads.append(
            {
                "id": item.id,
                "course_id": item.course_id,
                "chapter_id": item.chapter_id,
                "exercise_id": item.exercise_id,
                "course_title": (course.title if course else "") or "班级课程",
                "chapter_title": (chapter.title if chapter else "") or "章节",
                "interval_index": item.interval_index,
                "next_review_at": item.next_review_at,
                "review_count": item.review_count,
                "last_wrong_response": last_wrong_by_exercise.get(item.exercise_id),
                "exercise": exercise_payload,
            }
        )
    return payloads


async def invalidate_chapter_reviews_for_rewrite(
    db: AsyncSession,
    *,
    course_id: UUID,
    chapter_id: UUID,
    course_title: str,
    chapter_title: str,
    actor_id: Optional[UUID] = None,
    class_scope: Optional[List[str]] = None,
) -> dict:
    """
    教师重写本章练习前调用：
    - 清空该章复习队列（旧题即将被删除，错题无法再练）
    - 通知课程开放班级的学生（不只「做过本章」的人），消除信息差

    策略说明：不把旧错题「迁移」到新题（题面已变，强行映射会判分错乱）。
    作答历史 course_attempts 也会随 exercise CASCADE 删除；学情以新练习为准。
    """
    from app.models.class_join import PlatformNotification
    from app.models.user import User

    review_rows = await db.execute(
        select(CourseReviewItem.user_id).where(CourseReviewItem.chapter_id == chapter_id)
    )
    review_user_ids = {row[0] for row in review_rows.all() if row[0]}

    # 优先用 attempt 表上的 chapter_id（即使旧题已换仍可能残留）；并兼容仅有 exercise 关联的记录
    attempt_rows = await db.execute(
        select(CourseAttempt.user_id).where(CourseAttempt.chapter_id == chapter_id)
    )
    attempt_user_ids = {row[0] for row in attempt_rows.all() if row[0]}

    class_user_ids: set = set()
    scope = [str(item).strip() for item in (class_scope or []) if str(item).strip()]
    if scope:
        class_rows = await db.execute(
            select(User.id).where(
                and_(
                    User.class_name.in_(scope),
                    User.role == "student",
                )
            )
        )
        class_user_ids = {row[0] for row in class_rows.all() if row[0]}
    else:
        # 未限定班级：至少通知本课有过作答的学生
        course_attempt_rows = await db.execute(
            select(CourseAttempt.user_id).where(CourseAttempt.course_id == course_id)
        )
        class_user_ids = {row[0] for row in course_attempt_rows.all() if row[0]}

    affected_user_ids = review_user_ids | attempt_user_ids | class_user_ids
    if actor_id:
        affected_user_ids.discard(actor_id)

    deleted_result = await db.execute(
        delete(CourseReviewItem).where(CourseReviewItem.chapter_id == chapter_id)
    )
    deleted_count = deleted_result.rowcount or 0

    title = "章节练习已更新"
    message = (
        f"老师更新了《{course_title}》·「{chapter_title}」的练习。"
        f"该章原错题复习已清空，请打开章节用新题再练。"
    )
    payload = {
        "course_id": str(course_id),
        "chapter_id": str(chapter_id),
        "course_title": course_title,
        "chapter_title": chapter_title,
        "cleared_review_count": int(deleted_count),
    }
    for user_id in sorted(affected_user_ids, key=str):
        db.add(
            PlatformNotification(
                recipient_id=user_id,
                actor_id=actor_id,
                notification_type="chapter_practice_rewritten",
                title=title,
                message=message[:500],
                payload=payload,
                is_read=False,
            )
        )

    return {
        "affected_students": len(affected_user_ids),
        "cleared_reviews": int(deleted_count),
    }

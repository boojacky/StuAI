"""课程相关站内通知：发布、互动课堂续补完成等。"""
from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any, Dict, Iterable, List, Optional, Set
from uuid import UUID

from sqlalchemy import and_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.class_join import PlatformNotification
from app.models.user import User

# 同一课程互动课堂更新通知的最短间隔，避免教师多次补选刷屏
CLASSROOM_NOTIFY_COOLDOWN = timedelta(hours=12)


def _class_scope_list(course) -> List[str]:
    value = getattr(course, "class_scope", None)
    if isinstance(value, list):
        return [str(item).strip() for item in value if str(item).strip()]
    return []


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _parse_iso(value: Any) -> Optional[datetime]:
    if not value or not isinstance(value, str):
        return None
    try:
        dt = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt


async def list_course_audience_student_ids(
    db: AsyncSession,
    *,
    course,
) -> Set[UUID]:
    """课程开放范围内的学生：有 class_scope 则按班；空 scope 表示全部学生可见。"""
    scope = _class_scope_list(course)
    query = select(User.id).where(User.role == "student")
    if scope:
        query = query.where(User.class_name.in_(scope))
    rows = await db.execute(query)
    return {row[0] for row in rows.all() if row[0]}


async def _fanout_notifications(
    db: AsyncSession,
    *,
    recipient_ids: Iterable[UUID],
    actor_id: Optional[UUID],
    notification_type: str,
    title: str,
    message: str,
    payload: Optional[Dict[str, Any]] = None,
) -> int:
    count = 0
    body = (message or "")[:500]
    heading = (title or "")[:200]
    data = payload or {}
    for user_id in sorted(set(recipient_ids), key=str):
        if actor_id and str(user_id) == str(actor_id):
            continue
        db.add(
            PlatformNotification(
                recipient_id=user_id,
                actor_id=actor_id,
                notification_type=notification_type,
                title=heading,
                message=body,
                payload=data,
                is_read=False,
            )
        )
        count += 1
    return count


async def notify_course_published(
    db: AsyncSession,
    *,
    course,
    actor_id: Optional[UUID],
) -> int:
    """教师首次发布课程时通知开放班级学生。"""
    recipients = await list_course_audience_student_ids(db, course=course)
    if not recipients:
        return 0
    title = "新课程已发布"
    message = f"老师发布了《{course.title}》，可以开始学习了。"
    payload = {
        "course_id": str(course.id),
        "course_title": str(course.title or ""),
    }
    return await _fanout_notifications(
        db,
        recipient_ids=recipients,
        actor_id=actor_id,
        notification_type="course_published",
        title=title,
        message=message,
        payload=payload,
    )


def _classroom_notify_allowed(course) -> bool:
    if str(getattr(course, "status", "") or "") != "published":
        return False
    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    last = _parse_iso(layout.get("last_classroom_student_notify_at"))
    if last and _utcnow() - last < CLASSROOM_NOTIFY_COOLDOWN:
        return False
    return True


def _mark_classroom_notified(course) -> None:
    layout = dict(course.ai_layout) if isinstance(course.ai_layout, dict) else {}
    layout["last_classroom_student_notify_at"] = _utcnow().isoformat()
    course.ai_layout = layout


async def notify_course_classrooms_updated(
    db: AsyncSession,
    *,
    course,
    actor_id: Optional[UUID],
    added_ready: int,
    ready_total: int,
    force: bool = False,
) -> int:
    """已发布课程的互动课堂批次完成后通知学生（带冷却防刷屏）。

    added_ready: 本批次新就绪数量；为 0 时不通知。
    """
    if int(added_ready or 0) <= 0:
        return 0
    if not force and not _classroom_notify_allowed(course):
        return 0

    recipients = await list_course_audience_student_ids(db, course=course)
    if not recipients:
        return 0

    added = int(added_ready)
    ready = int(ready_total or 0)
    title = "互动课堂已更新"
    if ready <= added:
        message = f"《{course.title}》的互动课堂已就绪（{ready} 个），可以进入学习了。"
    else:
        message = f"《{course.title}》新增了 {added} 个互动课堂，快去看看吧。"

    payload = {
        "course_id": str(course.id),
        "course_title": str(course.title or ""),
        "added": added,
        "ready_total": ready,
    }
    count = await _fanout_notifications(
        db,
        recipient_ids=recipients,
        actor_id=actor_id,
        notification_type="course_classroom_updated",
        title=title,
        message=message,
        payload=payload,
    )
    if count > 0:
        _mark_classroom_notified(course)
    return count

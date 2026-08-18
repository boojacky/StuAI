"""学生入班申请 + 教师审批 + 站内通知"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import List, Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import and_, func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.dependencies.auth import get_current_user_id
from app.models.class_join import ClassJoinApplication, PlatformNotification
from app.models.user import User, UserProfile
from app.schemas.class_join import (
    CLASS_OPTIONS,
    ClassJoinApplicationItem,
    ClassJoinApplicationListResponse,
    ClassJoinApplyRequest,
    ClassJoinMineResponse,
    ClassJoinReviewRequest,
    ClassJoinTeacherOption,
    PlatformNotificationItem,
    PlatformNotificationListResponse,
)

router = APIRouter()


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


async def _get_user(user_id: UUID, db: AsyncSession) -> User:
    user = await db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="用户不存在")
    return user


def _require_teacher(user: User) -> None:
    if (user.role or "student") not in {"teacher", "admin"}:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="仅教师端可访问")


def _require_student(user: User) -> None:
    if (user.role or "student") != "student":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="仅学生端可申请入班")


async def _nickname(db: AsyncSession, user_id: UUID) -> str:
    result = await db.execute(select(UserProfile).where(UserProfile.user_id == user_id))
    profile = result.scalar_one_or_none()
    if profile and isinstance(profile.portrait, dict):
        name = profile.portrait.get("nickname") or profile.portrait.get("name")
        if name and str(name).strip():
            return str(name).strip()
    user = await db.get(User, user_id)
    if user and user.email:
        return user.email.split("@")[0]
    return "同学"


def _serialize_application(
    app_row: ClassJoinApplication,
    *,
    nickname: str = "",
    email: Optional[str] = None,
    current_class: Optional[str] = None,
    teacher_nickname: str = "",
) -> ClassJoinApplicationItem:
    return ClassJoinApplicationItem(
        id=app_row.id,
        student_user_id=app_row.student_user_id,
        student_nickname=nickname,
        student_email=email,
        target_teacher_id=app_row.target_teacher_id,
        target_teacher_nickname=teacher_nickname,
        class_name=app_row.class_name,
        status=app_row.status,
        message=app_row.message,
        reject_reason=app_row.reject_reason,
        current_class_name=current_class,
        reviewed_by=app_row.reviewed_by,
        reviewed_at=app_row.reviewed_at,
        created_at=app_row.created_at,
    )


async def _notify(
    db: AsyncSession,
    *,
    recipient_ids: List[UUID],
    actor_id: Optional[UUID],
    notification_type: str,
    title: str,
    message: str,
    payload: Optional[dict] = None,
) -> None:
    for rid in recipient_ids:
        db.add(
            PlatformNotification(
                recipient_id=rid,
                actor_id=actor_id,
                notification_type=notification_type,
                title=title,
                message=message,
                payload=payload or {},
                is_read=False,
            )
        )


async def _list_teachers(db: AsyncSession) -> List[ClassJoinTeacherOption]:
    result = await db.execute(
        select(User).where(User.role.in_(["teacher", "admin"])).order_by(User.created_at.asc())
    )
    teachers = list(result.scalars().all())
    options: List[ClassJoinTeacherOption] = []
    for teacher in teachers:
        raw = teacher.managed_classes if isinstance(teacher.managed_classes, list) else []
        managed = [str(x).strip() for x in raw if str(x).strip() in CLASS_OPTIONS]
        # 未配置管辖班级的老师不出现在申请列表，避免出现在任意班级
        if not managed:
            continue
        options.append(
            ClassJoinTeacherOption(
                user_id=teacher.id,
                nickname=await _nickname(db, teacher.id),
                email=teacher.email,
                managed_classes=managed,
            )
        )
    return options


def _teacher_manages_class(teacher: User, class_name: str) -> bool:
    raw = teacher.managed_classes if isinstance(teacher.managed_classes, list) else []
    managed = {str(x).strip() for x in raw if str(x).strip()}
    return class_name in managed


async def _enrich_application(
    db: AsyncSession,
    app_row: ClassJoinApplication,
) -> ClassJoinApplicationItem:
    student = await db.get(User, app_row.student_user_id)
    teacher_nickname = ""
    if app_row.target_teacher_id:
        teacher_nickname = await _nickname(db, app_row.target_teacher_id)
    return _serialize_application(
        app_row,
        nickname=await _nickname(db, app_row.student_user_id),
        email=student.email if student else None,
        current_class=student.class_name if student else None,
        teacher_nickname=teacher_nickname,
    )


@router.get("/mine", response_model=ClassJoinMineResponse)
async def get_my_application(
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    user = await _get_user(current_user_id, db)
    _require_student(user)

    result = await db.execute(
        select(ClassJoinApplication)
        .where(ClassJoinApplication.student_user_id == user.id)
        .order_by(ClassJoinApplication.created_at.desc())
    )
    rows = list(result.scalars().all())
    nickname = await _nickname(db, user.id)

    pending = next((r for r in rows if r.status == "pending"), None)
    history = [r for r in rows if r.status != "pending"][:20]

    async def serialize(row: ClassJoinApplication) -> ClassJoinApplicationItem:
        teacher_nickname = ""
        if row.target_teacher_id:
            teacher_nickname = await _nickname(db, row.target_teacher_id)
        return _serialize_application(
            row,
            nickname=nickname,
            email=user.email,
            current_class=user.class_name,
            teacher_nickname=teacher_nickname,
        )

    return ClassJoinMineResponse(
        pending=await serialize(pending) if pending else None,
        history=[await serialize(r) for r in history],
        current_class_name=user.class_name,
        class_options=list(CLASS_OPTIONS),
        teachers=await _list_teachers(db),
    )


@router.post("/applications", response_model=ClassJoinApplicationItem)
async def apply_join_class(
    payload: ClassJoinApplyRequest,
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    user = await _get_user(current_user_id, db)
    _require_student(user)

    class_name = payload.class_name.strip()
    if class_name not in CLASS_OPTIONS:
        raise HTTPException(status_code=400, detail="无效的班级选项")

    if user.class_name and user.class_name == class_name:
        raise HTTPException(status_code=400, detail="你已经在该班级中")

    teacher = await db.get(User, payload.teacher_id)
    if not teacher or (teacher.role or "student") not in {"teacher", "admin"}:
        raise HTTPException(status_code=400, detail="请选择有效的老师")
    if not _teacher_manages_class(teacher, class_name):
        raise HTTPException(status_code=400, detail="该老师不管理所选班级，请重新选择")

    existing = await db.execute(
        select(ClassJoinApplication).where(
            and_(
                ClassJoinApplication.student_user_id == user.id,
                ClassJoinApplication.status == "pending",
            )
        )
    )
    if existing.scalar_one_or_none():
        raise HTTPException(
            status_code=400,
            detail="你已有一条待审批申请，请等待老师处理后再提交",
        )

    application = ClassJoinApplication(
        student_user_id=user.id,
        target_teacher_id=teacher.id,
        class_name=class_name,
        status="pending",
        message=(payload.message or "").strip() or None,
    )
    db.add(application)
    await db.flush()

    nickname = await _nickname(db, user.id)
    teacher_nickname = await _nickname(db, teacher.id)
    action_label = "换班" if user.class_name else "入班"
    await _notify(
        db,
        recipient_ids=[teacher.id],
        actor_id=user.id,
        notification_type="class_join_request",
        title=f"新的{action_label}申请",
        message=f"{nickname} 向你申请加入「{class_name}」",
        payload={
            "application_id": str(application.id),
            "class_name": class_name,
            "student_user_id": str(user.id),
            "target_teacher_id": str(teacher.id),
        },
    )
    # 学生端待审批状态放入消息中心，便于查看与跳转
    await _notify(
        db,
        recipient_ids=[user.id],
        actor_id=user.id,
        notification_type="class_join_pending",
        title="待审批",
        message=f"已向「{teacher_nickname}」申请加入「{class_name}」，等待老师处理",
        payload={
            "application_id": str(application.id),
            "class_name": class_name,
            "target_teacher_id": str(teacher.id),
        },
    )

    await db.commit()
    await db.refresh(application)

    return _serialize_application(
        application,
        nickname=nickname,
        email=user.email,
        current_class=user.class_name,
        teacher_nickname=teacher_nickname,
    )


@router.post("/applications/{application_id}/cancel", response_model=ClassJoinApplicationItem)
async def cancel_application(
    application_id: UUID,
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    user = await _get_user(current_user_id, db)
    _require_student(user)

    application = await db.get(ClassJoinApplication, application_id)
    if not application or application.student_user_id != user.id:
        raise HTTPException(status_code=404, detail="申请不存在")
    if application.status != "pending":
        raise HTTPException(status_code=400, detail="只能撤销待审批的申请")

    application.status = "cancelled"
    application.updated_at = _utcnow()
    await db.commit()
    await db.refresh(application)

    return await _enrich_application(db, application)


@router.get("/applications", response_model=ClassJoinApplicationListResponse)
async def list_applications(
    status_filter: Optional[str] = Query("pending", alias="status"),
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    user = await _get_user(current_user_id, db)
    _require_teacher(user)

    # 只看发给自己的申请
    query = (
        select(ClassJoinApplication)
        .where(ClassJoinApplication.target_teacher_id == user.id)
        .order_by(ClassJoinApplication.created_at.desc())
    )
    if status_filter and status_filter != "all":
        query = query.where(ClassJoinApplication.status == status_filter)

    result = await db.execute(query.limit(100))
    rows = list(result.scalars().all())

    pending_count_result = await db.execute(
        select(func.count()).select_from(ClassJoinApplication).where(
            and_(
                ClassJoinApplication.status == "pending",
                ClassJoinApplication.target_teacher_id == user.id,
            )
        )
    )
    pending_count = int(pending_count_result.scalar() or 0)

    items = [await _enrich_application(db, row) for row in rows]
    return ClassJoinApplicationListResponse(items=items, pending_count=pending_count)


@router.post("/applications/review", response_model=ClassJoinApplicationListResponse)
async def review_applications(
    payload: ClassJoinReviewRequest,
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    teacher = await _get_user(current_user_id, db)
    _require_teacher(teacher)

    result = await db.execute(
        select(ClassJoinApplication).where(
            and_(
                ClassJoinApplication.id.in_(payload.application_ids),
                ClassJoinApplication.status == "pending",
                ClassJoinApplication.target_teacher_id == teacher.id,
            )
        )
    )
    rows = list(result.scalars().all())
    if not rows:
        raise HTTPException(status_code=400, detail="没有可处理的待审批申请（只能处理发给你的申请）")

    now = _utcnow()
    reviewed: List[ClassJoinApplication] = []

    for application in rows:
        student = await db.get(User, application.student_user_id)
        if not student:
            continue

        if payload.action == "approve":
            application.status = "approved"
            application.reviewed_by = teacher.id
            application.reviewed_at = now
            application.updated_at = now
            student.class_name = application.class_name
            await _notify(
                db,
                recipient_ids=[student.id],
                actor_id=teacher.id,
                notification_type="class_join_approved",
                title="入班申请已通过",
                message=f"老师已批准你加入「{application.class_name}」",
                payload={
                    "application_id": str(application.id),
                    "class_name": application.class_name,
                },
            )
        else:
            application.status = "rejected"
            application.reviewed_by = teacher.id
            application.reviewed_at = now
            application.updated_at = now
            application.reject_reason = (payload.reject_reason or "").strip() or None
            reason_suffix = f"：{application.reject_reason}" if application.reject_reason else ""
            await _notify(
                db,
                recipient_ids=[student.id],
                actor_id=teacher.id,
                notification_type="class_join_rejected",
                title="入班申请未通过",
                message=f"老师未批准你加入「{application.class_name}」{reason_suffix}",
                payload={
                    "application_id": str(application.id),
                    "class_name": application.class_name,
                    "reject_reason": application.reject_reason,
                },
            )
        reviewed.append(application)

    await db.commit()

    items = [await _enrich_application(db, row) for row in reviewed]

    pending_count_result = await db.execute(
        select(func.count()).select_from(ClassJoinApplication).where(
            and_(
                ClassJoinApplication.status == "pending",
                ClassJoinApplication.target_teacher_id == teacher.id,
            )
        )
    )
    return ClassJoinApplicationListResponse(
        items=items,
        pending_count=int(pending_count_result.scalar() or 0),
    )


@router.get("/notifications", response_model=PlatformNotificationListResponse)
async def list_platform_notifications(
    unread_only: bool = Query(False),
    page_size: int = Query(20, ge=1, le=50),
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    await _get_user(current_user_id, db)

    query = (
        select(PlatformNotification)
        .where(PlatformNotification.recipient_id == current_user_id)
        .order_by(PlatformNotification.created_at.desc())
        .limit(page_size)
    )
    if unread_only:
        query = query.where(PlatformNotification.is_read.is_(False))

    result = await db.execute(query)
    rows = list(result.scalars().all())

    unread_result = await db.execute(
        select(func.count()).select_from(PlatformNotification).where(
            and_(
                PlatformNotification.recipient_id == current_user_id,
                PlatformNotification.is_read.is_(False),
            )
        )
    )

    items: List[PlatformNotificationItem] = []
    for row in rows:
        actor_name = None
        if row.actor_id:
            actor_name = await _nickname(db, row.actor_id)
        items.append(
            PlatformNotificationItem(
                id=row.id,
                notification_type=row.notification_type,
                title=row.title,
                message=row.message,
                payload=row.payload if isinstance(row.payload, dict) else {},
                is_read=row.is_read,
                created_at=row.created_at,
                actor_nickname=actor_name,
            )
        )

    return PlatformNotificationListResponse(
        notifications=items,
        unread_count=int(unread_result.scalar() or 0),
    )


@router.post("/notifications/mark-read")
async def mark_platform_notifications_read(
    current_user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    await _get_user(current_user_id, db)
    await db.execute(
        update(PlatformNotification)
        .where(
            and_(
                PlatformNotification.recipient_id == current_user_id,
                PlatformNotification.is_read.is_(False),
            )
        )
        .values(is_read=True)
    )
    await db.commit()
    return {"ok": True}

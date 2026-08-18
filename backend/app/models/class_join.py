"""入班申请与站内通知"""

import uuid
from datetime import datetime, timezone

from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    ForeignKey,
    Index,
    String,
)
from sqlalchemy.dialects.postgresql import JSON, UUID

from app.models.base import Base


class ClassJoinApplication(Base):
    """学生入班 / 换班申请"""

    __tablename__ = "class_join_applications"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    student_user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    # 指定接收申请的老师（只通知并仅该老师可审批）
    target_teacher_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=True,
        index=True,
    )
    class_name = Column(String(64), nullable=False, index=True)
    # pending | approved | rejected | cancelled
    status = Column(String(32), nullable=False, default="pending", index=True)
    message = Column(String(500), nullable=True)
    reject_reason = Column(String(500), nullable=True)
    reviewed_by = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"), nullable=True)
    reviewed_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    __table_args__ = (
        Index("ix_class_join_status_created", "status", "created_at"),
    )


class PlatformNotification(Base):
    """站内通知（入班申请等，不依赖社区帖子）"""

    __tablename__ = "platform_notifications"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    recipient_id = Column(UUID(as_uuid=True), nullable=False, index=True)
    actor_id = Column(UUID(as_uuid=True), nullable=True)
    # class_join_request | class_join_approved | class_join_rejected
    notification_type = Column(String(50), nullable=False)
    title = Column(String(200), nullable=False)
    message = Column(String(500), nullable=False)
    payload = Column(JSON, nullable=True)
    is_read = Column(Boolean, nullable=False, default=False)
    created_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    __table_args__ = (
        Index("ix_platform_notifications_recipient_read", "recipient_id", "is_read"),
        Index("ix_platform_notifications_created_at", "created_at"),
    )

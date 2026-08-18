"""AI 互动课堂会话缓存。"""
import uuid

from sqlalchemy import Column, DateTime, Index, String, Text, UniqueConstraint
from sqlalchemy.dialects.postgresql import JSON, UUID

from app.models.base import Base, utcnow_naive


class ClassroomSession(Base):
    """
    缓存由概念学习 / 课程知识点生成的互动课堂。

    MVP 场景类型：slide（讲解页）+ quiz（随堂测）。
    """

    __tablename__ = "classroom_sessions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), index=True, nullable=False)

    # concept_task | course_concept
    source_type = Column(String(32), nullable=False)
    source_scope_key = Column(String(255), nullable=False)

    title = Column(String(255), nullable=False)
    subject = Column(String(64), nullable=True)
    # pending | generating | ready | failed
    status = Column(String(32), nullable=False, default="pending")
    error_message = Column(Text, nullable=True)

    seed_json = Column(JSON, nullable=True)
    outline_json = Column(JSON, nullable=True)
    scenes_json = Column(JSON, nullable=True)

    created_at = Column(DateTime, default=utcnow_naive)
    updated_at = Column(DateTime, default=utcnow_naive, onupdate=utcnow_naive)

    __table_args__ = (
        UniqueConstraint("user_id", "source_scope_key", name="uq_classroom_sessions_scope"),
        Index("ix_classroom_sessions_scope", "user_id", "source_scope_key"),
    )

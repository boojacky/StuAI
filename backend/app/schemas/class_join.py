from datetime import datetime
from typing import List, Literal, Optional
from uuid import UUID

from pydantic import BaseModel, Field


CLASS_OPTIONS = [f"{i}班" for i in range(1, 11)]


class ClassJoinTeacherOption(BaseModel):
    user_id: UUID
    nickname: str
    email: Optional[str] = None
    managed_classes: List[str] = Field(default_factory=list)


class ClassJoinApplyRequest(BaseModel):
    class_name: str = Field(..., min_length=1, max_length=64)
    teacher_id: UUID
    message: Optional[str] = Field(None, max_length=500)


class ClassJoinReviewRequest(BaseModel):
    application_ids: List[UUID] = Field(..., min_length=1)
    action: Literal["approve", "reject"]
    reject_reason: Optional[str] = Field(None, max_length=500)


class ClassJoinApplicationItem(BaseModel):
    id: UUID
    student_user_id: UUID
    student_nickname: str = ""
    student_email: Optional[str] = None
    target_teacher_id: Optional[UUID] = None
    target_teacher_nickname: str = ""
    class_name: str
    status: str
    message: Optional[str] = None
    reject_reason: Optional[str] = None
    current_class_name: Optional[str] = None
    reviewed_by: Optional[UUID] = None
    reviewed_at: Optional[datetime] = None
    created_at: datetime


class ClassJoinApplicationListResponse(BaseModel):
    items: List[ClassJoinApplicationItem] = Field(default_factory=list)
    pending_count: int = 0


class ClassJoinMineResponse(BaseModel):
    pending: Optional[ClassJoinApplicationItem] = None
    history: List[ClassJoinApplicationItem] = Field(default_factory=list)
    current_class_name: Optional[str] = None
    class_options: List[str] = Field(default_factory=lambda: list(CLASS_OPTIONS))
    teachers: List[ClassJoinTeacherOption] = Field(default_factory=list)


class PlatformNotificationItem(BaseModel):
    id: UUID
    notification_type: str
    title: str
    message: str
    payload: Optional[dict] = None
    is_read: bool
    created_at: datetime
    actor_nickname: Optional[str] = None


class PlatformNotificationListResponse(BaseModel):
    notifications: List[PlatformNotificationItem] = Field(default_factory=list)
    unread_count: int = 0

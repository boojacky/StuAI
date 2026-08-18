import uuid

from sqlalchemy import Boolean, Column, DateTime, ForeignKey, Integer, JSON, String, Text, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID

from app.models.base import Base, utcnow_naive


class Course(Base):
    """Teacher-owned course generated from uploaded material."""

    __tablename__ = "courses"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    owner_user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    title = Column(String(255), nullable=False)
    description = Column(Text, nullable=True)
    status = Column(String(32), default="draft", index=True, nullable=False)
    class_scope = Column(JSON, nullable=True)
    template_version = Column(String(32), default="standard-v1", nullable=False)
    ai_layout = Column(JSON, nullable=True)
    source_outline = Column(JSON, nullable=True)
    source_file_name = Column(String(255), nullable=True)
    source_mime_type = Column(String(128), nullable=True)
    protected_file_path = Column(String(512), nullable=True)
    downloadable = Column(Boolean, default=False, nullable=False)
    knowledge_graph_status = Column(String(32), default="pending", nullable=False)
    created_at = Column(DateTime, default=utcnow_naive)
    updated_at = Column(DateTime, default=utcnow_naive, onupdate=utcnow_naive)
    published_at = Column(DateTime, nullable=True)


class CourseChapter(Base):
    """Generated student-facing chapter content."""

    __tablename__ = "course_chapters"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    course_id = Column(
        UUID(as_uuid=True),
        ForeignKey("courses.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    code = Column(String(64), index=True, nullable=False)
    title = Column(String(255), nullable=False)
    summary = Column(Text, nullable=True)
    content = Column(Text, nullable=True)
    learning_objectives = Column(JSON, nullable=True)
    key_points = Column(JSON, nullable=True)
    activities = Column(JSON, nullable=True)
    estimated_minutes = Column(Integer, default=30, nullable=False)
    order_index = Column(Integer, default=0, nullable=False)
    created_at = Column(DateTime, default=utcnow_naive)
    updated_at = Column(DateTime, default=utcnow_naive, onupdate=utcnow_naive)


class CourseExercise(Base):
    """AI-generated exercises bound to a generated course chapter."""

    __tablename__ = "course_exercises"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    course_id = Column(
        UUID(as_uuid=True),
        ForeignKey("courses.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    chapter_id = Column(
        UUID(as_uuid=True),
        ForeignKey("course_chapters.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    item_type = Column(String(32), default="mcq", index=True, nullable=False)
    stem = Column(Text, nullable=False)
    options = Column(JSON, nullable=True)
    answer_key = Column(JSON, nullable=True)
    rubric = Column(JSON, nullable=True)
    hints = Column(JSON, nullable=True)
    difficulty = Column(Integer, default=2, nullable=False)
    order_index = Column(Integer, default=0, nullable=False)
    llm_generation_meta = Column(JSON, nullable=True)
    created_at = Column(DateTime, default=utcnow_naive)
    updated_at = Column(DateTime, default=utcnow_naive, onupdate=utcnow_naive)


class CourseAttempt(Base):
    """学生对班级课程练习的作答记录（供学情雷达/趋势实时统计）。"""

    __tablename__ = "course_attempts"
    __table_args__ = (
        UniqueConstraint("user_id", "exercise_id", name="uq_course_attempts_user_exercise"),
    )

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    course_id = Column(
        UUID(as_uuid=True),
        ForeignKey("courses.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    chapter_id = Column(
        UUID(as_uuid=True),
        ForeignKey("course_chapters.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    exercise_id = Column(
        UUID(as_uuid=True),
        ForeignKey("course_exercises.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    response = Column(Text, nullable=True)
    is_correct = Column(Boolean, nullable=True)
    score = Column(Integer, nullable=True)
    attachment_urls = Column(JSON, nullable=True)
    feedback = Column(Text, nullable=True)
    grading_method = Column(String(32), nullable=True)
    created_at = Column(DateTime, default=utcnow_naive, index=True)


class CourseReviewItem(Base):
    """班级课程错题复习队列（借鉴 DeepTutor 间隔复习，轻量落地）。"""

    __tablename__ = "course_review_items"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    course_id = Column(
        UUID(as_uuid=True),
        ForeignKey("courses.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    chapter_id = Column(
        UUID(as_uuid=True),
        ForeignKey("course_chapters.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    exercise_id = Column(
        UUID(as_uuid=True),
        ForeignKey("course_exercises.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    interval_index = Column(Integer, default=0, nullable=False)
    consecutive_correct = Column(Integer, default=0, nullable=False)
    consecutive_wrong = Column(Integer, default=0, nullable=False)
    review_count = Column(Integer, default=0, nullable=False)
    next_review_at = Column(DateTime, default=utcnow_naive, index=True, nullable=False)
    last_result = Column(String(16), nullable=True)  # correct / wrong
    mastered = Column(Boolean, default=False, index=True, nullable=False)
    created_at = Column(DateTime, default=utcnow_naive)
    updated_at = Column(DateTime, default=utcnow_naive, onupdate=utcnow_naive)

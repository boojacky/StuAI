"""add course_attempts for class-course practice tracking

Revision ID: s8t9u0v1w2x3
Revises: r7s8t9u0v1w2
Create Date: 2026-08-06 16:00:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "s8t9u0v1w2x3"
down_revision: Union[str, None] = "r7s8t9u0v1w2"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "course_attempts",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("course_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("courses.id", ondelete="CASCADE"), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("course_chapters.id", ondelete="CASCADE"), nullable=False),
        sa.Column("exercise_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("course_exercises.id", ondelete="CASCADE"), nullable=False),
        sa.Column("response", sa.Text(), nullable=True),
        sa.Column("is_correct", sa.Boolean(), nullable=True),
        sa.Column("score", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(), nullable=True),
    )
    op.create_index("ix_course_attempts_user_id", "course_attempts", ["user_id"])
    op.create_index("ix_course_attempts_course_id", "course_attempts", ["course_id"])
    op.create_index("ix_course_attempts_chapter_id", "course_attempts", ["chapter_id"])
    op.create_index("ix_course_attempts_exercise_id", "course_attempts", ["exercise_id"])
    op.create_index("ix_course_attempts_created_at", "course_attempts", ["created_at"])
    op.create_index("ix_course_attempts_user_created", "course_attempts", ["user_id", "created_at"])


def downgrade() -> None:
    op.drop_index("ix_course_attempts_user_created", table_name="course_attempts")
    op.drop_index("ix_course_attempts_created_at", table_name="course_attempts")
    op.drop_index("ix_course_attempts_exercise_id", table_name="course_attempts")
    op.drop_index("ix_course_attempts_chapter_id", table_name="course_attempts")
    op.drop_index("ix_course_attempts_course_id", table_name="course_attempts")
    op.drop_index("ix_course_attempts_user_id", table_name="course_attempts")
    op.drop_table("course_attempts")

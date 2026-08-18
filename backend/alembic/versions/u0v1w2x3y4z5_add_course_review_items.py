"""add course_review_items for spaced mastery review

Revision ID: u0v1w2x3y4z5
Revises: t9u0v1w2x3y4
Create Date: 2026-08-06 17:05:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "u0v1w2x3y4z5"
down_revision: Union[str, None] = "t9u0v1w2x3y4"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "course_review_items",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("course_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("courses.id", ondelete="CASCADE"), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("course_chapters.id", ondelete="CASCADE"), nullable=False),
        sa.Column("exercise_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("course_exercises.id", ondelete="CASCADE"), nullable=False),
        sa.Column("interval_index", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("consecutive_correct", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("consecutive_wrong", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("review_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("next_review_at", sa.DateTime(), nullable=False),
        sa.Column("last_result", sa.String(length=16), nullable=True),
        sa.Column("mastered", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("created_at", sa.DateTime(), nullable=True),
        sa.Column("updated_at", sa.DateTime(), nullable=True),
    )
    op.create_index("ix_course_review_items_user_id", "course_review_items", ["user_id"])
    op.create_index("ix_course_review_items_course_id", "course_review_items", ["course_id"])
    op.create_index("ix_course_review_items_chapter_id", "course_review_items", ["chapter_id"])
    op.create_index("ix_course_review_items_exercise_id", "course_review_items", ["exercise_id"])
    op.create_index("ix_course_review_items_next_review_at", "course_review_items", ["next_review_at"])
    op.create_index("ix_course_review_items_mastered", "course_review_items", ["mastered"])
    op.create_index(
        "uq_course_review_user_exercise",
        "course_review_items",
        ["user_id", "exercise_id"],
        unique=True,
    )


def downgrade() -> None:
    op.drop_index("uq_course_review_user_exercise", table_name="course_review_items")
    op.drop_index("ix_course_review_items_mastered", table_name="course_review_items")
    op.drop_index("ix_course_review_items_next_review_at", table_name="course_review_items")
    op.drop_index("ix_course_review_items_exercise_id", table_name="course_review_items")
    op.drop_index("ix_course_review_items_chapter_id", table_name="course_review_items")
    op.drop_index("ix_course_review_items_course_id", table_name="course_review_items")
    op.drop_index("ix_course_review_items_user_id", table_name="course_review_items")
    op.drop_table("course_review_items")

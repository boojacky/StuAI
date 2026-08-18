"""add course uploads and user roles

Revision ID: o4p5q6r7s8t9
Revises: n3o4p5q6r7s8
Create Date: 2026-08-03 18:00:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "o4p5q6r7s8t9"
down_revision: Union[str, None] = "n3o4p5q6r7s8"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("users", sa.Column("role", sa.String(length=32), nullable=False, server_default="student"))
    op.add_column("users", sa.Column("class_name", sa.String(length=64), nullable=True))

    op.create_table(
        "courses",
        sa.Column("id", sa.UUID(), nullable=False),
        sa.Column("owner_user_id", sa.UUID(), nullable=False),
        sa.Column("title", sa.String(length=255), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("status", sa.String(length=32), nullable=False, server_default="draft"),
        sa.Column("class_scope", sa.JSON(), nullable=True),
        sa.Column("template_version", sa.String(length=32), nullable=False, server_default="standard-v1"),
        sa.Column("ai_layout", sa.JSON(), nullable=True),
        sa.Column("source_outline", sa.JSON(), nullable=True),
        sa.Column("source_file_name", sa.String(length=255), nullable=True),
        sa.Column("source_mime_type", sa.String(length=128), nullable=True),
        sa.Column("protected_file_path", sa.String(length=512), nullable=True),
        sa.Column("downloadable", sa.Boolean(), nullable=False, server_default="false"),
        sa.Column("knowledge_graph_status", sa.String(length=32), nullable=False, server_default="pending"),
        sa.Column("created_at", sa.DateTime(), nullable=True),
        sa.Column("updated_at", sa.DateTime(), nullable=True),
        sa.Column("published_at", sa.DateTime(), nullable=True),
        sa.ForeignKeyConstraint(["owner_user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_courses_owner_user_id"), "courses", ["owner_user_id"], unique=False)
    op.create_index(op.f("ix_courses_status"), "courses", ["status"], unique=False)

    op.create_table(
        "course_chapters",
        sa.Column("id", sa.UUID(), nullable=False),
        sa.Column("course_id", sa.UUID(), nullable=False),
        sa.Column("code", sa.String(length=64), nullable=False),
        sa.Column("title", sa.String(length=255), nullable=False),
        sa.Column("summary", sa.Text(), nullable=True),
        sa.Column("content", sa.Text(), nullable=True),
        sa.Column("learning_objectives", sa.JSON(), nullable=True),
        sa.Column("key_points", sa.JSON(), nullable=True),
        sa.Column("activities", sa.JSON(), nullable=True),
        sa.Column("estimated_minutes", sa.Integer(), nullable=False, server_default="30"),
        sa.Column("order_index", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("created_at", sa.DateTime(), nullable=True),
        sa.Column("updated_at", sa.DateTime(), nullable=True),
        sa.ForeignKeyConstraint(["course_id"], ["courses.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_course_chapters_course_id"), "course_chapters", ["course_id"], unique=False)
    op.create_index(op.f("ix_course_chapters_code"), "course_chapters", ["code"], unique=False)

    op.create_table(
        "course_exercises",
        sa.Column("id", sa.UUID(), nullable=False),
        sa.Column("course_id", sa.UUID(), nullable=False),
        sa.Column("chapter_id", sa.UUID(), nullable=False),
        sa.Column("item_type", sa.String(length=32), nullable=False, server_default="mcq"),
        sa.Column("stem", sa.Text(), nullable=False),
        sa.Column("options", sa.JSON(), nullable=True),
        sa.Column("answer_key", sa.JSON(), nullable=True),
        sa.Column("rubric", sa.JSON(), nullable=True),
        sa.Column("hints", sa.JSON(), nullable=True),
        sa.Column("difficulty", sa.Integer(), nullable=False, server_default="2"),
        sa.Column("order_index", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("llm_generation_meta", sa.JSON(), nullable=True),
        sa.Column("created_at", sa.DateTime(), nullable=True),
        sa.Column("updated_at", sa.DateTime(), nullable=True),
        sa.ForeignKeyConstraint(["chapter_id"], ["course_chapters.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["course_id"], ["courses.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_course_exercises_course_id"), "course_exercises", ["course_id"], unique=False)
    op.create_index(op.f("ix_course_exercises_chapter_id"), "course_exercises", ["chapter_id"], unique=False)
    op.create_index(op.f("ix_course_exercises_item_type"), "course_exercises", ["item_type"], unique=False)


def downgrade() -> None:
    op.drop_index(op.f("ix_course_exercises_item_type"), table_name="course_exercises")
    op.drop_index(op.f("ix_course_exercises_chapter_id"), table_name="course_exercises")
    op.drop_index(op.f("ix_course_exercises_course_id"), table_name="course_exercises")
    op.drop_table("course_exercises")

    op.drop_index(op.f("ix_course_chapters_code"), table_name="course_chapters")
    op.drop_index(op.f("ix_course_chapters_course_id"), table_name="course_chapters")
    op.drop_table("course_chapters")

    op.drop_index(op.f("ix_courses_status"), table_name="courses")
    op.drop_index(op.f("ix_courses_owner_user_id"), table_name="courses")
    op.drop_table("courses")

    op.drop_column("users", "class_name")
    op.drop_column("users", "role")

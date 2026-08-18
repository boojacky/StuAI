"""add target_teacher_id to class join applications

Revision ID: q6r7s8t9u0v1
Revises: p5q6r7s8t9u0
Create Date: 2026-08-06 09:30:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "q6r7s8t9u0v1"
down_revision: Union[str, None] = "p5q6r7s8t9u0"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "class_join_applications",
        sa.Column("target_teacher_id", postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.create_index(
        "ix_class_join_applications_target_teacher_id",
        "class_join_applications",
        ["target_teacher_id"],
    )
    op.create_foreign_key(
        "fk_class_join_target_teacher",
        "class_join_applications",
        "users",
        ["target_teacher_id"],
        ["id"],
        ondelete="CASCADE",
    )


def downgrade() -> None:
    op.drop_constraint("fk_class_join_target_teacher", "class_join_applications", type_="foreignkey")
    op.drop_index("ix_class_join_applications_target_teacher_id", table_name="class_join_applications")
    op.drop_column("class_join_applications", "target_teacher_id")

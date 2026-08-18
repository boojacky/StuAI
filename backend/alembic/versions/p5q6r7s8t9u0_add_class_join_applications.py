"""add class join applications and platform notifications

Revision ID: p5q6r7s8t9u0
Revises: o4p5q6r7s8t9
Create Date: 2026-08-06 09:10:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "p5q6r7s8t9u0"
down_revision: Union[str, None] = "o4p5q6r7s8t9"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "class_join_applications",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("student_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("class_name", sa.String(length=64), nullable=False),
        sa.Column("status", sa.String(length=32), nullable=False, server_default="pending"),
        sa.Column("message", sa.String(length=500), nullable=True),
        sa.Column("reject_reason", sa.String(length=500), nullable=True),
        sa.Column("reviewed_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["student_user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["reviewed_by"], ["users.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_class_join_applications_student_user_id", "class_join_applications", ["student_user_id"])
    op.create_index("ix_class_join_applications_class_name", "class_join_applications", ["class_name"])
    op.create_index("ix_class_join_applications_status", "class_join_applications", ["status"])
    op.create_index("ix_class_join_status_created", "class_join_applications", ["status", "created_at"])

    op.create_table(
        "platform_notifications",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("recipient_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("actor_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("notification_type", sa.String(length=50), nullable=False),
        sa.Column("title", sa.String(length=200), nullable=False),
        sa.Column("message", sa.String(length=500), nullable=False),
        sa.Column("payload", sa.JSON(), nullable=True),
        sa.Column("is_read", sa.Boolean(), nullable=False, server_default="false"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_platform_notifications_recipient_id", "platform_notifications", ["recipient_id"])
    op.create_index(
        "ix_platform_notifications_recipient_read",
        "platform_notifications",
        ["recipient_id", "is_read"],
    )
    op.create_index("ix_platform_notifications_created_at", "platform_notifications", ["created_at"])


def downgrade() -> None:
    op.drop_index("ix_platform_notifications_created_at", table_name="platform_notifications")
    op.drop_index("ix_platform_notifications_recipient_read", table_name="platform_notifications")
    op.drop_index("ix_platform_notifications_recipient_id", table_name="platform_notifications")
    op.drop_table("platform_notifications")

    op.drop_index("ix_class_join_status_created", table_name="class_join_applications")
    op.drop_index("ix_class_join_applications_status", table_name="class_join_applications")
    op.drop_index("ix_class_join_applications_class_name", table_name="class_join_applications")
    op.drop_index("ix_class_join_applications_student_user_id", table_name="class_join_applications")
    op.drop_table("class_join_applications")

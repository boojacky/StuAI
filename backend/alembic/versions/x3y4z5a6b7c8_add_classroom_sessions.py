"""add classroom_sessions for AI interactive classroom

Revision ID: x3y4z5a6b7c8
Revises: w2x3y4z5a6b7
Create Date: 2026-08-11 12:20:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "x3y4z5a6b7c8"
down_revision: Union[str, None] = "w2x3y4z5a6b7"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "classroom_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("source_type", sa.String(length=32), nullable=False),
        sa.Column("source_scope_key", sa.String(length=255), nullable=False),
        sa.Column("title", sa.String(length=255), nullable=False),
        sa.Column("subject", sa.String(length=64), nullable=True),
        sa.Column("status", sa.String(length=32), nullable=False, server_default="pending"),
        sa.Column("error_message", sa.Text(), nullable=True),
        sa.Column("seed_json", postgresql.JSON(astext_type=sa.Text()), nullable=True),
        sa.Column("outline_json", postgresql.JSON(astext_type=sa.Text()), nullable=True),
        sa.Column("scenes_json", postgresql.JSON(astext_type=sa.Text()), nullable=True),
        sa.Column("created_at", sa.DateTime(), nullable=True),
        sa.Column("updated_at", sa.DateTime(), nullable=True),
        sa.UniqueConstraint("user_id", "source_scope_key", name="uq_classroom_sessions_scope"),
    )
    op.create_index("ix_classroom_sessions_user_id", "classroom_sessions", ["user_id"])
    op.create_index(
        "ix_classroom_sessions_scope",
        "classroom_sessions",
        ["user_id", "source_scope_key"],
    )


def downgrade() -> None:
    op.drop_index("ix_classroom_sessions_scope", table_name="classroom_sessions")
    op.drop_index("ix_classroom_sessions_user_id", table_name="classroom_sessions")
    op.drop_table("classroom_sessions")

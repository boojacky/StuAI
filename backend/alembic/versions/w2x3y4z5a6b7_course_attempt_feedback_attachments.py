"""add feedback and attachments to course_attempts

Revision ID: w2x3y4z5a6b7
Revises: v1w2x3y4z5a6
Create Date: 2026-08-10 14:10:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "w2x3y4z5a6b7"
down_revision: Union[str, None] = "v1w2x3y4z5a6"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("course_attempts", sa.Column("attachment_urls", postgresql.JSON(astext_type=sa.Text()), nullable=True))
    op.add_column("course_attempts", sa.Column("feedback", sa.Text(), nullable=True))
    op.add_column("course_attempts", sa.Column("grading_method", sa.String(length=32), nullable=True))


def downgrade() -> None:
    op.drop_column("course_attempts", "grading_method")
    op.drop_column("course_attempts", "feedback")
    op.drop_column("course_attempts", "attachment_urls")

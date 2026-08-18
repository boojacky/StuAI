"""unique course attempt per user exercise (no redo)

Revision ID: v1w2x3y4z5a6
Revises: u0v1w2x3y4z5
Create Date: 2026-08-08 23:55:00.000000
"""
from typing import Sequence, Union

from alembic import op


revision: str = "v1w2x3y4z5a6"
down_revision: Union[str, None] = "u0v1w2x3y4z5"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # 同一用户同一题只保留最早一次作答
    op.execute(
        """
        DELETE FROM course_attempts AS a
        USING course_attempts AS b
        WHERE a.user_id = b.user_id
          AND a.exercise_id = b.exercise_id
          AND (
            a.created_at > b.created_at
            OR (a.created_at = b.created_at AND a.id::text > b.id::text)
          )
        """
    )
    op.create_unique_constraint(
        "uq_course_attempts_user_exercise",
        "course_attempts",
        ["user_id", "exercise_id"],
    )


def downgrade() -> None:
    op.drop_constraint("uq_course_attempts_user_exercise", "course_attempts", type_="unique")

"""course student notification helpers"""
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from uuid import uuid4

from app.services.course_notification_service import (
    CLASSROOM_NOTIFY_COOLDOWN,
    _classroom_notify_allowed,
    _mark_classroom_notified,
)


def test_classroom_notify_cooldown_blocks_within_window():
    course = SimpleNamespace(
        status="published",
        ai_layout={
            "last_classroom_student_notify_at": (
                datetime.now(timezone.utc) - timedelta(hours=1)
            ).isoformat(),
        },
    )
    assert _classroom_notify_allowed(course) is False


def test_classroom_notify_allowed_after_cooldown():
    course = SimpleNamespace(
        status="published",
        ai_layout={
            "last_classroom_student_notify_at": (
                datetime.now(timezone.utc) - CLASSROOM_NOTIFY_COOLDOWN - timedelta(minutes=1)
            ).isoformat(),
        },
    )
    assert _classroom_notify_allowed(course) is True


def test_classroom_notify_skipped_for_draft():
    course = SimpleNamespace(status="draft", ai_layout={})
    assert _classroom_notify_allowed(course) is False


def test_mark_classroom_notified_writes_timestamp():
    course = SimpleNamespace(id=uuid4(), ai_layout={"foo": 1})
    _mark_classroom_notified(course)
    assert "last_classroom_student_notify_at" in course.ai_layout
    assert course.ai_layout["foo"] == 1

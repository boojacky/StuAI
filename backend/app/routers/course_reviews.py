"""掌握度复习 API：到期队列、提交复习。"""

from __future__ import annotations

from datetime import datetime
from typing import Any, Dict, List, Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.dependencies.auth import get_current_user_id
from app.models.course import CourseAttempt, CourseExercise, CourseReviewItem
from app.models.user import User
from app.services.course_review_service import (
    backfill_from_wrong_attempts,
    count_due_reviews,
    count_review_stats,
    list_due_reviews,
    load_review_payloads,
    record_review_submission,
)
from app.services.math_answer import math_answer_matches

router = APIRouter(prefix="/api/course-reviews", tags=["course-reviews"])


class ReviewExercisePayload(BaseModel):
    id: UUID
    item_type: str
    stem: str
    options: Optional[List[Dict[str, Any]]] = None
    answer_key: Optional[Any] = None
    rubric: Optional[Any] = None
    hints: Optional[List[str]] = None
    difficulty: int = 2
    order_index: int = 0
    explanation: Optional[str] = None


class ReviewItemResponse(BaseModel):
    id: UUID
    course_id: UUID
    chapter_id: UUID
    exercise_id: UUID
    course_title: str
    chapter_title: str
    interval_index: int
    next_review_at: Optional[datetime] = None
    review_count: int
    last_wrong_response: Optional[str] = None
    exercise: ReviewExercisePayload


class DueReviewsResponse(BaseModel):
    due_count: int
    items: List[ReviewItemResponse] = Field(default_factory=list)


class ReviewSubmitRequest(BaseModel):
    response: str = Field(default="", max_length=8000)
    # 兼容旧客户端；服务端一律以自判为准，忽略该字段
    is_correct: Optional[bool] = None


class ReviewSubmitResponse(BaseModel):
    id: UUID
    is_correct: bool
    mastered: bool
    interval_index: int
    next_review_at: Optional[datetime] = None
    due_count: int
    answer_key: Optional[Any] = None
    explanation: Optional[str] = None
    correct_option_labels: Optional[List[str]] = None


async def _get_current_user(
    user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
) -> User:
    user = await db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=401, detail="用户不存在或未登录")
    return user


def _normalize_answer_text(raw: str) -> str:
    import re

    text = (raw or "").strip().lower()
    text = re.sub(r"\$+", "", text)
    text = re.sub(r"\\left|\\right", "", text)
    text = re.sub(r"\\frac\s*\{([^}]*)\}\s*\{([^}]*)\}", r"(\1)/(\2)", text)
    text = text.replace("\\div", "/").replace("\\times", "*").replace("\\cdot", "*")
    text = text.replace("\\", "")
    text = re.sub(r"\s+", "", text)
    return text


def _grade_exercise(exercise: CourseExercise, response: str) -> bool:
    normalized = _normalize_answer_text(response)
    if not normalized:
        return False
    options = exercise.options if isinstance(exercise.options, list) else []
    correct_option = next((opt for opt in options if isinstance(opt, dict) and opt.get("is_correct")), None)
    answer = exercise.answer_key
    if answer is None and correct_option:
        answer = correct_option.get("label") or correct_option.get("key") or ""
    candidates: List[str] = []
    if isinstance(answer, list):
        candidates = [str(item) for item in answer]
    elif answer is not None:
        candidates = [str(answer)]
    for candidate in candidates:
        answer_text = _normalize_answer_text(candidate)
        if not answer_text:
            continue
        if exercise.item_type == "mcq":
            if answer_text == normalized:
                return True
        else:
            if math_answer_matches(response, candidate):
                return True
            if answer_text == normalized:
                return True
            if len(normalized) >= 4 and (answer_text in normalized or normalized in answer_text):
                return True
    return False


def _reveal_for_exercise(exercise: CourseExercise) -> Dict[str, Any]:
    options = exercise.options if isinstance(exercise.options, list) else []
    labels = []
    for opt in options:
        if isinstance(opt, dict) and opt.get("is_correct"):
            labels.append(str(opt.get("label") or opt.get("key") or "").strip())
    explanation = None
    if isinstance(exercise.llm_generation_meta, dict):
        explanation = exercise.llm_generation_meta.get("explanation")
    return {
        "answer_key": exercise.answer_key,
        "explanation": explanation,
        "correct_option_labels": [x for x in labels if x] or None,
    }


@router.get("/due", response_model=DueReviewsResponse, summary="获取到期掌握度复习")
async def get_due_reviews(
    course_id: Optional[UUID] = Query(None),
    chapter_id: Optional[UUID] = Query(None),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> DueReviewsResponse:
    await backfill_from_wrong_attempts(db, user.id)
    await db.commit()
    items = await list_due_reviews(
        db,
        user.id,
        course_id=course_id,
        chapter_id=chapter_id,
    )
    payloads = await load_review_payloads(db, items, reveal_answers=False)
    due = await count_due_reviews(db, user.id, course_id=course_id, chapter_id=chapter_id)
    return DueReviewsResponse(
        due_count=due,
        items=[ReviewItemResponse(**row) for row in payloads],
    )


@router.get("/summary", summary="复习摘要（学情页角标）")
async def review_summary(
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> Dict[str, Any]:
    await backfill_from_wrong_attempts(db, user.id)
    await db.commit()
    return await count_review_stats(db, user.id)


@router.post("/{review_id}/submit", response_model=ReviewSubmitResponse, summary="提交一次复习作答")
async def submit_review(
    review_id: UUID,
    payload: ReviewSubmitRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> ReviewSubmitResponse:
    item = await db.get(CourseReviewItem, review_id)
    if not item or item.user_id != user.id:
        raise HTTPException(status_code=404, detail="复习项不存在")

    exercise = await db.get(CourseExercise, item.exercise_id)
    if not exercise:
        raise HTTPException(status_code=404, detail="练习不存在")

    # 一律服务端判题，忽略客户端 is_correct
    is_correct = _grade_exercise(exercise, payload.response or "")
    reveal = _reveal_for_exercise(exercise)

    db.add(
        CourseAttempt(
            user_id=user.id,
            course_id=item.course_id,
            chapter_id=item.chapter_id,
            exercise_id=item.exercise_id,
            response=(payload.response or "")[:8000],
            is_correct=is_correct,
            score=100 if is_correct else 0,
        )
    )
    item = await record_review_submission(db, item=item, is_correct=is_correct)
    await db.commit()
    await db.refresh(item)
    due = await count_due_reviews(db, user.id)
    return ReviewSubmitResponse(
        id=item.id,
        is_correct=is_correct,
        mastered=bool(item.mastered),
        interval_index=int(item.interval_index or 0),
        next_review_at=item.next_review_at,
        due_count=due,
        answer_key=reveal["answer_key"],
        explanation=reveal["explanation"],
        correct_option_labels=reveal["correct_option_labels"],
    )

"""Course chapter exercise grading: rules for objective, AI for open-ended."""

from __future__ import annotations

import json
import logging
import re
from typing import Any, Dict, List, Optional, Tuple

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.course import CourseExercise
from app.services.ai_scoring_service import AIScoringService
from app.services.course_generation_service import AI_GRADED_EXERCISE_TYPES, OBJECTIVE_EXERCISE_TYPES
from app.services.math_answer import math_answer_matches

logger = logging.getLogger(__name__)

AI_PASS_SCORE = 70


def _normalize_answer_text(value: Any) -> str:
    text = str(value or "").strip().lower()
    text = text.replace("×", "*").replace("÷", "/")
    text = re.sub(r"\s+", "", text)
    return text


def _split_multi_labels(response: str) -> set[str]:
    parts = re.split(r"[\s,，、;；|/]+", (response or "").strip().upper())
    return {p for p in parts if p}


def grade_objective_exercise(exercise: CourseExercise, response: str) -> Tuple[bool, int]:
    normalized = _normalize_answer_text(response)
    if not normalized:
        return False, 0

    item_type = str(exercise.item_type or "").strip().lower()
    options = exercise.options if isinstance(exercise.options, list) else []
    correct_options = [
        opt for opt in options if isinstance(opt, dict) and opt.get("is_correct")
    ]
    answer = exercise.answer_key
    if answer is None and correct_options:
        if item_type == "mcq_multi":
            answer = [str(opt.get("label") or opt.get("key") or "") for opt in correct_options]
        else:
            opt = correct_options[0]
            answer = opt.get("label") or opt.get("key") or ""

    if item_type == "mcq_multi":
        expected = set()
        if isinstance(answer, list):
            expected = {_normalize_answer_text(x).upper() for x in answer if str(x).strip()}
        elif answer is not None:
            expected = _split_multi_labels(str(answer))
        if not expected and correct_options:
            expected = {
                str(opt.get("label") or opt.get("key") or "").strip().upper()
                for opt in correct_options
                if str(opt.get("label") or opt.get("key") or "").strip()
            }
        got = _split_multi_labels(response)
        ok = bool(expected) and got == expected
        return ok, 100 if ok else 0

    candidates: List[str] = []
    if isinstance(answer, list):
        candidates = [str(item) for item in answer]
    elif answer is not None:
        candidates = [str(answer)]

    for candidate in candidates:
        answer_text = _normalize_answer_text(candidate)
        if not answer_text:
            continue
        if item_type in {"mcq", "true_false"}:
            if answer_text == normalized:
                return True, 100
        else:
            if math_answer_matches(response, candidate):
                return True, 100
            if answer_text == normalized:
                return True, 100
            if len(normalized) >= 4 and (answer_text in normalized or normalized in answer_text):
                return True, 100
    return False, 0


def _rubric_text(exercise: CourseExercise) -> str:
    parts: List[str] = []
    if exercise.answer_key is not None:
        parts.append(f"参考答案/要点：{json.dumps(exercise.answer_key, ensure_ascii=False)}")
    if exercise.rubric is not None:
        parts.append(f"评分标准：{json.dumps(exercise.rubric, ensure_ascii=False)}")
    meta = exercise.llm_generation_meta if isinstance(exercise.llm_generation_meta, dict) else {}
    explanation = str(meta.get("explanation") or "").strip()
    if explanation:
        parts.append(f"题解：{explanation}")
    parts.append(
        "判分原则：若学生解法与参考答案不同，但推理正确、结果等价，应判正确并说明等价点；"
        "勿仅因表述不同或步骤顺序不同而判错。"
    )
    return "\n".join(parts)


async def grade_course_exercise_attempt(
    db: AsyncSession,
    *,
    user_id: str,
    exercise: CourseExercise,
    response: str,
    ocr_text: str = "",
) -> Dict[str, Any]:
    """Grade one course exercise. Objective → rules; open → AI equivalence scoring."""
    item_type = str(exercise.item_type or "").strip().lower()
    combined = (response or "").strip()
    if ocr_text.strip():
        combined = f"{combined}\n\n【手写识别】\n{ocr_text.strip()}".strip()

    if item_type in OBJECTIVE_EXERCISE_TYPES or item_type == "fill_blank":
        # fill_blank stays rule-first; if fail and has substantial text, soft AI retry
        ok, score = grade_objective_exercise(exercise, combined or response)
        if ok or item_type != "fill_blank" or len(combined) < 8:
            return {
                "is_correct": ok,
                "score": score if ok else 0,
                "feedback": None,
                "grading_method": "rule",
            }

    if item_type in AI_GRADED_EXERCISE_TYPES or (
        item_type == "fill_blank" and len(combined) >= 8
    ):
        scorer = AIScoringService(db)
        result = await scorer.score_answer(
            user_id=user_id,
            question=str(exercise.stem or ""),
            answer=combined or "(仅提交图片，无文字)",
            question_type=item_type if item_type in {"short_answer", "essay"} else "short_answer",
            rubric=_rubric_text(exercise),
        )
        if result is None:
            return {
                "is_correct": None,
                "score": None,
                "feedback": "已记录作答，AI 判分暂时不可用。",
                "grading_method": "fallback",
            }
        total = int(result.total_score or 0)
        is_correct = total >= AI_PASS_SCORE
        feedback = result.overall_feedback or ""
        if result.strengths:
            feedback += "\n优点：" + "；".join(result.strengths[:3])
        if result.improvements:
            feedback += "\n建议：" + "；".join(result.improvements[:3])
        return {
            "is_correct": is_correct,
            "score": total,
            "feedback": feedback.strip(),
            "grading_method": "ai" if not scorer.last_error else "fallback",
        }

    ok, score = grade_objective_exercise(exercise, combined or response)
    return {
        "is_correct": ok,
        "score": score if ok else 0,
        "feedback": None,
        "grading_method": "rule",
    }

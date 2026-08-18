"""Teacher workspace APIs: overview + class-dimension insights."""

from __future__ import annotations

import re
from datetime import datetime, timedelta, timezone
from typing import Dict, List, Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import and_, case, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.dependencies.auth import get_current_user_id
from app.models.course import Course, CourseChapter, CourseExercise, CourseAttempt, CourseReviewItem
from app.models.community import CommunityPost
from app.models.class_join import PlatformNotification
from app.models.subject import Attempt
from app.models.user import User, UserProfile
from app.schemas.class_join import CLASS_OPTIONS
from app.schemas.teacher import (
    AttentionStudentsResponse,
    ClassChapterInsight,
    ClassChapterStudentsResponse,
    ClassChapterStudentRow,
    ClassChapterWeakFocus,
    ClassCourseCoverage,
    ClassInsightsResponse,
    ClassReviewSummary,
    ClassStudentRow,
    ReviewWeakChapter,
    StudentActionResponse,
    StudentNudgeRequest,
    TeacherClassListResponse,
    TeacherClassOption,
    TeacherOverviewCourse,
    TeacherOverviewResponse,
)
from app.services.course_generation_service import resolve_chapter_foci
from app.services.course_review_service import batch_review_stats_for_users

router = APIRouter()


async def _get_current_user(
    current_user_id=Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
) -> User:
    user = await db.get(User, current_user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="用户不存在")
    return user


def _require_teacher(user: User) -> None:
    if (user.role or "student") not in {"teacher", "admin"}:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="仅教师端可访问")


def _utcnow() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


def _normalize_scope(raw) -> List[str]:
    if not raw:
        return []
    if isinstance(raw, list):
        return [str(x).strip() for x in raw if str(x).strip()]
    return []


def _nickname_from_portrait(portrait) -> Optional[str]:
    if isinstance(portrait, dict):
        value = portrait.get("nickname") or portrait.get("name")
        if value:
            return str(value).strip()
    return None


def _is_normal_nickname(nickname: Optional[str]) -> bool:
    """Only keep human-looking nicknames; drop empty / test / email-like names."""
    if not nickname:
        return False
    name = nickname.strip()
    if len(name) < 2 or len(name) > 24:
        return False
    lowered = name.lower()
    # Common automated / test account patterns
    blocked_prefixes = (
        "codex_",
        "test_",
        "demo_",
        "tmp_",
        "temp_",
        "user_",
        "student_",
        "auto_",
    )
    if any(lowered.startswith(prefix) for prefix in blocked_prefixes):
        return False
    if "@" in name or name.endswith(".com") or name.endswith(".cn"):
        return False
    # Mostly digits, or long trailing numeric id
    digit_count = sum(ch.isdigit() for ch in name)
    if digit_count >= max(6, len(name) // 2):
        return False
    return True


def _filter_students_with_normal_nickname(
    students: List[User],
    portraits: Dict[UUID, dict],
) -> List[tuple]:
    """Return [(student, nickname), ...] for students with a normal nickname only."""
    kept: List[tuple] = []
    for student in students:
        nickname = _nickname_from_portrait(portraits.get(student.id))
        if _is_normal_nickname(nickname):
            kept.append((student, nickname or ""))
    return kept


def _student_status(
    exercise_count: int,
    accuracy: float,
    last_active: Optional[datetime],
    now: datetime,
) -> str:
    if exercise_count <= 0:
        return "未开始"
    if last_active is None or (now - last_active) > timedelta(days=7):
        return "需关注"
    if accuracy < 50 and exercise_count >= 5:
        return "需关注"
    if last_active and (now - last_active) <= timedelta(days=2) and exercise_count >= 3:
        return "活跃"
    return "正常"


async def _teacher_courses(db: AsyncSession, teacher_id: UUID) -> List[Course]:
    result = await db.execute(
        select(Course).where(Course.owner_user_id == teacher_id).order_by(Course.updated_at.desc())
    )
    return list(result.scalars().all())


def _collect_class_names(courses: List[Course]) -> List[str]:
    names: List[str] = []
    for course in courses:
        for item in _normalize_scope(course.class_scope):
            if item not in names:
                names.append(item)
    if not names:
        names = [f"{i}班" for i in range(1, 11)]
    return names


def _managed_class_names(user: User, courses: List[Course]) -> List[str]:
    """优先使用教师配置的管辖班级，否则回退到课程班级范围。"""
    raw = user.managed_classes if isinstance(user.managed_classes, list) else []
    managed = [str(x).strip() for x in raw if str(x).strip() in CLASS_OPTIONS]
    # 保序去重
    cleaned: List[str] = []
    for name in managed:
        if name not in cleaned:
            cleaned.append(name)
    if cleaned:
        return cleaned
    return _collect_class_names(courses)


async def _notify_student(
    db: AsyncSession,
    *,
    recipient_id: UUID,
    actor_id: UUID,
    notification_type: str,
    title: str,
    message: str,
    payload: Optional[dict] = None,
) -> None:
    db.add(
        PlatformNotification(
            recipient_id=recipient_id,
            actor_id=actor_id,
            notification_type=notification_type,
            title=title,
            message=message,
            payload=payload or {},
            is_read=False,
        )
    )


async def _assert_teacher_owns_student(db: AsyncSession, teacher: User, student: User) -> List[str]:
    courses = await _teacher_courses(db, teacher.id)
    class_names = _managed_class_names(teacher, courses)
    if not student.class_name or student.class_name not in class_names:
        raise HTTPException(status_code=403, detail="该学生不在你管理的班级中")
    return class_names


def _default_nudge_message(status: str, nickname: str) -> str:
    if status == "需关注":
        return f"{nickname}，老师提醒你：近期练习正确率偏低或进度偏弱，请尽快加强练习并复习薄弱点。"
    if status == "未开始":
        return f"{nickname}，老师提醒你：还没有开始练习，请尽快进入班级课程完成学习任务。"
    if status == "活跃":
        return f"{nickname}，老师提醒你：继续保持学习节奏，把近期课程练习做扎实。"
    return f"{nickname}，老师提醒你：请按时完成班级课程与练习，有问题及时在学习社区提问。"


async def _chapter_exercise_counts(db: AsyncSession, course_ids: List[UUID]) -> Dict[UUID, tuple]:
    if not course_ids:
        return {}
    chapter_rows = await db.execute(
        select(CourseChapter.course_id, func.count(CourseChapter.id))
        .where(CourseChapter.course_id.in_(course_ids))
        .group_by(CourseChapter.course_id)
    )
    exercise_rows = await db.execute(
        select(CourseExercise.course_id, func.count(CourseExercise.id))
        .where(CourseExercise.course_id.in_(course_ids))
        .group_by(CourseExercise.course_id)
    )
    chapters = {row[0]: int(row[1]) for row in chapter_rows.all()}
    exercises = {row[0]: int(row[1]) for row in exercise_rows.all()}
    return {cid: (chapters.get(cid, 0), exercises.get(cid, 0)) for cid in course_ids}


# 题干很少原样出现知识点名称时，用关键词回落到教材知识点（仍不返回题干）
_KNOWLEDGE_HINTS: Dict[str, List[str]] = {
    "除数是整数的除法": ["除以", "除数", "商", "整除", "÷", "除"],
    "除数是小数的除法": ["除以", "小数", "商", "除数", "÷", "除"],
    "商的小数点": ["小数点", "商", "点"],
    "商的近似数": ["近似", "四舍五入", "保留", "约等于"],
    "循环小数": ["循环", "循环节"],
    "小数乘整数": ["乘", "整数", "×"],
    "小数乘小数": ["乘", "小数", "×"],
    "积的小数位数": ["小数位", "积"],
    "积的近似数": ["近似", "积", "四舍五入"],
    "用字母表示数": ["字母", "表示", "a=", "b="],
    "方程的意义": ["方程", "等式", "左右"],
    "解方程": ["解方程", "方程", "未知数", "x=", "x＝", "求x"],
    "列方程解决实际问题": ["设", "方程", "实际", "解决问题", "多少"],
    "数对表示位置": ["数对", "位置", "(", "行", "列"],
    "根据数对找位置": ["数对", "第", "行", "列"],
    "方向与路线": ["东", "南", "西", "北", "方向", "路线"],
    "可能与一定": ["一定", "可能", "不可能"],
    "不可能事件": ["不可能"],
    "可能性大小比较": ["更可能", "可能性", "机会", "较大", "较小"],
    "简单统计与预测": ["统计", "预测", "次数"],
    "平行四边形面积": ["平行四边形", "面积", "底", "高"],
    "三角形面积": ["三角形", "面积", "底", "高"],
    "梯形面积": ["梯形", "面积", "上底", "下底"],
    "组合图形面积": ["组合", "面积"],
    "两端都栽": ["两端", "植树", "棵", "间隔"],
    "两端不栽": ["两端不", "间隔", "棵"],
    "环形栽树": ["环形", "圆", "棵"],
    "方阵问题": ["方阵", "最外层"],
    "数与运算综合": ["计算", "运算"],
    "图形与几何综合": ["面积", "周长", "图形"],
    "统计与可能性综合": ["统计", "可能"],
}


def _stem_hint_score(text: str, point: str) -> int:
    hints = _KNOWLEDGE_HINTS.get(point) or [
        t
        for t in re.findall(r"[\u4e00-\u9fff]{2,}", point)
        if t not in {"以及", "及其", "关于", "下列", "基本", "常见"}
    ]
    return sum(1 for h in hints if h and h in text)


def _match_knowledge_label(
    stem: str,
    key_points: List[str],
    *,
    order_index: int = 0,
    allow_fallback: bool = True,
) -> Optional[str]:
    """只归入教材知识点；绝不把整道题干当作薄弱点标签。"""
    text = stem or ""
    if not key_points:
        return None

    if text:
        for point in key_points:
            if point and point in text:
                return point

        for point in key_points:
            tokens = [
                t
                for t in re.findall(r"[\u4e00-\u9fff]{2,}", point)
                if t not in {"以及", "及其", "关于", "下列", "基本", "常见"}
            ]
            if len(tokens) >= 2 and all(token in text for token in tokens[:2]):
                return point
            if len(tokens) == 1 and len(tokens[0]) >= 3 and tokens[0] in text:
                return point

        scored = sorted(
            (( _stem_hint_score(text, point), point) for point in key_points),
            key=lambda item: (-item[0], item[1]),
        )
        best_score, best_point = scored[0]
        second = scored[1][0] if len(scored) > 1 else 0
        # 有明确领先分，或至少命中 1 个关键词，即归因到该知识点
        if best_score >= 2 or (best_score >= 1 and best_score > second):
            return best_point
        if best_score >= 1:
            return best_point

    # 题干无法识别时：练习题通常按知识点顺序生成，用序号回落到本章知识点
    if allow_fallback:
        return key_points[order_index % len(key_points)]
    return None

def _chapter_strength_and_insight(
    *,
    chapter_title: str,
    attempts: int,
    correct_count: int,
    wrong_count: int,
    accuracy_rate: float,
    error_rate: float,
    students_attempted: int,
    open_review_count: int,
    due_count: int,
    key_points: List[str],
    weak_focuses: List[ClassChapterWeakFocus],
) -> tuple[str, str]:
    """结合归因到的知识点生成建议，不复述题干。"""
    points_preview = "、".join(key_points[:3]) if key_points else ""

    if attempts <= 0:
        return (
            "暂无数据",
            f"「{chapter_title}」尚无作答样本，暂不判定薄弱点。"
            "建议先布置 3～5 道摸底题，再按正确率决定精讲顺序。",
        )

    focus_bits = [
        f"{idx}.「{focus.label}」共错 {focus.wrong_count} 次"
        + (f"（该点错误率 {focus.error_rate}%）" if focus.attempt_count else "")
        for idx, focus in enumerate(weak_focuses[:3], start=1)
    ]
    focus_text = "；".join(focus_bits)
    # 分子分母是「作答次数」，不是人数，避免多人练习时误解
    attempt_note = (
        f"全班共作答 {attempts} 次（对 {correct_count}、错 {wrong_count}），"
        f"{students_attempted} 人练过"
    )

    if accuracy_rate >= 80 and attempts >= 5:
        level = "优势"
        if focus_bits:
            insight = (
                f"整体正确率 {accuracy_rate}%：{attempt_note}，掌握较好。"
                f"个别仍需巩固：{focus_text}。可安排拓展题后进入下一章。"
            )
        else:
            insight = (
                f"整体正确率 {accuracy_rate}%：{attempt_note}，错题分散。"
                f"可围绕{points_preview or '本章应用'}做拔高练习。"
            )
    elif error_rate >= 45 or (accuracy_rate < 60 and attempts >= 3):
        level = "薄弱"
        if focus_bits:
            top = weak_focuses[0]
            if len(weak_focuses) >= 2 and top.wrong_count >= max(2, weak_focuses[1].wrong_count * 2):
                insight = (
                    f"错误率 {error_rate}%：{attempt_note}。"
                    f"错因高度集中在「{top.label}」（共错 {top.wrong_count} 次）。"
                    "建议先板书拆步骤讲清该点，再当堂做同型变式核对，最后安排错题复习。"
                )
            elif len(weak_focuses) >= 2:
                insight = (
                    f"错误率 {error_rate}%：{attempt_note}。"
                    f"薄弱知识点：{focus_text}。"
                    f"建议分两段推进：先攻「{weak_focuses[0].label}」，再带「{weak_focuses[1].label}」，"
                    "配以分组订正与过程抽查。"
                )
            else:
                insight = (
                    f"错误率 {error_rate}%：{attempt_note}。"
                    f"薄弱知识点：{focus_text}。"
                    f"建议对照「{top.label}」的正确示范与错例讲解，课后布置同型巩固。"
                )
        else:
            insight = (
                f"错误率 {error_rate}%：{attempt_note}，错题尚未归到明确知识点。"
                f"建议按{points_preview or '本章知识点'}布置 3～5 道变式小测，定位短板后再针对性讲解。"
            )
    else:
        level = "一般"
        if focus_bits:
            insight = (
                f"正确率 {accuracy_rate}%、错误率 {error_rate}%：{attempt_note}。"
                f"相对薄弱知识点：{focus_text}。"
                "建议用针对性小测巩固这些点。"
            )
        else:
            insight = (
                f"正确率 {accuracy_rate}%、错误率 {error_rate}%：{attempt_note}，"
                f"尚未出现明显高频知识点短板。"
                f"可持续观察{points_preview or '本章练习'}。"
            )

    if due_count > 0:
        insight += f" 另有 {due_count} 道掌握度复习已到期，可一并催促。"
    elif open_review_count > 0:
        insight += f" 错题队列中还有 {open_review_count} 道未掌握。"

    return level, insight

async def _class_chapter_insights(
    db: AsyncSession,
    *,
    student_ids: List[UUID],
    courses: List[Course],
    now: datetime,
) -> List[ClassChapterInsight]:
    """按课程章节聚合班级作答正确率/错误率，并附复习队列与文字说明。"""
    if not courses:
        return []

    course_ids = [c.id for c in courses]
    title_by_course = {c.id: c.title for c in courses}

    chapter_result = await db.execute(
        select(CourseChapter)
        .where(CourseChapter.course_id.in_(course_ids))
        .order_by(CourseChapter.course_id, CourseChapter.order_index, CourseChapter.created_at)
    )
    chapters = list(chapter_result.scalars().all())
    if not chapters:
        return []

    attempt_map: Dict[UUID, dict] = {}
    review_map: Dict[UUID, dict] = {}
    # chapter_id -> exercise_id -> {wrong, total, stem}
    exercise_stats: Dict[UUID, Dict[UUID, dict]] = {}

    if student_ids:
        attempt_rows = await db.execute(
            select(
                CourseAttempt.chapter_id,
                func.count(CourseAttempt.id),
                func.count(case((CourseAttempt.is_correct.is_(True), 1))),
                func.count(func.distinct(CourseAttempt.user_id)),
            )
            .where(
                and_(
                    CourseAttempt.user_id.in_(student_ids),
                    CourseAttempt.course_id.in_(course_ids),
                )
            )
            .group_by(CourseAttempt.chapter_id)
        )
        for chapter_id, total, correct, students in attempt_rows.all():
            total_i = int(total or 0)
            correct_i = int(correct or 0)
            attempt_map[chapter_id] = {
                "attempts": total_i,
                "correct_count": correct_i,
                "students_attempted": int(students or 0),
            }

        review_rows = await db.execute(
            select(
                CourseReviewItem.chapter_id,
                func.count(CourseReviewItem.id),
                func.count(case((CourseReviewItem.next_review_at <= now, 1))),
            )
            .where(
                and_(
                    CourseReviewItem.user_id.in_(student_ids),
                    CourseReviewItem.course_id.in_(course_ids),
                    CourseReviewItem.mastered.is_(False),
                )
            )
            .group_by(CourseReviewItem.chapter_id)
        )
        for chapter_id, open_count, due_count in review_rows.all():
            review_map[chapter_id] = {
                "open_review_count": int(open_count or 0),
                "due_count": int(due_count or 0),
            }

        exercise_rows = await db.execute(
            select(
                CourseAttempt.chapter_id,
                CourseAttempt.exercise_id,
                func.count(CourseAttempt.id),
                func.count(case((CourseAttempt.is_correct.is_(False), 1))),
            )
            .where(
                and_(
                    CourseAttempt.user_id.in_(student_ids),
                    CourseAttempt.course_id.in_(course_ids),
                )
            )
            .group_by(CourseAttempt.chapter_id, CourseAttempt.exercise_id)
        )
        exercise_ids: List[UUID] = []
        for chapter_id, exercise_id, total, wrong in exercise_rows.all():
            wrong_i = int(wrong or 0)
            if wrong_i <= 0:
                continue
            exercise_ids.append(exercise_id)
            bucket = exercise_stats.setdefault(chapter_id, {})
            bucket[exercise_id] = {
                "wrong": wrong_i,
                "total": int(total or 0),
                "stem": "",
                "order_index": 0,
            }

        if exercise_ids:
            exercise_result = await db.execute(
                select(
                    CourseExercise.id,
                    CourseExercise.stem,
                    CourseExercise.order_index,
                ).where(CourseExercise.id.in_(exercise_ids))
            )
            meta_map = {
                row[0]: {"stem": row[1] or "", "order_index": int(row[2] or 0)}
                for row in exercise_result.all()
            }
            for bucket in exercise_stats.values():
                for exercise_id, payload in bucket.items():
                    meta = meta_map.get(exercise_id) or {}
                    payload["stem"] = meta.get("stem", "")
                    payload["order_index"] = int(meta.get("order_index") or 0)

    insights: List[ClassChapterInsight] = []
    for chapter in chapters:
        stats = attempt_map.get(chapter.id) or {}
        review = review_map.get(chapter.id) or {}
        attempts = int(stats.get("attempts") or 0)
        correct_count = int(stats.get("correct_count") or 0)
        wrong_count = max(0, attempts - correct_count)
        students_attempted = int(stats.get("students_attempted") or 0)
        open_review_count = int(review.get("open_review_count") or 0)
        due_count = int(review.get("due_count") or 0)
        accuracy_rate = round((correct_count / attempts) * 100, 1) if attempts else 0.0
        error_rate = round((wrong_count / attempts) * 100, 1) if attempts else 0.0

        stored_points = chapter.key_points if isinstance(chapter.key_points, list) else []
        key_points = resolve_chapter_foci(chapter.title or "", stored_points)[:6]

        focus_acc: Dict[str, dict] = {}
        for payload in (exercise_stats.get(chapter.id) or {}).values():
            label = _match_knowledge_label(
                payload.get("stem") or "",
                key_points,
                order_index=int(payload.get("order_index") or 0),
                allow_fallback=True,
            )
            if not label:
                continue
            entry = focus_acc.setdefault(
                label,
                {"wrong": 0, "total": 0},
            )
            entry["wrong"] += int(payload.get("wrong") or 0)
            entry["total"] += int(payload.get("total") or 0)

        weak_focuses = [
            ClassChapterWeakFocus(
                label=label,
                wrong_count=int(data["wrong"]),
                attempt_count=int(data["total"]),
                error_rate=round((data["wrong"] / data["total"]) * 100, 1) if data["total"] else 0.0,
                sample_stem="",
            )
            for label, data in focus_acc.items()
            if int(data["wrong"]) > 0
        ]
        weak_focuses.sort(key=lambda item: (-item.wrong_count, -item.error_rate, item.label))
        weak_focuses = weak_focuses[:4]

        level, insight = _chapter_strength_and_insight(
            chapter_title=chapter.title or "章节",
            attempts=attempts,
            correct_count=correct_count,
            wrong_count=wrong_count,
            accuracy_rate=accuracy_rate,
            error_rate=error_rate,
            students_attempted=students_attempted,
            open_review_count=open_review_count,
            due_count=due_count,
            key_points=key_points,
            weak_focuses=weak_focuses,
        )
        insights.append(
            ClassChapterInsight(
                course_id=chapter.course_id,
                course_title=title_by_course.get(chapter.course_id) or "课程",
                chapter_id=chapter.id,
                chapter_title=chapter.title or "章节",
                order_index=int(chapter.order_index or 0),
                attempts=attempts,
                correct_count=correct_count,
                wrong_count=wrong_count,
                accuracy_rate=accuracy_rate,
                error_rate=error_rate,
                students_attempted=students_attempted,
                open_review_count=open_review_count,
                due_count=due_count,
                strength_level=level,
                insight=insight,
                key_points=key_points,
                weak_focuses=weak_focuses,
            )
        )

    return insights


async def _students_in_classes(db: AsyncSession, class_names: List[str]) -> List[User]:
    if not class_names:
        return []
    result = await db.execute(
        select(User).where(and_(User.role == "student", User.class_name.in_(class_names)))
    )
    return list(result.scalars().all())


async def _profiles_map(db: AsyncSession, user_ids: List[UUID]) -> Dict[UUID, dict]:
    if not user_ids:
        return {}
    result = await db.execute(select(UserProfile).where(UserProfile.user_id.in_(user_ids)))
    mapping: Dict[UUID, dict] = {}
    for profile in result.scalars().all():
        mapping[profile.user_id] = profile.portrait if isinstance(profile.portrait, dict) else {}
    return mapping


async def _attempt_stats_by_user(
    db: AsyncSession,
    user_ids: List[UUID],
    since: Optional[datetime] = None,
) -> Dict[UUID, dict]:
    if not user_ids:
        return {}
    conditions = [Attempt.user_id.in_(user_ids)]
    if since is not None:
        conditions.append(Attempt.created_at >= since)

    correct_expr = func.sum(case((Attempt.is_correct.is_(True), 1), else_=0))
    rows = await db.execute(
        select(
            Attempt.user_id,
            func.count(Attempt.id),
            correct_expr,
            func.coalesce(func.sum(Attempt.duration_ms), 0),
            func.max(Attempt.created_at),
        )
        .where(and_(*conditions))
        .group_by(Attempt.user_id)
    )
    stats: Dict[UUID, dict] = {}
    for user_id, total, correct, duration_ms, last_active in rows.all():
        total_i = int(total or 0)
        correct_i = int(correct or 0)
        stats[user_id] = {
            "exercise_count": total_i,
            "correct_count": correct_i,
            "accuracy_rate": round((correct_i / total_i) * 100, 1) if total_i else 0.0,
            "study_minutes": int((duration_ms or 0) / 60000),
            "last_active_at": last_active,
        }

    # 合并班级课程练习
    course_conditions = [CourseAttempt.user_id.in_(user_ids)]
    if since is not None:
        course_conditions.append(CourseAttempt.created_at >= since)
    course_correct_expr = func.sum(case((CourseAttempt.is_correct.is_(True), 1), else_=0))
    course_rows = await db.execute(
        select(
            CourseAttempt.user_id,
            func.count(CourseAttempt.id),
            course_correct_expr,
            func.max(CourseAttempt.created_at),
        )
        .where(and_(*course_conditions))
        .group_by(CourseAttempt.user_id)
    )
    for user_id, total, correct, last_active in course_rows.all():
        total_i = int(total or 0)
        correct_i = int(correct or 0)
        existing = stats.get(user_id)
        if not existing:
            stats[user_id] = {
                "exercise_count": total_i,
                "correct_count": correct_i,
                "accuracy_rate": round((correct_i / total_i) * 100, 1) if total_i else 0.0,
                "study_minutes": total_i * 5,
                "last_active_at": last_active,
            }
            continue
        merged_total = int(existing["exercise_count"]) + total_i
        merged_correct = int(existing["correct_count"]) + correct_i
        existing["exercise_count"] = merged_total
        existing["correct_count"] = merged_correct
        existing["accuracy_rate"] = round((merged_correct / merged_total) * 100, 1) if merged_total else 0.0
        existing["study_minutes"] = int(existing.get("study_minutes") or 0) + total_i * 5
        prev_active = existing.get("last_active_at")
        if last_active and (not prev_active or last_active > prev_active):
            existing["last_active_at"] = last_active

    return stats


def _build_student_rows(
    students: List[User],
    portraits: Dict[UUID, dict],
    stats: Dict[UUID, dict],
    now: datetime,
    review_by_user: Optional[Dict[UUID, dict]] = None,
) -> List[ClassStudentRow]:
    rows: List[ClassStudentRow] = []
    review_by_user = review_by_user or {}
    for student, nickname in _filter_students_with_normal_nickname(students, portraits):
        st = stats.get(student.id, {})
        exercise_count = int(st.get("exercise_count") or 0)
        correct_count = int(st.get("correct_count") or 0)
        accuracy = float(st.get("accuracy_rate") or 0.0)
        last_active = st.get("last_active_at") or student.last_login
        if last_active and getattr(last_active, "tzinfo", None) is not None:
            last_active = last_active.replace(tzinfo=None)
        review = review_by_user.get(student.id) or {}
        weak = [
            ReviewWeakChapter(
                chapter_id=item["chapter_id"],
                chapter_title=item.get("chapter_title") or "章节",
                open_count=int(item.get("open_count") or 0),
            )
            for item in (review.get("weak_chapters") or [])
        ]
        rows.append(
            ClassStudentRow(
                user_id=student.id,
                nickname=nickname,
                class_name=student.class_name,
                exercise_count=exercise_count,
                correct_count=correct_count,
                accuracy_rate=accuracy,
                study_minutes=int(st.get("study_minutes") or 0),
                last_active_at=last_active,
                status=_student_status(exercise_count, accuracy, last_active, now),
                due_count=int(review.get("due_count") or 0),
                queued_count=int(review.get("queued_count") or 0),
                mastered_count=int(review.get("mastered_count") or 0),
                weak_chapters=weak,
            )
        )
    rows.sort(
        key=lambda r: (
            0 if r.status == "需关注" else 1 if r.status == "未开始" else 2,
            -r.due_count,
            -r.exercise_count,
        )
    )
    return rows


async def _named_students_in_classes(
    db: AsyncSession,
    class_names: List[str],
) -> List[User]:
    students = await _students_in_classes(db, class_names)
    if not students:
        return []
    portraits = await _profiles_map(db, [s.id for s in students])
    return [student for student, _ in _filter_students_with_normal_nickname(students, portraits)]


@router.get("/classes", response_model=TeacherClassListResponse)
async def list_teacher_classes(
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> TeacherClassListResponse:
    _require_teacher(user)
    courses = await _teacher_courses(db, user.id)
    class_names = _managed_class_names(user, courses)
    now = _utcnow()
    since = now - timedelta(days=7)
    students = await _named_students_in_classes(db, class_names)
    stats = await _attempt_stats_by_user(db, [s.id for s in students], since=since)

    by_class: Dict[str, List[User]] = {name: [] for name in class_names}
    for student in students:
        if student.class_name in by_class:
            by_class[student.class_name].append(student)

    options: List[TeacherClassOption] = []
    for name in class_names:
        members = by_class.get(name, [])
        active = sum(1 for s in members if s.id in stats)
        options.append(
            TeacherClassOption(class_name=name, student_count=len(members), active_7d=active)
        )
    return TeacherClassListResponse(classes=options)


@router.get("/overview", response_model=TeacherOverviewResponse)
async def teacher_overview(
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> TeacherOverviewResponse:
    _require_teacher(user)
    now = _utcnow()
    since = now - timedelta(days=7)

    courses = await _teacher_courses(db, user.id)
    class_names = _managed_class_names(user, courses)
    students = await _named_students_in_classes(db, class_names)
    student_ids = [s.id for s in students]
    stats_7d = await _attempt_stats_by_user(db, student_ids, since=since)
    stats_all = await _attempt_stats_by_user(db, student_ids)
    portraits = await _profiles_map(db, student_ids)

    course_ids = [c.id for c in courses]
    counts = await _chapter_exercise_counts(db, course_ids)

    published = sum(1 for c in courses if c.status == "published")
    draft = sum(1 for c in courses if c.status != "published")

    attempts_7d = sum(int(v["exercise_count"]) for v in stats_7d.values())
    correct_7d = sum(int(v["correct_count"]) for v in stats_7d.values())
    avg_acc = round((correct_7d / attempts_7d) * 100, 1) if attempts_7d else 0.0

    by_class: Dict[str, List[User]] = {name: [] for name in class_names}
    for student in students:
        if student.class_name in by_class:
            by_class[student.class_name].append(student)

    class_options: List[TeacherClassOption] = []
    for name in class_names:
        members = by_class.get(name, [])
        active = sum(1 for s in members if s.id in stats_7d)
        class_options.append(
            TeacherClassOption(class_name=name, student_count=len(members), active_7d=active)
        )

    all_rows = _build_student_rows(students, portraits, stats_all, now)
    attention_all = [r for r in all_rows if r.status in {"需关注", "未开始"}]
    attention = attention_all[:4]
    attention_total = len(attention_all)

    recent_courses = [
        TeacherOverviewCourse(
            id=c.id,
            title=c.title,
            status=c.status,
            class_scope=_normalize_scope(c.class_scope),
            chapter_count=counts.get(c.id, (0, 0))[0],
            exercise_count=counts.get(c.id, (0, 0))[1],
            updated_at=c.updated_at,
        )
        for c in courses[:5]
    ]

    pending = 0
    try:
        since_tz = datetime.now(timezone.utc) - timedelta(days=7)
        pending_result = await db.execute(
            select(func.count(CommunityPost.id)).where(CommunityPost.created_at >= since_tz)
        )
        pending = int(pending_result.scalar() or 0)
    except Exception:
        pending = 0

    pending_class_join = 0
    try:
        from app.models.class_join import ClassJoinApplication

        join_result = await db.execute(
            select(func.count()).select_from(ClassJoinApplication).where(
                ClassJoinApplication.status == "pending",
                ClassJoinApplication.target_teacher_id == user.id,
            )
        )
        pending_class_join = int(join_result.scalar() or 0)
    except Exception:
        pending_class_join = 0

    return TeacherOverviewResponse(
        course_total=len(courses),
        course_published=published,
        course_draft=draft,
        class_count=len(class_names),
        student_count=len(students),
        active_students_7d=len(stats_7d),
        attempts_7d=attempts_7d,
        avg_accuracy_7d=avg_acc,
        pending_community_posts=pending,
        pending_class_join=pending_class_join,
        classes=class_options,
        recent_courses=recent_courses,
        attention_students=attention,
        attention_total=attention_total,
    )


@router.get("/attention-students", response_model=AttentionStudentsResponse)
async def attention_students(
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> AttentionStudentsResponse:
    """需要关注学生完整名单，不截断。"""
    _require_teacher(user)
    now = _utcnow()
    courses = await _teacher_courses(db, user.id)
    class_names = _managed_class_names(user, courses)
    students = await _named_students_in_classes(db, class_names)
    student_ids = [s.id for s in students]
    stats_all = await _attempt_stats_by_user(db, student_ids)
    portraits = await _profiles_map(db, student_ids)
    all_rows = _build_student_rows(students, portraits, stats_all, now)
    rows = [r for r in all_rows if r.status in {"需关注", "未开始"}]
    return AttentionStudentsResponse(students=rows, total=len(rows))


@router.get("/class-insights", response_model=ClassInsightsResponse)
async def class_insights(
    class_name: Optional[str] = Query(None, description="班级名称，如 1班"),
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> ClassInsightsResponse:
    _require_teacher(user)
    now = _utcnow()
    since = now - timedelta(days=7)

    courses = await _teacher_courses(db, user.id)
    class_names = _managed_class_names(user, courses)
    selected = class_name if class_name in class_names else (class_names[0] if class_names else "")
    if not selected:
        return ClassInsightsResponse(class_name="", daily_activity=[])

    scoped_courses = [
        c
        for c in courses
        if not _normalize_scope(c.class_scope) or selected in _normalize_scope(c.class_scope)
    ]
    counts = await _chapter_exercise_counts(db, [c.id for c in scoped_courses])

    students = await _named_students_in_classes(db, [selected])
    student_ids = [s.id for s in students]
    stats_all = await _attempt_stats_by_user(db, student_ids)
    stats_7d = await _attempt_stats_by_user(db, student_ids, since=since)
    portraits = await _profiles_map(db, student_ids)
    review_bundle = await batch_review_stats_for_users(
        db,
        student_ids,
        course_ids=[c.id for c in scoped_courses] or None,
    )
    rows = _build_student_rows(students, portraits, stats_all, now, review_bundle.get("by_user"))

    attempts_7d = sum(int(v["exercise_count"]) for v in stats_7d.values())
    correct_all = sum(int(v["correct_count"]) for v in stats_all.values())
    total_all = sum(int(v["exercise_count"]) for v in stats_all.values())
    avg_acc = round((correct_all / total_all) * 100, 1) if total_all else 0.0
    avg_minutes = (
        int(sum(int(v.get("study_minutes") or 0) for v in stats_all.values()) / len(students))
        if students
        else 0
    )

    daily_activity = []
    if student_ids:
        day_expr = func.date(Attempt.created_at)
        daily_rows = await db.execute(
            select(day_expr, func.count(Attempt.id))
            .where(and_(Attempt.user_id.in_(student_ids), Attempt.created_at >= since))
            .group_by(day_expr)
            .order_by(day_expr)
        )
        daily_map = {str(d): int(c) for d, c in daily_rows.all()}
        course_day_expr = func.date(CourseAttempt.created_at)
        course_daily_rows = await db.execute(
            select(course_day_expr, func.count(CourseAttempt.id))
            .where(and_(CourseAttempt.user_id.in_(student_ids), CourseAttempt.created_at >= since))
            .group_by(course_day_expr)
        )
        for d, c in course_daily_rows.all():
            key = str(d)
            daily_map[key] = daily_map.get(key, 0) + int(c)
        for i in range(6, -1, -1):
            day = (now - timedelta(days=i)).date()
            key = str(day)
            daily_activity.append({"date": key, "attempts": daily_map.get(key, 0)})

    class_totals = review_bundle.get("class_totals") or {}
    review_summary = ClassReviewSummary(
        due_count=int(class_totals.get("due_count") or 0),
        queued_count=int(class_totals.get("queued_count") or 0),
        mastered_count=int(class_totals.get("mastered_count") or 0),
        weak_chapters=[
            ReviewWeakChapter(
                chapter_id=item["chapter_id"],
                chapter_title=item.get("chapter_title") or "章节",
                open_count=int(item.get("open_count") or 0),
            )
            for item in (review_bundle.get("weak_chapters") or [])
        ],
    )

    chapter_insights = await _class_chapter_insights(
        db,
        student_ids=student_ids,
        courses=scoped_courses,
        now=now,
    )

    return ClassInsightsResponse(
        class_name=selected,
        student_count=len(students),
        active_7d=len(stats_7d),
        inactive_students=sum(1 for r in rows if r.exercise_count == 0),
        at_risk_students=sum(1 for r in rows if r.status == "需关注"),
        attempts_7d=attempts_7d,
        avg_accuracy=avg_acc,
        avg_study_minutes=avg_minutes,
        courses=[
            ClassCourseCoverage(
                course_id=c.id,
                title=c.title,
                status=c.status,
                chapter_count=counts.get(c.id, (0, 0))[0],
                exercise_count=counts.get(c.id, (0, 0))[1],
            )
            for c in scoped_courses
        ],
        students=rows,
        daily_activity=daily_activity,
        review=review_summary,
        chapter_insights=chapter_insights,
    )


@router.get("/class-chapter-students", response_model=ClassChapterStudentsResponse)
async def class_chapter_students(
    chapter_id: UUID = Query(..., description="章节 ID"),
    class_name: Optional[str] = Query(None, description="班级名称，如 1班"),
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> ClassChapterStudentsResponse:
    """某一章节下，班级学生的练习对错与到期待复习明细。"""
    _require_teacher(user)
    now = _utcnow()

    courses = await _teacher_courses(db, user.id)
    class_names = _managed_class_names(user, courses)
    selected = class_name if class_name in class_names else (class_names[0] if class_names else "")
    if not selected:
        raise HTTPException(status_code=404, detail="暂无可管理班级")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter:
        raise HTTPException(status_code=404, detail="章节不存在")

    course = await db.get(Course, chapter.course_id)
    if not course or course.owner_user_id != user.id:
        raise HTTPException(status_code=403, detail="无权查看该章节")

    scope = _normalize_scope(course.class_scope)
    if scope and selected not in scope:
        raise HTTPException(status_code=403, detail="该课程未向此班级开放")

    students = await _named_students_in_classes(db, [selected])
    student_ids = [s.id for s in students]
    portraits = await _profiles_map(db, student_ids)

    exercise_total_row = await db.execute(
        select(func.count(CourseExercise.id)).where(CourseExercise.chapter_id == chapter_id)
    )
    chapter_exercise_total = int(exercise_total_row.scalar() or 0)

    attempt_by_user: Dict[UUID, dict] = {}
    review_by_user: Dict[UUID, dict] = {}

    if student_ids:
        # 按「每道题最近一次作答」统计，避免重做导致对+错 > 总题数
        latest_attempt_rows = await db.execute(
            select(
                CourseAttempt.user_id,
                CourseAttempt.exercise_id,
                CourseAttempt.is_correct,
                CourseAttempt.created_at,
            )
            .where(
                and_(
                    CourseAttempt.user_id.in_(student_ids),
                    CourseAttempt.chapter_id == chapter_id,
                )
            )
            .order_by(
                CourseAttempt.user_id.asc(),
                CourseAttempt.exercise_id.asc(),
                CourseAttempt.created_at.desc(),
            )
        )
        seen_pair: set[tuple[UUID, UUID]] = set()
        for user_id, exercise_id, is_correct, created_at in latest_attempt_rows.all():
            key = (user_id, exercise_id)
            if key in seen_pair:
                continue
            seen_pair.add(key)
            entry = attempt_by_user.setdefault(
                user_id,
                {
                    "exercise_count": 0,
                    "correct_count": 0,
                    "wrong_count": 0,
                    "last_active_at": None,
                },
            )
            entry["exercise_count"] = int(entry["exercise_count"]) + 1
            if is_correct is True:
                entry["correct_count"] = int(entry["correct_count"]) + 1
            else:
                # 判错或尚未出分，按未做对计入「错」，便于对+错=已做题数
                entry["wrong_count"] = int(entry["wrong_count"]) + 1
            prev_active = entry.get("last_active_at")
            if created_at and (not prev_active or created_at > prev_active):
                entry["last_active_at"] = created_at

        for entry in attempt_by_user.values():
            total_i = int(entry.get("exercise_count") or 0)
            correct_i = int(entry.get("correct_count") or 0)
            entry["accuracy_rate"] = round((correct_i / total_i) * 100, 1) if total_i else 0.0

        review_rows = await db.execute(
            select(
                CourseReviewItem.user_id,
                func.count(
                    case(
                        (
                            and_(
                                CourseReviewItem.mastered.is_(False),
                                CourseReviewItem.next_review_at <= now,
                            ),
                            1,
                        )
                    )
                ),
                func.count(case((CourseReviewItem.mastered.is_(False), 1))),
                func.count(case((CourseReviewItem.mastered.is_(True), 1))),
            )
            .where(
                and_(
                    CourseReviewItem.user_id.in_(student_ids),
                    CourseReviewItem.chapter_id == chapter_id,
                )
            )
            .group_by(CourseReviewItem.user_id)
        )
        for user_id, due_count, queued_count, mastered_count in review_rows.all():
            review_by_user[user_id] = {
                "due_count": int(due_count or 0),
                "queued_count": int(queued_count or 0),
                "mastered_count": int(mastered_count or 0),
            }

    # 复用班级章节聚合，保证顶部摘要与列表页一致
    chapter_insights = await _class_chapter_insights(
        db,
        student_ids=student_ids,
        courses=[course],
        now=now,
    )
    chapter_summary = next((item for item in chapter_insights if item.chapter_id == chapter_id), None)

    rows: List[ClassChapterStudentRow] = []
    for student, nickname in _filter_students_with_normal_nickname(students, portraits):
        st = attempt_by_user.get(student.id) or {}
        review = review_by_user.get(student.id) or {}
        exercise_count = int(st.get("exercise_count") or 0)
        correct_count = int(st.get("correct_count") or 0)
        wrong_count = int(st.get("wrong_count") or 0)
        accuracy = float(st.get("accuracy_rate") or 0.0)
        last_active = st.get("last_active_at")
        if last_active and getattr(last_active, "tzinfo", None) is not None:
            last_active = last_active.replace(tzinfo=None)
        due_count = int(review.get("due_count") or 0)
        status_label = _student_status(exercise_count, accuracy, last_active, now)
        if due_count > 0 and status_label != "未开始":
            status_label = "需关注"
        rows.append(
            ClassChapterStudentRow(
                user_id=student.id,
                nickname=nickname,
                exercise_count=exercise_count,
                correct_count=correct_count,
                wrong_count=wrong_count,
                accuracy_rate=accuracy,
                due_count=due_count,
                queued_count=int(review.get("queued_count") or 0),
                mastered_count=int(review.get("mastered_count") or 0),
                last_active_at=last_active,
                status=status_label,
            )
        )

    rows.sort(
        key=lambda r: (
            0 if r.status == "需关注" else 1 if r.status == "未开始" else 2,
            -r.due_count,
            -r.exercise_count,
            r.nickname,
        )
    )

    return ClassChapterStudentsResponse(
        class_name=selected,
        chapter_id=chapter.id,
        chapter_title=chapter.title or "章节",
        course_id=course.id,
        course_title=course.title or "课程",
        strength_level=(chapter_summary.strength_level if chapter_summary else "暂无数据"),
        accuracy_rate=float(chapter_summary.accuracy_rate if chapter_summary else 0.0),
        error_rate=float(chapter_summary.error_rate if chapter_summary else 0.0),
        attempts=int(chapter_summary.attempts if chapter_summary else 0),
        correct_count=int(chapter_summary.correct_count if chapter_summary else 0),
        wrong_count=int(chapter_summary.wrong_count if chapter_summary else 0),
        students_attempted=int(chapter_summary.students_attempted if chapter_summary else 0),
        due_count=int(chapter_summary.due_count if chapter_summary else 0),
        open_review_count=int(chapter_summary.open_review_count if chapter_summary else 0),
        chapter_exercise_total=chapter_exercise_total,
        weak_focuses=list(chapter_summary.weak_focuses) if chapter_summary else [],
        students=rows,
    )


@router.post("/students/{student_id}/nudge", response_model=StudentActionResponse)
async def nudge_student(
    student_id: UUID,
    payload: StudentNudgeRequest | None = None,
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> StudentActionResponse:
    _require_teacher(user)
    student = await db.get(User, student_id)
    if not student or (student.role or "student") != "student":
        raise HTTPException(status_code=404, detail="学生不存在")

    await _assert_teacher_owns_student(db, user, student)

    portraits = await _profiles_map(db, [student.id])
    nickname = (portraits.get(student.id) or {}).get("nickname") or "同学"
    stats = await _attempt_stats_by_user(db, [student.id])
    rows = _build_student_rows([student], portraits, stats, _utcnow())
    status_label = rows[0].status if rows else "正常"

    custom = (payload.message if payload else None) or ""
    custom = custom.strip()
    message = custom or _default_nudge_message(status_label, nickname)

    await _notify_student(
        db,
        recipient_id=student.id,
        actor_id=user.id,
        notification_type="class_nudge",
        title="老师提醒",
        message=message,
        payload={
            "student_user_id": str(student.id),
            "class_name": student.class_name,
            "status": status_label,
        },
    )
    await db.commit()
    return StudentActionResponse(ok=True, detail="已发送提醒")


@router.post("/students/{student_id}/remove", response_model=StudentActionResponse)
async def remove_student_from_class(
    student_id: UUID,
    user: User = Depends(_get_current_user),
    db: AsyncSession = Depends(get_db),
) -> StudentActionResponse:
    _require_teacher(user)
    student = await db.get(User, student_id)
    if not student or (student.role or "student") != "student":
        raise HTTPException(status_code=404, detail="学生不存在")

    await _assert_teacher_owns_student(db, user, student)
    old_class = student.class_name
    student.class_name = None

    await _notify_student(
        db,
        recipient_id=student.id,
        actor_id=user.id,
        notification_type="class_removed",
        title="你已被移出班级",
        message=f"老师已将你移出「{old_class}」。如需重新入班，请再次申请。",
        payload={
            "student_user_id": str(student.id),
            "class_name": old_class,
        },
    )
    await db.commit()
    return StudentActionResponse(ok=True, detail=f"已移出{old_class or '班级'}")

from typing import Dict, List, Optional
from datetime import datetime, timedelta, timezone
from fastapi import APIRouter, Depends, Query
from uuid import UUID
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_, case

from ..core.db import get_db
from ..schemas.reporting import (
    ProgressSummary,
    WeeklyReport,
    RadarDataPoint,
    RadarCourseOption,
    AbilityRadarResponse,
    LearningStatsResponse,
    RecommendedExercise,
    DashboardDataResponse,
    DailyDetailItem,
    DailyDetailResponse,
    StudentChapterStat,
    StudentChapterStatsResponse,
    StudentChapterWeakFocus,
)
from ..services.stats_service import StatsService
from app.models.subject import Attempt, ExerciseItem, QuestionGroup
from app.models.course import Course, CourseChapter, CourseAttempt, CourseExercise, CourseReviewItem
from app.models.user import User
from app.services.course_generation_service import resolve_chapter_foci
from app.services.course_review_service import count_due_reviews
import re


router = APIRouter()


# 模拟用户数据存储（保留用于缓存能力标签）


def _get_level_from_score(score: int) -> str:
    """根据分数确定等级"""
    if score >= 80:
        return "进阶"
    elif score >= 60:
        return "中级"
    elif score >= 40:
        return "初级"
    else:
        return "入门"


def _generate_radar_data(
    ability_tags: Dict[str, int],
    *,
    chapter_ids_by_label: Optional[Dict[str, str]] = None,
    attempted_labels: Optional[set] = None,
) -> List[RadarDataPoint]:
    """从能力标签生成雷达图数据；保留字典插入顺序（章节顺序）。"""
    if not ability_tags:
        return []
    items = list(ability_tags.items())[:8]
    id_map = chapter_ids_by_label or {}
    attempted = attempted_labels or set()
    return [
        RadarDataPoint(
            category=cat,
            score=score,
            chapter_id=id_map.get(cat),
            has_attempts=cat in attempted,
        )
        for cat, score in items
    ]


async def _course_chapter_label_ids(db: AsyncSession, course_id: UUID) -> Dict[str, str]:
    """短标题 → chapter_id，供雷达薄弱点跳转复习。"""
    chapter_result = await db.execute(
        select(CourseChapter)
        .where(CourseChapter.course_id == course_id)
        .order_by(CourseChapter.order_index.asc())
        .limit(8)
    )
    mapping: Dict[str, str] = {}
    for chapter in chapter_result.scalars().all():
        label = _short_chapter_label(chapter.title or "")
        if label and label not in mapping:
            mapping[label] = str(chapter.id)
    return mapping


def _course_scope_names(course: Course) -> List[str]:
    scope = course.class_scope if isinstance(course.class_scope, list) else []
    return [str(x).strip() for x in scope if str(x).strip()]


def _course_visible_to_class(course: Course, class_name: str) -> bool:
    names = _course_scope_names(course)
    if not names:
        return True
    if not class_name:
        return True
    return class_name in names


async def _list_radar_courses(
    db: AsyncSession,
    user_id: UUID,
    *,
    published_only: bool = True,
) -> List[Course]:
    """学生可见的班级课程（按更新时间倒序）。"""
    user = await db.get(User, user_id)
    class_name = (user.class_name or "").strip() if user else ""

    stmt = select(Course).order_by(Course.updated_at.desc()).limit(40)
    if published_only:
        stmt = select(Course).where(Course.status == "published").order_by(Course.updated_at.desc()).limit(40)
    result = await db.execute(stmt)
    courses = list(result.scalars().all())
    return [c for c in courses if _course_visible_to_class(c, class_name)]


async def _resolve_radar_course(
    db: AsyncSession,
    user_id: UUID,
    course_id: Optional[UUID] = None,
) -> tuple[Optional[Course], List[Course]]:
    """解析能力画像所用课程：指定 course_id，否则取最近更新的一门可见已发布课。"""
    available = await _list_radar_courses(db, user_id, published_only=True)
    if course_id:
        for course in available:
            if course.id == course_id:
                return course, available
        # 指定课不在可见列表时仍尝试直接读取（教师查看草稿等）
        course = await db.get(Course, course_id)
        if course:
            return course, available
        return None, available
    if not available:
        return None, available
    return available[0], available


async def _course_chapter_dimensions(db: AsyncSession, course_id: UUID) -> Dict[str, int]:
    """单门课程的章节作为雷达维度（最多 8 章，按 order_index）；标签去掉「第X章」。"""
    chapter_result = await db.execute(
        select(CourseChapter)
        .where(CourseChapter.course_id == course_id)
        .order_by(CourseChapter.order_index.asc())
        .limit(8)
    )
    chapters = list(chapter_result.scalars().all())
    dims: Dict[str, int] = {}
    for chapter in chapters:
        label = _short_chapter_label(chapter.title or "")
        if label and label not in dims:
            dims[label] = 0
    return dims


def _short_chapter_label(title: str) -> str:
    text = (title or "").strip()
    if not text:
        return ""
    text = re.sub(r"^第[零一二三四五六七八九十百千\d]+章\s*[、.．:：\-—]?\s*", "", text)
    text = re.sub(r"^Chapter\s*\d+\s*[:：.\-]?\s*", "", text, flags=re.IGNORECASE)
    text = re.sub(r"^Ch\.?\s*\d+\s*[:：.\-]?\s*", "", text, flags=re.IGNORECASE)
    return text.strip() or (title or "").strip()


async def _course_ability_from_attempts(
    db: AsyncSession,
    user_id: UUID,
    course_id: UUID,
) -> Dict[str, int]:
    """按章节统计班级课程练习正确率（0-100）。"""
    stmt = (
        select(
            CourseChapter.title,
            func.count(CourseAttempt.id).label("total"),
            func.count(case((CourseAttempt.is_correct.is_(True), 1))).label("correct"),
        )
        .select_from(CourseAttempt)
        .join(CourseChapter, CourseAttempt.chapter_id == CourseChapter.id)
        .where(
            CourseAttempt.user_id == user_id,
            CourseAttempt.course_id == course_id,
        )
        .group_by(CourseChapter.title)
    )
    result = await db.execute(stmt)
    ability: Dict[str, int] = {}
    for row in result.fetchall():
        label = _short_chapter_label(row.title or "")
        if not label:
            continue
        total = int(row.total or 0)
        correct = int(row.correct or 0)
        ability[label] = int((correct / total) * 100) if total > 0 else 0
    return ability

@router.get("/progress/{user_id}", response_model=ProgressSummary)
async def progress(
    user_id: UUID,
    subject_id: Optional[UUID] = Query(None),
    db: AsyncSession = Depends(get_db),
) -> ProgressSummary:
    """获取用户学习进度摘要"""
    stats_service = StatsService(db)
    stats = await stats_service.get_user_stats(str(user_id), str(subject_id) if subject_id else None)

    conditions = [Attempt.user_id == user_id]
    if subject_id:
        conditions.append(ExerciseItem.subject_id == subject_id)

    recent_stmt = (
        select(Attempt.exercise_item_id)
    )
    
    if subject_id:
        recent_stmt = recent_stmt.join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
        
    recent_stmt = (
        recent_stmt.where(and_(*conditions))
        .order_by(Attempt.created_at.desc())
        .limit(10)
    )
    recent_result = await db.execute(recent_stmt)
    recent_activity = [str(item_id) for item_id in recent_result.scalars().all()]

    return ProgressSummary(
        total_minutes=stats.total_study_minutes,
        # 当前系统暂无“知识节点完成”落库，先用已完成题目数作为进度节点
        completed_nodes=stats.completed_exercises // 5,  # 模拟已掌握概念 (随便给个比例)
        completed_exercises=stats.completed_exercises,
        recent_activity=recent_activity,
    )


@router.get("/daily-detail/{user_id}", response_model=DailyDetailResponse, summary="获取每日学习趋势")
async def get_daily_detail(
    user_id: UUID,
    subject_id: Optional[UUID] = Query(None),
    learning_path_id: Optional[str] = Query(None, description="学习计划ID"),
    days: int = Query(14, ge=1, le=90, description="查询天数"),
    db: AsyncSession = Depends(get_db),
) -> DailyDetailResponse:
    """获取用户每日学习详情趋势，支持按科目/学习计划过滤"""
    today = datetime.utcnow().date()
    items: list[DailyDetailItem] = []

    for i in range(days - 1, -1, -1):
        day = today - timedelta(days=i)
        day_start = datetime.combine(day, datetime.min.time())
        day_end = datetime.combine(day, datetime.max.time())

        # 总做题数
        total_stmt = select(func.count(Attempt.id))
        correct_stmt = select(func.count(Attempt.id))

        if learning_path_id:
            total_stmt = (
                total_stmt
                .join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
                .join(QuestionGroup, ExerciseItem.question_group_id == QuestionGroup.id)
                .where(and_(
                    Attempt.user_id == user_id,
                    Attempt.created_at >= day_start,
                    Attempt.created_at <= day_end,
                    QuestionGroup.learning_path_id == learning_path_id,
                ))
            )
            correct_stmt = (
                correct_stmt
                .join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
                .join(QuestionGroup, ExerciseItem.question_group_id == QuestionGroup.id)
                .where(and_(
                    Attempt.user_id == user_id,
                    Attempt.created_at >= day_start,
                    Attempt.created_at <= day_end,
                    Attempt.is_correct == True,
                    QuestionGroup.learning_path_id == learning_path_id,
                ))
            )
        elif subject_id:
            total_stmt = (
                total_stmt
                .join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
                .where(and_(
                    Attempt.user_id == user_id,
                    Attempt.created_at >= day_start,
                    Attempt.created_at <= day_end,
                    ExerciseItem.subject_id == subject_id,
                ))
            )
            correct_stmt = (
                correct_stmt
                .join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
                .where(and_(
                    Attempt.user_id == user_id,
                    Attempt.created_at >= day_start,
                    Attempt.created_at <= day_end,
                    Attempt.is_correct == True,
                    ExerciseItem.subject_id == subject_id,
                ))
            )
        else:
            total_stmt = total_stmt.where(and_(
                Attempt.user_id == user_id,
                Attempt.created_at >= day_start,
                Attempt.created_at <= day_end,
            ))
            correct_stmt = correct_stmt.where(and_(
                Attempt.user_id == user_id,
                Attempt.created_at >= day_start,
                Attempt.created_at <= day_end,
                Attempt.is_correct == True,
            ))

        total_result = await db.execute(total_stmt)
        exercises_count = int(total_result.scalar() or 0)

        correct_result = await db.execute(correct_stmt)
        correct_count = int(correct_result.scalar() or 0)

        # 合并班级课程练习作答（实时学情）
        if not learning_path_id and not subject_id:
            course_total = await db.execute(
                select(func.count(CourseAttempt.id)).where(
                    and_(
                        CourseAttempt.user_id == user_id,
                        CourseAttempt.created_at >= day_start,
                        CourseAttempt.created_at <= day_end,
                    )
                )
            )
            course_correct = await db.execute(
                select(func.count(CourseAttempt.id)).where(
                    and_(
                        CourseAttempt.user_id == user_id,
                        CourseAttempt.created_at >= day_start,
                        CourseAttempt.created_at <= day_end,
                        CourseAttempt.is_correct.is_(True),
                    )
                )
            )
            exercises_count += int(course_total.scalar() or 0)
            correct_count += int(course_correct.scalar() or 0)

        items.append(DailyDetailItem(
            date=day.isoformat(),
            exercises_count=exercises_count,
            correct_count=correct_count,
            study_minutes=exercises_count * 5,
        ))

    return DailyDetailResponse(items=items, total_days=len(items))


@router.get("/weekly/{user_id}", response_model=WeeklyReport)
async def weekly_report(
    user_id: UUID,
    subject_id: Optional[UUID] = Query(None),
    db: AsyncSession = Depends(get_db),
) -> WeeklyReport:
    """获取用户周报"""
    stats_service = StatsService(db)
    stats = await stats_service.get_user_stats(str(user_id), str(subject_id) if subject_id else None)
    ability_data = await stats_service.get_ability_data(str(user_id), str(subject_id) if subject_id else None)
    wrong_details = await stats_service.get_wrong_details_by_topic(str(user_id), str(subject_id) if subject_id else None)

    # 构建薄弱项：基于真实错题数据生成描述
    weaknesses: Dict[str, str] = {}
    for tag, score in (ability_data or {}).items():
        if score < 60 or tag in wrong_details:
            # 从错题详情构建具体描述
            details = wrong_details.get(tag, [])
            if details:
                total_wrong = sum(d["wrong_count"] for d in details)
                stems = [d["stem_preview"] for d in details if d["stem_preview"]]
                desc_parts = [f"累计答错 {total_wrong} 次"]
                if score < 100:
                    desc_parts.append(f"正确率 {score}%")
                if stems:
                    desc_parts.append("典型错题: " + "; ".join(stems[:2]))
                weaknesses[tag] = "，".join(desc_parts)
            elif score < 60:
                weaknesses[tag] = f"正确率仅 {score}%，建议加强练习"

    week_start = datetime.utcnow() - timedelta(days=7)
    
    total_conditions = [
        Attempt.user_id == user_id,
        Attempt.created_at >= week_start
    ]
    
    total_stmt = select(func.count(Attempt.id))
    if subject_id:
        total_stmt = total_stmt.join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
        total_stmt = total_stmt.where(and_(*total_conditions, ExerciseItem.subject_id == subject_id))
    else:
        total_stmt = total_stmt.where(and_(*total_conditions))
        
    total_result = await db.execute(total_stmt)
    total_submissions = int(total_result.scalar() or 0)

    correct_conditions = [
        Attempt.user_id == user_id,
        Attempt.created_at >= week_start,
        Attempt.is_correct == True
    ]

    correct_stmt = select(func.count(Attempt.id))
    if subject_id:
        correct_stmt = correct_stmt.join(ExerciseItem, Attempt.exercise_item_id == ExerciseItem.id)
        correct_stmt = correct_stmt.where(and_(*correct_conditions, ExerciseItem.subject_id == subject_id))
    else:
        correct_stmt = correct_stmt.where(and_(*correct_conditions))
        
    correct_result = await db.execute(correct_stmt)
    correct_submissions = int(correct_result.scalar() or 0)

    if not subject_id:
        course_total = await db.execute(
            select(func.count(CourseAttempt.id)).where(
                and_(CourseAttempt.user_id == user_id, CourseAttempt.created_at >= week_start)
            )
        )
        course_correct = await db.execute(
            select(func.count(CourseAttempt.id)).where(
                and_(
                    CourseAttempt.user_id == user_id,
                    CourseAttempt.created_at >= week_start,
                    CourseAttempt.is_correct.is_(True),
                )
            )
        )
        total_submissions += int(course_total.scalar() or 0)
        correct_submissions += int(course_correct.scalar() or 0)

        # 用班级课程章节正确率补充薄弱点
        course_ability = (
            select(
                CourseChapter.title,
                func.count(CourseAttempt.id).label("total"),
                func.count(case((CourseAttempt.is_correct.is_(True), 1))).label("correct"),
            )
            .select_from(CourseAttempt)
            .join(CourseChapter, CourseAttempt.chapter_id == CourseChapter.id)
            .where(CourseAttempt.user_id == user_id)
            .group_by(CourseChapter.title)
        )
        for row in (await db.execute(course_ability)).fetchall():
            label = _short_chapter_label(row.title or "")
            total = int(row.total or 0)
            correct = int(row.correct or 0)
            score = int((correct / total) * 100) if total else 0
            if label and score < 60 and label not in weaknesses:
                weaknesses[label] = f"正确率仅 {score}%，建议加强练习"

    weekly_accuracy = (correct_submissions / total_submissions) if total_submissions else 0.0

    highlights: List[str] = []
    if total_submissions == 0:
        highlights.append("本周暂无练习记录，建议先完成 1 道基础题进行热身")
    else:
        highlights.append(f"本周共提交 {total_submissions} 次练习")
        highlights.append(f"本周正确率 {int(weekly_accuracy * 100)}%")
        if stats.streak_days:
            highlights.append(f"当前连续学习 {stats.streak_days} 天")

    recommendations: List[str] = []

    due_count = await count_due_reviews(db, user_id)
    if due_count > 0:
        recommendations.append(f"有 {due_count} 道到期错题，建议先完成掌握度复习")

    if weaknesses:
        weak_label = next(iter(weaknesses.keys()))
        recommendations.append(f"建议重点加强「{weak_label}」：可回到班级课程对应章节再练")

    if total_submissions == 0:
        recommendations.append("建议今天先用 15-20 分钟完成一次班级课程练习，建立学习节奏")
    else:
        recommendations.append("建议每天保持约 30 分钟学习，优先完成班级课程与到期复习")

    # 仅在本周确有练习、且无到期错题/薄弱点时鼓励推进；零练习时不要说「节奏不错」
    if total_submissions > 0 and due_count <= 0 and not weaknesses:
        recommendations.append("当前节奏不错，可继续推进班级课程新章节")
    elif total_submissions == 0 and due_count <= 0:
        recommendations.append("先完成一章基础练习后，学情与建议会随正确率更新")

    return WeeklyReport(
        highlights=highlights,
        weaknesses=weaknesses,
        recommendations=recommendations[:4],
    )


async def _build_ability_radar_response(
    user_id: UUID,
    db: AsyncSession,
    ability_tags: Optional[str] = None,
    ability_data: Optional[Dict[str, int]] = None,
    subject_key: Optional[str] = None,
    subject_id: Optional[UUID] = None,
    course_id: Optional[UUID] = None,
) -> AbilityRadarResponse:
    """
    获取用户能力雷达图数据。

    一门课一张雷达：维度来自该课章节；多课时由 course_id 指定，
    未指定则默认最近更新的一门已发布班级课程。
    """
    import json

    course, available = await _resolve_radar_course(db, user_id, course_id)
    available_options = [
        RadarCourseOption(course_id=str(c.id), title=(c.title or "未命名课程").strip() or "未命名课程")
        for c in available
    ]

    parsed_abilities: Dict[str, int] = dict(ability_data or {})

    if not parsed_abilities and ability_tags:
        try:
            parsed_abilities = json.loads(ability_tags)
        except json.JSONDecodeError:
            pass

    if not parsed_abilities:
        stats_service = StatsService(db)
        parsed_abilities = await stats_service.get_ability_data(str(user_id), None)

    course_dims: Dict[str, int] = {}
    course_scores: Dict[str, int] = {}
    chapter_ids_by_label: Dict[str, str] = {}
    course_title: Optional[str] = None
    resolved_course_id: Optional[str] = None
    if course:
        resolved_course_id = str(course.id)
        course_title = (course.title or "未命名课程").strip() or "未命名课程"
        course_dims = await _course_chapter_dimensions(db, course.id)
        course_scores = await _course_ability_from_attempts(db, user_id, course.id)
        chapter_ids_by_label = await _course_chapter_label_ids(db, course.id)

    if course_dims:
        # 章节铺底 + 班级课程作答正确率覆盖；不再混入旧题库 subject 能力标签
        merged = dict(course_dims)
        merged.update(course_scores)
        parsed_abilities = merged
        attempted_labels = set(course_scores.keys())
    else:
        parsed_abilities = {}
        attempted_labels = set()

    radar_data = _generate_radar_data(
        parsed_abilities,
        chapter_ids_by_label=chapter_ids_by_label,
        attempted_labels=attempted_labels,
    )
    overall_score = int(sum(p.score for p in radar_data) / len(radar_data)) if radar_data else 0
    level = _get_level_from_score(overall_score) if radar_data else "--"

    if not available_options and not course:
        summary = "暂无已发布班级课程，发布课程后将按章节生成能力画像。"
    elif not radar_data:
        summary = f"「{course_title or '当前课程'}」暂无章节，完善目录后可生成能力画像。"
    elif overall_score >= 80:
        summary = f"「{course_title}」各章节表现出色，可以挑战进阶内容！"
    elif overall_score >= 60:
        summary = f"「{course_title}」已掌握部分章节，继续加强薄弱环节。"
    elif overall_score >= 40:
        summary = f"「{course_title}」正在稳步进步，建议多做本章练习巩固。"
    elif any(p.score > 0 for p in radar_data):
        summary = f"「{course_title}」刚开始练习，建议从基础章节循序渐进。"
    else:
        summary = f"「{course_title}」已加载章节维度，完成练习后会更新各维度得分。"

    return AbilityRadarResponse(
        data=radar_data,
        overall_score=overall_score,
        level=level,
        summary=summary,
        course_id=resolved_course_id,
        course_title=course_title,
        available_courses=available_options,
    )


@router.get("/radar/{user_id}", response_model=AbilityRadarResponse, summary="获取能力雷达数据")
async def get_ability_radar(
    user_id: UUID,
    ability_tags: Optional[str] = Query(None, description="能力标签JSON"),
    subject_key: Optional[str] = Query(None, description="学科标识（已弃用）"),
    subject_id: Optional[UUID] = Query(None, description="学科UUID（已弃用）"),
    course_id: Optional[UUID] = Query(None, description="课程UUID；不传则默认最近一门已发布班课"),
    db: AsyncSession = Depends(get_db),
) -> AbilityRadarResponse:
    return await _build_ability_radar_response(
        user_id=user_id,
        db=db,
        ability_tags=ability_tags,
        ability_data=None,
        subject_key=subject_key,
        subject_id=subject_id,
        course_id=course_id,
    )


def _student_chapter_strength_and_insight(
    *,
    chapter_title: str,
    attempts: int,
    correct_count: int,
    wrong_count: int,
    accuracy_rate: float,
    error_rate: float,
    due_count: int,
    open_review_count: int,
    key_points: List[str],
    weak_focuses: List[StudentChapterWeakFocus],
) -> tuple[str, str]:
    """针对学生本人的章节判定与行动建议（不做班级文案）。"""
    points_preview = "、".join(key_points[:3]) if key_points else ""
    fatal = [f.label for f in weak_focuses[:2]]
    fatal_text = "、".join(fatal)

    if attempts <= 0:
        return (
            "暂无数据",
            f"「{chapter_title}」你还没做过练习。先完成几道本章题，再看自己的薄弱点。",
        )

    attempt_note = f"你共作答 {attempts} 次（对 {correct_count}、错 {wrong_count}）"

    if accuracy_rate >= 80 and attempts >= 3:
        level = "优势"
        if fatal_text:
            insight = (
                f"正确率 {accuracy_rate}%：{attempt_note}，整体掌握较好。"
                f"仍有小缺口：{fatal_text}。可做一两道拓展题后进入下一章。"
            )
        else:
            insight = (
                f"正确率 {accuracy_rate}%：{attempt_note}，错题分散。"
                f"可围绕{points_preview or '本章应用'}做拔高练习。"
            )
    elif error_rate >= 40 or (accuracy_rate < 60 and attempts >= 2):
        level = "薄弱"
        if fatal_text:
            insight = (
                f"错误率 {error_rate}%：{attempt_note}。"
                f"你当前最致命的问题是：{fatal_text}。"
                "建议先回看对应知识点例题，再去做掌握度复习巩固。"
            )
        else:
            insight = (
                f"错误率 {error_rate}%：{attempt_note}，错题尚未归到明确知识点。"
                f"建议按{points_preview or '本章知识点'}逐项重练，先补最常错的题型。"
            )
    else:
        level = "一般"
        if fatal_text:
            insight = (
                f"正确率 {accuracy_rate}%、错误率 {error_rate}%：{attempt_note}。"
                f"相对薄弱：{fatal_text}。用针对性小练巩固这几处即可。"
            )
        else:
            insight = (
                f"正确率 {accuracy_rate}%、错误率 {error_rate}%：{attempt_note}，"
                f"尚未出现明显致命短板。可持续练习{points_preview or '本章内容'}。"
            )

    if due_count > 0:
        insight += f" 另有 {due_count} 道掌握度复习已到期，建议今天先清掉。"
    elif open_review_count > 0:
        insight += f" 错题队列里还有 {open_review_count} 道未掌握。"

    return level, insight


@router.get(
    "/chapter-stats/{user_id}",
    response_model=StudentChapterStatsResponse,
    summary="获取学生章节正确率/错误率",
)
async def get_student_chapter_stats(
    user_id: UUID,
    course_id: Optional[UUID] = Query(None, description="课程UUID；不传则默认最近一门已发布班课"),
    db: AsyncSession = Depends(get_db),
) -> StudentChapterStatsResponse:
    """与教师端班级学情同结构，但只聚合该学生本人作答与致命错点。"""
    # 复用教师端知识点归因，避免重复维护匹配规则
    from app.routers.teacher import _match_knowledge_label

    # DB 里 next_review_at 多为 naive UTC，勿用 timezone-aware now
    now = datetime.utcnow()
    course, available = await _resolve_radar_course(db, user_id, course_id)
    available_options = [
        RadarCourseOption(
            course_id=str(c.id),
            title=(c.title or "未命名课程").strip() or "未命名课程",
        )
        for c in available
    ]
    if not course:
        return StudentChapterStatsResponse(available_courses=available_options)

    chapter_result = await db.execute(
        select(CourseChapter)
        .where(CourseChapter.course_id == course.id)
        .order_by(CourseChapter.order_index.asc(), CourseChapter.created_at.asc())
    )
    chapters = list(chapter_result.scalars().all())
    if not chapters:
        return StudentChapterStatsResponse(
            course_id=str(course.id),
            course_title=(course.title or "未命名课程").strip() or "未命名课程",
            chapters=[],
            available_courses=available_options,
        )

    attempt_rows = await db.execute(
        select(
            CourseAttempt.chapter_id,
            func.count(CourseAttempt.id),
            func.count(case((CourseAttempt.is_correct.is_(True), 1))),
        )
        .where(
            and_(
                CourseAttempt.user_id == user_id,
                CourseAttempt.course_id == course.id,
            )
        )
        .group_by(CourseAttempt.chapter_id)
    )
    attempt_map: Dict[UUID, dict] = {}
    for chapter_id, total, correct in attempt_rows.all():
        attempt_map[chapter_id] = {
            "attempts": int(total or 0),
            "correct_count": int(correct or 0),
        }

    review_rows = await db.execute(
        select(
            CourseReviewItem.chapter_id,
            func.count(CourseReviewItem.id),
            func.count(case((CourseReviewItem.next_review_at <= now, 1))),
        )
        .where(
            and_(
                CourseReviewItem.user_id == user_id,
                CourseReviewItem.course_id == course.id,
                CourseReviewItem.mastered.is_(False),
            )
        )
        .group_by(CourseReviewItem.chapter_id)
    )
    review_map: Dict[UUID, dict] = {}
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
                CourseAttempt.user_id == user_id,
                CourseAttempt.course_id == course.id,
            )
        )
        .group_by(CourseAttempt.chapter_id, CourseAttempt.exercise_id)
    )
    exercise_stats: Dict[UUID, Dict[UUID, dict]] = {}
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

    stats: List[StudentChapterStat] = []
    for chapter in chapters:
        row = attempt_map.get(chapter.id) or {}
        review = review_map.get(chapter.id) or {}
        attempts = int(row.get("attempts") or 0)
        correct_count = int(row.get("correct_count") or 0)
        wrong_count = max(0, attempts - correct_count)
        due_count = int(review.get("due_count") or 0)
        open_review_count = int(review.get("open_review_count") or 0)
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
            entry = focus_acc.setdefault(label, {"wrong": 0, "total": 0})
            entry["wrong"] += int(payload.get("wrong") or 0)
            entry["total"] += int(payload.get("total") or 0)

        weak_focuses = [
            StudentChapterWeakFocus(
                label=label,
                wrong_count=int(data["wrong"]),
                attempt_count=int(data["total"]),
                error_rate=round((data["wrong"] / data["total"]) * 100, 1) if data["total"] else 0.0,
            )
            for label, data in focus_acc.items()
            if int(data["wrong"]) > 0
        ]
        weak_focuses.sort(key=lambda item: (-item.wrong_count, -item.error_rate, item.label))
        weak_focuses = weak_focuses[:4]

        level, insight = _student_chapter_strength_and_insight(
            chapter_title=chapter.title or "章节",
            attempts=attempts,
            correct_count=correct_count,
            wrong_count=wrong_count,
            accuracy_rate=accuracy_rate,
            error_rate=error_rate,
            due_count=due_count,
            open_review_count=open_review_count,
            key_points=key_points,
            weak_focuses=weak_focuses,
        )

        stats.append(
            StudentChapterStat(
                chapter_id=str(chapter.id),
                chapter_title=chapter.title or "章节",
                order_index=int(chapter.order_index or 0),
                attempts=attempts,
                correct_count=correct_count,
                wrong_count=wrong_count,
                accuracy_rate=accuracy_rate,
                error_rate=error_rate,
                due_count=due_count,
                open_review_count=open_review_count,
                strength_level=level,
                insight=insight,
                key_points=key_points,
                weak_focuses=weak_focuses,
            )
        )

    return StudentChapterStatsResponse(
        course_id=str(course.id),
        course_title=(course.title or "未命名课程").strip() or "未命名课程",
        chapters=stats,
        available_courses=available_options,
    )


@router.get("/stats/{user_id}", response_model=LearningStatsResponse, summary="获取学习统计")
async def get_learning_stats(
    user_id: UUID,
    db: AsyncSession = Depends(get_db)
) -> LearningStatsResponse:
    """获取用户真实学习统计数据（从数据库查询）"""
    stats_service = StatsService(db)
    return await stats_service.get_user_stats(str(user_id))


@router.get("/dashboard/{user_id}", response_model=DashboardDataResponse, summary="获取仪表盘数据")
async def get_dashboard_data(
    user_id: UUID,
    ability_tags: Optional[str] = Query(None, description="能力标签JSON"),
    subject_key: Optional[str] = Query(None, description="学科标识"),
    subject_id: Optional[UUID] = Query(None, description="学科UUID"),
    course_id: Optional[UUID] = Query(None, description="课程UUID"),
    db: AsyncSession = Depends(get_db)
) -> DashboardDataResponse:
    """
    获取仪表盘综合数据

    一次请求获取：
    - 能力雷达图数据
    - 学习统计数据
    - 推荐练习题
    - 下一课建议
    """
    # 获取雷达数据（使用真实能力数据）
    stats_service = StatsService(db)
    ability_data = await stats_service.get_ability_data(
        str(user_id), str(subject_id) if subject_id else None
    )

    # 如果用户提供了ability_tags，优先使用
    if ability_tags:
        import json
        try:
            ability_data = json.loads(ability_tags)
        except json.JSONDecodeError:
            pass

    radar = await _build_ability_radar_response(
        user_id=user_id,
        db=db,
        ability_data=ability_data,
        subject_key=subject_key,
        subject_id=subject_id,
        course_id=course_id,
    )

    # 获取统计数据
    stats = await stats_service.get_user_stats(str(user_id))

    # 生成推荐练习
    recommendations = []

    # 找出薄弱项推荐
    weak_categories = [p for p in radar.data if p.score < 60]
    if weak_categories:
        weak_categories.sort(key=lambda x: x.score)
        for weak in weak_categories[:3]:
            recommendations.append(RecommendedExercise(
                id=f"rec-{weak.category}",
                title=f"{weak.category}强化练习",
                difficulty=2,
                category=weak.category,
                reason=f"加强「{weak.category}」能力"
            ))

    # 推荐不足时，用雷达维度（班级课程章节）补齐
    if len(recommendations) < 3:
        for point in radar.data:
            if len(recommendations) >= 3:
                break
            rec_id = f"gen-{point.category}"
            if rec_id not in [r.id for r in recommendations]:
                recommendations.append(RecommendedExercise(
                    id=rec_id,
                    title=f"{point.category}基础练习",
                    difficulty=1,
                    category=point.category,
                    reason="巩固班级课程章节"
                ))

    # 下一课由前端班级课程列表决定，不再用旧学科薄弱点拼标题
    return DashboardDataResponse(
        radar=radar,
        stats=stats,
        recommendations=recommendations[:3],
        next_lesson=None,
        next_lesson_title=None,
    )

from typing import Dict, List, Optional
from pydantic import BaseModel, Field


class ProgressSummary(BaseModel):
    total_minutes: int
    completed_nodes: int
    completed_exercises: int
    recent_activity: List[str]


class WeeklyReport(BaseModel):
    highlights: List[str]
    weaknesses: Dict[str, str]
    recommendations: List[str]


class RadarDataPoint(BaseModel):
    """能力雷达图数据点"""
    category: str
    score: int
    full_score: int = 100
    chapter_id: Optional[str] = None
    has_attempts: bool = False


class RadarCourseOption(BaseModel):
    """能力画像可选课程"""
    course_id: str
    title: str


class AbilityRadarResponse(BaseModel):
    """能力雷达图响应"""
    data: List[RadarDataPoint]
    overall_score: int
    level: str
    summary: str
    course_id: Optional[str] = None
    course_title: Optional[str] = None
    available_courses: List[RadarCourseOption] = []


class LearningStatsResponse(BaseModel):
    """学习统计响应"""
    total_exercises: int
    completed_exercises: int
    accuracy_rate: float
    total_study_minutes: int
    streak_days: int
    weekly_activity: List[int]  # 最近7天的学习时长


class RecommendedExercise(BaseModel):
    """推荐练习题"""
    id: str
    title: str
    difficulty: int
    category: str
    reason: str


class DashboardDataResponse(BaseModel):
    """仪表盘综合数据响应"""
    radar: AbilityRadarResponse
    stats: LearningStatsResponse
    recommendations: List[RecommendedExercise]
    next_lesson: Optional[str] = None
    next_lesson_title: Optional[str] = None


class DailyDetailItem(BaseModel):
    """每日学习详情"""
    date: str                # "2026-03-22"
    exercises_count: int     # 当日做题数
    correct_count: int       # 正确数
    study_minutes: int       # 学习时长(分钟)


class DailyDetailResponse(BaseModel):
    """每日学习趋势数据"""
    items: List[DailyDetailItem]
    total_days: int


class StudentChapterWeakFocus(BaseModel):
    """学生章节内薄弱知识点"""
    label: str
    wrong_count: int = 0
    attempt_count: int = 0
    error_rate: float = 0.0


class StudentChapterStat(BaseModel):
    """学生单章正确率 / 错误率与建议"""
    chapter_id: str
    chapter_title: str
    order_index: int = 0
    attempts: int = 0
    correct_count: int = 0
    wrong_count: int = 0
    accuracy_rate: float = 0.0
    error_rate: float = 0.0
    due_count: int = 0
    open_review_count: int = 0
    strength_level: str = "暂无数据"  # 优势 | 一般 | 薄弱 | 暂无数据
    insight: str = ""
    key_points: List[str] = Field(default_factory=list)
    weak_focuses: List[StudentChapterWeakFocus] = Field(default_factory=list)


class StudentChapterStatsResponse(BaseModel):
    """学生章节正确率 / 错误率（单课）"""
    course_id: Optional[str] = None
    course_title: Optional[str] = None
    chapters: List[StudentChapterStat] = Field(default_factory=list)
    available_courses: List[RadarCourseOption] = Field(default_factory=list)
from datetime import datetime
from typing import List, Optional
from uuid import UUID

from pydantic import BaseModel, Field


class TeacherClassOption(BaseModel):
    class_name: str
    student_count: int = 0
    active_7d: int = 0


class TeacherOverviewCourse(BaseModel):
    id: UUID
    title: str
    status: str
    class_scope: List[str] = Field(default_factory=list)
    chapter_count: int = 0
    exercise_count: int = 0
    updated_at: Optional[datetime] = None


class TeacherOverviewResponse(BaseModel):
    course_total: int = 0
    course_published: int = 0
    course_draft: int = 0
    class_count: int = 0
    student_count: int = 0
    active_students_7d: int = 0
    attempts_7d: int = 0
    avg_accuracy_7d: float = 0.0
    pending_community_posts: int = 0
    pending_class_join: int = 0
    classes: List[TeacherClassOption] = Field(default_factory=list)
    recent_courses: List[TeacherOverviewCourse] = Field(default_factory=list)
    attention_students: List["ClassStudentRow"] = Field(default_factory=list)
    attention_total: int = 0


class AttentionStudentsResponse(BaseModel):
    """需要关注学生完整名单（不截断）"""

    students: List["ClassStudentRow"] = Field(default_factory=list)
    total: int = 0


class ReviewWeakChapter(BaseModel):
    chapter_id: UUID
    chapter_title: str
    open_count: int = 0


class ClassReviewSummary(BaseModel):
    """班级掌握度复习合计"""
    due_count: int = 0
    queued_count: int = 0
    mastered_count: int = 0
    weak_chapters: List[ReviewWeakChapter] = Field(default_factory=list)


class ClassStudentRow(BaseModel):
    user_id: UUID
    nickname: str
    class_name: Optional[str] = None
    exercise_count: int = 0
    correct_count: int = 0
    accuracy_rate: float = 0.0
    study_minutes: int = 0
    last_active_at: Optional[datetime] = None
    status: str = "正常"  # 活跃 | 正常 | 需关注 | 未开始
    due_count: int = 0
    queued_count: int = 0
    mastered_count: int = 0
    weak_chapters: List[ReviewWeakChapter] = Field(default_factory=list)


class StudentNudgeRequest(BaseModel):
    message: Optional[str] = Field(None, max_length=500)


class StudentActionResponse(BaseModel):
    ok: bool = True
    detail: str = "ok"


class ClassCourseCoverage(BaseModel):
    course_id: UUID
    title: str
    status: str
    chapter_count: int = 0
    exercise_count: int = 0


class ClassChapterWeakFocus(BaseModel):
    """章节内具体薄弱知识点 / 高频错题焦点。"""

    label: str
    wrong_count: int = 0
    attempt_count: int = 0
    error_rate: float = 0.0
    sample_stem: str = ""


class ClassChapterInsight(BaseModel):
    """班级在某一课程章节上的作答强弱（基于正确/错误次数）。"""

    course_id: UUID
    course_title: str
    chapter_id: UUID
    chapter_title: str
    order_index: int = 0
    attempts: int = 0
    correct_count: int = 0
    wrong_count: int = 0
    accuracy_rate: float = 0.0
    error_rate: float = 0.0
    students_attempted: int = 0
    open_review_count: int = 0
    due_count: int = 0
    strength_level: str = "暂无数据"  # 优势 | 一般 | 薄弱 | 暂无数据
    insight: str = ""
    key_points: List[str] = Field(default_factory=list)
    weak_focuses: List[ClassChapterWeakFocus] = Field(default_factory=list)


class ClassChapterStudentRow(BaseModel):
    """某一章节下单个学生的练习与待复习情况。"""

    user_id: UUID
    nickname: str
    exercise_count: int = 0
    correct_count: int = 0
    wrong_count: int = 0
    accuracy_rate: float = 0.0
    due_count: int = 0
    queued_count: int = 0
    mastered_count: int = 0
    last_active_at: Optional[datetime] = None
    status: str = "未开始"


class ClassChapterStudentsResponse(BaseModel):
    class_name: str
    chapter_id: UUID
    chapter_title: str
    course_id: UUID
    course_title: str
    strength_level: str = "暂无数据"
    accuracy_rate: float = 0.0
    error_rate: float = 0.0
    attempts: int = 0
    correct_count: int = 0
    wrong_count: int = 0
    students_attempted: int = 0
    due_count: int = 0
    open_review_count: int = 0
    chapter_exercise_total: int = 0
    weak_focuses: List[ClassChapterWeakFocus] = Field(default_factory=list)
    students: List[ClassChapterStudentRow] = Field(default_factory=list)


class ClassInsightsResponse(BaseModel):
    class_name: str
    student_count: int = 0
    active_7d: int = 0
    inactive_students: int = 0
    at_risk_students: int = 0
    attempts_7d: int = 0
    avg_accuracy: float = 0.0
    avg_study_minutes: int = 0
    courses: List[ClassCourseCoverage] = Field(default_factory=list)
    students: List[ClassStudentRow] = Field(default_factory=list)
    daily_activity: List[dict] = Field(default_factory=list)
    review: ClassReviewSummary = Field(default_factory=ClassReviewSummary)
    chapter_insights: List[ClassChapterInsight] = Field(default_factory=list)


class TeacherClassListResponse(BaseModel):
    classes: List[TeacherClassOption] = Field(default_factory=list)


TeacherOverviewResponse.model_rebuild()

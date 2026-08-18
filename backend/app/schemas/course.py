from datetime import datetime
from typing import Any, Dict, List, Optional
from uuid import UUID

from pydantic import BaseModel, Field


class CourseExerciseResponse(BaseModel):
    id: UUID
    item_type: str
    stem: str
    options: Optional[List[Dict[str, Any]]] = None
    answer_key: Optional[Any] = None
    rubric: Optional[Any] = None
    hints: Optional[List[str]] = None
    explanation: Optional[str] = None
    difficulty: int
    order_index: int

    class Config:
        from_attributes = True


class CourseChapterSummary(BaseModel):
    id: UUID
    code: str
    title: str
    summary: Optional[str] = None
    learning_objectives: List[str] = Field(default_factory=list)
    key_points: List[str] = Field(default_factory=list)
    estimated_minutes: int
    order_index: int
    exercise_count: int = 0

    class Config:
        from_attributes = True


class CourseChapterDetail(CourseChapterSummary):
    content: Optional[str] = None
    activities: List[str] = Field(default_factory=list)
    exercises: List[CourseExerciseResponse] = Field(default_factory=list)
    content_origin: Optional[Dict[str, Any]] = None


class CourseSummaryResponse(BaseModel):
    id: UUID
    title: str
    description: Optional[str] = None
    status: str
    class_scope: List[str] = Field(default_factory=list)
    template_version: str
    downloadable: bool
    knowledge_graph_status: str
    classroom_status: str = "none"
    classroom_done: int = 0
    classroom_total: int = 0
    classroom_failed: int = 0
    classroom_pending: int = 0
    classroom_generating: int = 0
    classroom_error_hint: Optional[str] = None
    owner_user_id: UUID
    source_file_name: Optional[str] = None
    source_mime_type: Optional[str] = None
    has_textbook: bool = False
    chapter_count: int = 0
    exercise_count: int = 0
    can_manage: bool = False
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None
    published_at: Optional[datetime] = None

    class Config:
        from_attributes = True


class CourseDetailResponse(CourseSummaryResponse):
    ai_layout: Optional[Dict[str, Any]] = None
    source_outline: Optional[Dict[str, Any]] = None
    chapters: List[CourseChapterSummary] = Field(default_factory=list)


class CourseKnowledgeGraphNode(BaseModel):
    id: str
    kind: str
    title: str
    chapter_id: Optional[str] = None
    chapter_code: Optional[str] = None
    order_index: int = 0
    summary: str = ""
    study_suggestion: str = ""
    textbook_excerpt: str = ""
    key_points: List[str] = Field(default_factory=list)
    grounded_on_textbook: bool = False
    generation_source: Optional[str] = None


class CourseKnowledgeGraphEdge(BaseModel):
    id: str
    source: str
    target: str
    relation: str = "related_to"


class CourseKnowledgeGraphResponse(BaseModel):
    course_id: UUID
    status: str
    grounded_on_textbook: bool = False
    generation_source: Optional[str] = None
    source_chars: int = 0
    generated_at: Optional[str] = None
    nodes: List[CourseKnowledgeGraphNode] = Field(default_factory=list)
    edges: List[CourseKnowledgeGraphEdge] = Field(default_factory=list)


class CourseKnowledgeGraphSaveRequest(BaseModel):
    nodes: List[CourseKnowledgeGraphNode] = Field(default_factory=list)
    edges: List[CourseKnowledgeGraphEdge] = Field(default_factory=list)


class CourseListResponse(BaseModel):
    courses: List[CourseSummaryResponse]
    total: int


class CourseUploadPolicyResponse(BaseModel):
    allowed_extensions: List[str]
    max_file_bytes: int
    max_batch_bytes: int
    max_files: int
    supports_folder_upload: bool = True


class CourseImportFileResponse(BaseModel):
    name: str
    size: int
    relative_path: str
    status: str = "queued"
    error: Optional[str] = None


class CourseImportTaskResponse(BaseModel):
    task_id: str
    status: str
    progress: int
    message: str
    stage: str = "queued"
    classroom_done: int = 0
    classroom_total: int = 0
    classroom_failed: int = 0
    logs: List[str] = Field(default_factory=list)
    course_id: Optional[UUID] = None
    error: Optional[str] = None
    files: List[CourseImportFileResponse] = Field(default_factory=list)
    created_at: datetime
    updated_at: datetime


class CourseRewriteTaskResponse(BaseModel):
    task_id: str
    course_id: UUID
    course_title: str = ""
    status: str
    progress: int
    message: str
    logs: List[str] = Field(default_factory=list)
    current_chapter: Optional[str] = None
    completed_chapters: int = 0
    total_chapters: int = 0
    error: Optional[str] = None
    created_at: datetime
    updated_at: datetime


class CourseCreateRequest(BaseModel):
    title: str = Field(..., min_length=2, max_length=255)
    description: Optional[str] = None
    outline_text: str = Field(..., min_length=2)
    class_scope: List[str] = Field(default_factory=list)
    status: str = "draft"


class CourseAttemptSubmitRequest(BaseModel):
    response: str = Field(default="", max_length=8000)
    is_correct: Optional[bool] = None
    attachment_urls: List[str] = Field(default_factory=list)
    ocr_text: str = Field(default="", max_length=8000)


class CourseAttemptResponse(BaseModel):
    id: UUID
    exercise_id: UUID
    chapter_id: UUID
    response: Optional[str] = None
    is_correct: Optional[bool] = None
    score: Optional[int] = None
    attachment_urls: Optional[List[str]] = None
    feedback: Optional[str] = None
    grading_method: Optional[str] = None
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True


class CourseChapterAttemptsResponse(BaseModel):
    attempts: List[CourseAttemptResponse] = Field(default_factory=list)


class CourseRagRetrieveRequest(BaseModel):
    query: str = Field(..., min_length=1, max_length=2000)
    chapter_title: Optional[str] = None
    top_k: int = Field(default=4, ge=1, le=8)


class CourseRagSnippet(BaseModel):
    text: str
    score: float
    chunk_index: int
    source_file: Optional[str] = None
    chapter_title: Optional[str] = None


class CourseRagRetrieveResponse(BaseModel):
    snippets: List[CourseRagSnippet] = Field(default_factory=list)

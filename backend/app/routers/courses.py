import html
import logging
import re
import shutil
import uuid
import zipfile
import xml.etree.ElementTree as ET
import asyncio
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional

from fastapi import APIRouter, Body, Depends, File, Form, HTTPException, Query, UploadFile, status
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db, get_session
from app.dependencies.auth import get_current_user_id
from app.models.course import Course, CourseChapter, CourseExercise, CourseAttempt
from app.models.user import User
from app.schemas.course import (
    CourseChapterDetail,
    CourseChapterSummary,
    CourseCreateRequest,
    CourseDetailResponse,
    CourseExerciseResponse,
    CourseImportFileResponse,
    CourseImportTaskResponse,
    CourseKnowledgeGraphResponse,
    CourseKnowledgeGraphSaveRequest,
    CourseRewriteTaskResponse,
    CourseListResponse,
    CourseSummaryResponse,
    CourseUploadPolicyResponse,
    CourseAttemptSubmitRequest,
    CourseAttemptResponse,
    CourseChapterAttemptsResponse,
    CourseRagRetrieveRequest,
    CourseRagRetrieveResponse,
)
from app.services.course_generation_service import (
    EXERCISE_QUOTA_FAIL_MESSAGE,
    EXERCISE_TYPE_ORDER,
    ExerciseQuotaInsufficientError,
    build_source_outline,
    decode_course_bytes,
    excerpt_for_chapter,
    filter_valid_exercises_for_accept,
    generate_chapter_bundle,
    generate_chapter_exercises,
    generate_course_layout,
    is_thin_or_seed_source,
)
from app.services.course_rag_service import index_course_source_text, retrieve_textbook_snippets
from app.services.course_knowledge_graph_service import (
    ensure_course_knowledge_graph,
    get_stored_course_knowledge_graph,
    normalize_manual_knowledge_graph,
    persist_course_knowledge_graph,
    refresh_concept_cards_if_needed,
    sanitize_course_knowledge_graph,
)
from app.services.course_review_service import (
    apply_attempt_to_review,
    invalidate_chapter_reviews_for_rewrite,
)
from app.services import interactive_classroom_service as classroom_svc
from app.services.math_answer import math_answer_matches
from app.services.pdf_extract_service import (
    extract_pdf_text as extract_pdf_text_rich,
    is_usable_textbook_text,
    textbook_text_quality,
)
from app.models.base import utcnow_naive

# 任务日志展示用北京时间（容器内系统时区多为 UTC）
_CN_TZ = timezone(timedelta(hours=8))


def _log_stamp_cn(moment: Optional[datetime] = None) -> str:
    value = moment or datetime.now(timezone.utc)
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.astimezone(_CN_TZ).strftime("%H:%M:%S")


router = APIRouter()
logger = logging.getLogger(__name__)

MAX_IMPORT_FILE_BYTES = 100 * 1024 * 1024
MAX_IMPORT_BATCH_BYTES = 200 * 1024 * 1024
MAX_UPLOAD_BYTES = MAX_IMPORT_FILE_BYTES
MAX_IMPORT_FILES = 30
# Persist under uploads volume so textbook files survive container restarts.
PROTECTED_COURSE_DIR = Path("uploads") / "protected" / "courses"
SOURCE_TEXT_STORE_CHARS = 180_000
SUPPORTED_COURSE_EXTENSIONS = {
    ".txt",
    ".md",
    ".markdown",
    ".csv",
    ".json",
    ".html",
    ".htm",
    ".xml",
    ".pdf",
    ".docx",
    ".pptx",
    ".xlsx",
}
TEXT_COURSE_EXTENSIONS = {
    ".txt",
    ".md",
    ".markdown",
    ".csv",
    ".json",
    ".html",
    ".htm",
    ".xml",
}


@dataclass
class CourseImportFileState:
    name: str
    size: int
    relative_path: str
    stored_path: str
    status: str = "queued"
    error: Optional[str] = None


@dataclass
class CourseImportTaskState:
    task_id: str
    owner_user_id: str
    title: str
    description: Optional[str]
    class_scope: List[str]
    status_value: str
    files: List[CourseImportFileState]
    status: str = "queued"
    progress: int = 0
    message: str = "等待处理"
    stage: str = "queued"
    classroom_done: int = 0
    classroom_total: int = 0
    classroom_failed: int = 0
    logs: List[str] = field(default_factory=list)
    course_id: Optional[str] = None
    error: Optional[str] = None
    created_at: Any = field(default_factory=utcnow_naive)
    updated_at: Any = field(default_factory=utcnow_naive)

    def log(self, message: str) -> None:
        self.updated_at = utcnow_naive()
        stamp = _log_stamp_cn()
        self.logs.append(f"{stamp} {message}")
        self.logs = self.logs[-80:]
        self.message = message

    def set_progress(
        self,
        progress: int,
        message: Optional[str] = None,
        *,
        stage: Optional[str] = None,
        classroom_done: Optional[int] = None,
        classroom_total: Optional[int] = None,
        classroom_failed: Optional[int] = None,
    ) -> None:
        self.progress = max(0, min(100, progress))
        self.updated_at = utcnow_naive()
        if stage:
            self.stage = stage
        if classroom_done is not None:
            self.classroom_done = max(0, classroom_done)
        if classroom_total is not None:
            self.classroom_total = max(0, classroom_total)
        if classroom_failed is not None:
            self.classroom_failed = max(0, classroom_failed)
        if message:
            self.log(message)


COURSE_IMPORT_TASKS: Dict[str, CourseImportTaskState] = {}
# 课程互动课堂续补：同一门课同时只跑一个后台任务
COURSE_CLASSROOM_BACKFILL_RUNNING: set[str] = set()
COURSE_CLASSROOM_BACKFILL_CANCEL: set[str] = set()


@dataclass
class CourseRewriteTaskState:
    task_id: str
    owner_user_id: str
    course_id: str
    course_title: str
    status: str = "queued"
    progress: int = 0
    message: str = "等待重写"
    logs: List[str] = field(default_factory=list)
    current_chapter: Optional[str] = None
    completed_chapters: int = 0
    total_chapters: int = 0
    error: Optional[str] = None
    cancel_requested: bool = False
    created_at: Any = field(default_factory=utcnow_naive)
    updated_at: Any = field(default_factory=utcnow_naive)

    def log(self, message: str) -> None:
        self.updated_at = utcnow_naive()
        stamp = _log_stamp_cn()
        self.logs.append(f"{stamp} {message}")
        self.logs = self.logs[-80:]
        self.message = message

    def set_progress(self, progress: int, message: Optional[str] = None) -> None:
        self.progress = max(0, min(100, progress))
        self.updated_at = utcnow_naive()
        if message:
            self.log(message)

    def raise_if_cancelled(self) -> None:
        if self.cancel_requested:
            raise RewriteCancelled("教师已中断 AI 重写")


class RewriteCancelled(Exception):
    """教师主动中断重写任务。"""


COURSE_REWRITE_TASKS: Dict[str, CourseRewriteTaskState] = {}


async def _get_current_user(
    current_user_id=Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
) -> User:
    user = await db.get(User, current_user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="用户不存在")
    return user


def _is_teacher(user: User) -> bool:
    return (user.role or "student") in {"teacher", "admin"}


def _require_teacher(user: User) -> None:
    if not _is_teacher(user):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="只有教师端可以上传和管理课程")


def _parse_class_scope(raw: Optional[str]) -> List[str]:
    if not raw:
        return []
    value = raw.strip()
    if not value:
        return []
    parts = re.split(r"[,，\n;；]+", value)
    cleaned = []
    for part in parts:
        item = part.strip()
        if item and item not in cleaned:
            cleaned.append(item[:32])
    return cleaned[:10]


def _teacher_managed_classes(user: User) -> List[str]:
    from app.schemas.class_join import CLASS_OPTIONS

    raw = user.managed_classes if isinstance(user.managed_classes, list) else []
    cleaned: List[str] = []
    for item in raw:
        name = str(item).strip()
        if name in CLASS_OPTIONS and name not in cleaned:
            cleaned.append(name)
    return cleaned


def _require_class_scope_allowed(user: User, class_scope: List[str]) -> List[str]:
    managed = _teacher_managed_classes(user)
    if not managed:
        raise HTTPException(
            status_code=400,
            detail="请先在个人中心设置管辖班级，再上传课程",
        )
    if not class_scope:
        raise HTTPException(status_code=400, detail="请至少选择一个开放班级")
    invalid = [c for c in class_scope if c not in managed]
    if invalid:
        raise HTTPException(
            status_code=400,
            detail="只能开放自己管辖的班级：" + "、".join(managed),
        )
    return class_scope


def _safe_filename(filename: str) -> str:
    stem = Path(filename or "course.txt").name
    return re.sub(r"[^A-Za-z0-9._\-\u4e00-\u9fff]+", "_", stem)[:120] or "course.txt"


def _sanitize_rel_path(raw_path: Optional[str], fallback_name: str) -> str:
    value = (raw_path or fallback_name or "course.txt").replace("\\", "/")
    parts: List[str] = []
    for raw_part in value.split("/"):
        part = raw_part.strip()
        if not part or part in {".", ".."}:
            continue
        parts.append(_safe_filename(part))
    if not parts:
        parts = [_safe_filename(fallback_name)]
    return "/".join(parts)[:360]


def _safe_join(base_dir: Path, rel_path: str) -> Path:
    base = base_dir.resolve()
    candidate = (base / Path(*rel_path.split("/"))).resolve()
    try:
        candidate.relative_to(base)
    except ValueError:
        raise HTTPException(status_code=400, detail="文件路径不安全")
    return candidate


def _dedupe_rel_path(rel_path: str, used: set[str]) -> str:
    if rel_path not in used:
        used.add(rel_path)
        return rel_path

    path = Path(rel_path)
    parent = "" if str(path.parent) == "." else str(path.parent).replace("\\", "/")
    stem = path.stem or "course"
    suffix = path.suffix
    index = 2
    while True:
        filename = f"{stem}_{index}{suffix}"
        candidate = f"{parent}/{filename}" if parent else filename
        if candidate not in used:
            used.add(candidate)
            return candidate
        index += 1


def _extension_for(filename: str) -> str:
    return Path(filename or "").suffix.lower()


def _validate_course_extension(filename: str) -> None:
    ext = _extension_for(filename)
    if ext not in SUPPORTED_COURSE_EXTENSIONS:
        allowed = "、".join(sorted(SUPPORTED_COURSE_EXTENSIONS))
        raise HTTPException(status_code=400, detail=f"暂不支持 {ext or '无扩展名'} 文件，支持格式：{allowed}")


def _class_scope(course: Course) -> List[str]:
    value = course.class_scope
    if isinstance(value, list):
        return [str(item) for item in value if str(item).strip()]
    return []


def _can_view_course(course: Course, user: User) -> bool:
    if _is_teacher(user) and str(course.owner_user_id) == str(user.id):
        return True
    if course.status != "published":
        return False
    scope = _class_scope(course)
    if not scope:
        return True
    if _is_teacher(user):
        return True
    return bool(user.class_name and user.class_name in scope)


def _can_manage_course(course: Course, user: User) -> bool:
    return _is_teacher(user) and str(course.owner_user_id) == str(user.id)


_PREVIEW_MIME_BY_EXT = {
    ".pdf": "application/pdf",
    ".txt": "text/plain; charset=utf-8",
    ".md": "text/markdown; charset=utf-8",
    ".markdown": "text/markdown; charset=utf-8",
    ".csv": "text/csv; charset=utf-8",
    ".json": "application/json",
    ".html": "text/html; charset=utf-8",
    ".htm": "text/html; charset=utf-8",
    ".xml": "application/xml",
    ".docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    ".pptx": "application/vnd.openxmlformats-officedocument.presentationml.presentation",
    ".xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
}
_PREVIEW_EXT_PRIORITY = (
    ".pdf",
    ".docx",
    ".pptx",
    ".xlsx",
    ".html",
    ".htm",
    ".md",
    ".markdown",
    ".txt",
    ".csv",
    ".json",
    ".xml",
)


def _resolve_protected_root(course: Course) -> Optional[Path]:
    raw = (course.protected_file_path or "").strip()
    if not raw:
        return None
    try:
        root = PROTECTED_COURSE_DIR.resolve()
        candidate = Path(raw).resolve()
        candidate.relative_to(root)
    except (OSError, ValueError):
        return None
    if not candidate.exists():
        return None
    return candidate


def _iter_course_source_files(root: Path) -> List[Path]:
    if root.is_file():
        return [root] if _extension_for(root.name) in SUPPORTED_COURSE_EXTENSIONS else []
    files: List[Path] = []
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        if _extension_for(path.name) not in SUPPORTED_COURSE_EXTENSIONS:
            continue
        files.append(path)
    return files


def _pick_textbook_file(course: Course) -> Optional[Path]:
    root = _resolve_protected_root(course)
    if not root:
        return None
    files = _iter_course_source_files(root)
    if not files:
        return None
    preferred = (course.source_file_name or "").strip().lower()
    if preferred:
        for path in files:
            if path.name.lower() == preferred or preferred in path.as_posix().lower():
                return path
    for ext in _PREVIEW_EXT_PRIORITY:
        for path in files:
            if _extension_for(path.name) == ext:
                return path
    return files[0]


def _textbook_mime_type(course: Course, path: Path) -> str:
    ext = _extension_for(path.name)
    stored = str(course.source_mime_type or "").strip()
    if stored and "/" in stored and not stored.startswith("mixed/"):
        source_name = (course.source_file_name or "").strip()
        if not source_name or _extension_for(source_name) == ext or source_name.lower() == path.name.lower():
            return stored
    return _PREVIEW_MIME_BY_EXT.get(ext, "application/octet-stream")


def _textbook_file_response(course: Course, *, inline: bool) -> FileResponse:
    path = _pick_textbook_file(course)
    if not path or not path.is_file():
        raise HTTPException(status_code=404, detail="教材原文不存在")
    media_type = _textbook_mime_type(course, path)
    return FileResponse(
        path=path,
        media_type=media_type,
        filename=path.name,
        content_disposition_type="inline" if inline else "attachment",
        headers={
            "Cache-Control": "private, no-store",
            "X-Content-Type-Options": "nosniff",
        },
    )


def _remove_private_course_file(file_path: Optional[str]) -> None:
    if not file_path:
        return

    try:
        root = PROTECTED_COURSE_DIR.resolve()
        candidate = Path(file_path).resolve()
        candidate.relative_to(root)
    except (OSError, ValueError):
        return

    try:
        if candidate.is_file():
            candidate.unlink()
        elif candidate.is_dir():
            shutil.rmtree(candidate)
    except OSError:
        return


def _task_to_response(task: CourseImportTaskState) -> CourseImportTaskResponse:
    return CourseImportTaskResponse(
        task_id=task.task_id,
        status=task.status,
        progress=task.progress,
        message=task.message,
        stage=task.stage,
        classroom_done=task.classroom_done,
        classroom_total=task.classroom_total,
        classroom_failed=task.classroom_failed,
        logs=task.logs,
        course_id=task.course_id,
        error=task.error,
        files=[
            CourseImportFileResponse(
                name=file.name,
                size=file.size,
                relative_path=file.relative_path,
                status=file.status,
                error=file.error,
            )
            for file in task.files
        ],
        created_at=task.created_at,
        updated_at=task.updated_at,
    )


def _rewrite_task_to_response(task: CourseRewriteTaskState) -> CourseRewriteTaskResponse:
    return CourseRewriteTaskResponse(
        task_id=task.task_id,
        course_id=uuid.UUID(task.course_id),
        course_title=task.course_title,
        status=task.status,
        progress=task.progress,
        message=task.message,
        logs=task.logs,
        current_chapter=task.current_chapter,
        completed_chapters=task.completed_chapters,
        total_chapters=task.total_chapters,
        error=task.error,
        created_at=task.created_at,
        updated_at=task.updated_at,
    )


def _find_active_rewrite_task(course_id: str, owner_user_id: str) -> Optional[CourseRewriteTaskState]:
    for task in COURSE_REWRITE_TASKS.values():
        if (
            task.course_id == course_id
            and task.owner_user_id == owner_user_id
            and task.status in {"queued", "processing"}
        ):
            return task
    return None


def _xml_to_text(data: bytes) -> str:
    try:
        root = ET.fromstring(data)
        return " ".join(text.strip() for text in root.itertext() if text and text.strip())
    except ET.ParseError:
        decoded = decode_course_bytes(data)
        stripped = re.sub(r"<[^>]+>", " ", decoded)
        return html.unescape(re.sub(r"\s+", " ", stripped)).strip()


def _extract_zip_xml_text(path: Path, prefixes: List[str]) -> str:
    chunks: List[str] = []
    try:
        with zipfile.ZipFile(path) as archive:
            for name in sorted(archive.namelist()):
                normalized = name.replace("\\", "/")
                if not normalized.endswith(".xml"):
                    continue
                if not any(normalized.startswith(prefix) for prefix in prefixes):
                    continue
                chunks.append(_xml_to_text(archive.read(name)))
    except (OSError, zipfile.BadZipFile):
        return ""
    return "\n".join(chunk for chunk in chunks if chunk.strip())


def _extract_course_text_from_file(path: Path) -> tuple[str, Dict[str, Any]]:
    """Return (text, extraction_meta)."""
    ext = _extension_for(path.name)
    if ext in TEXT_COURSE_EXTENSIONS:
        text = decode_course_bytes(path.read_bytes())
        if ext in {".html", ".htm", ".xml"}:
            text = html.unescape(re.sub(r"<[^>]+>", " ", text))
        cleaned = re.sub(r"\s+\n", "\n", text).strip()
        return cleaned, {"engine": "text", "char_count": len(cleaned), "used_ocr": False}
    if ext == ".docx":
        cleaned = _extract_zip_xml_text(path, ["word/document.xml"])
        return cleaned, {"engine": "docx", "char_count": len(cleaned), "used_ocr": False}
    if ext == ".pptx":
        cleaned = _extract_zip_xml_text(path, ["ppt/slides/"])
        return cleaned, {"engine": "pptx", "char_count": len(cleaned), "used_ocr": False}
    if ext == ".xlsx":
        cleaned = _extract_zip_xml_text(path, ["xl/sharedStrings.xml", "xl/worksheets/"])
        return cleaned, {"engine": "xlsx", "char_count": len(cleaned), "used_ocr": False}
    if ext == ".pdf":
        return extract_pdf_text_rich(path)
    return "", {"engine": "unsupported", "char_count": 0, "used_ocr": False}


def _course_source_text(course: Course) -> str:
    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    stored = str(layout.get("source_text") or "").strip()
    if stored:
        return stored
    protected = Path(course.protected_file_path or "")
    if not protected.exists():
        return ""
    chunks: List[str] = []
    for path in sorted(protected.rglob("*")):
        if not path.is_file():
            continue
        if _extension_for(path.name) not in SUPPORTED_COURSE_EXTENSIONS:
            continue
        text, _meta = _extract_course_text_from_file(path)
        if len(text.strip()) >= 20:
            chunks.append(text.strip())
        if sum(len(c) for c in chunks) >= SOURCE_TEXT_STORE_CHARS:
            break
    return "\n\n---\n\n".join(chunks)[:SOURCE_TEXT_STORE_CHARS]


def _to_exercise_response(item: CourseExercise) -> CourseExerciseResponse:
    meta = item.llm_generation_meta if isinstance(item.llm_generation_meta, dict) else {}
    explanation = meta.get("explanation")
    if not explanation and isinstance(item.rubric, dict):
        explanation = item.rubric.get("explanation")
    return CourseExerciseResponse(
        id=item.id,
        item_type=item.item_type,
        stem=item.stem,
        options=item.options,
        answer_key=item.answer_key,
        rubric=item.rubric,
        hints=item.hints,
        explanation=str(explanation).strip() if explanation else None,
        difficulty=item.difficulty,
        order_index=item.order_index,
    )


def _sort_exercise_models(items: List[CourseExercise]) -> List[CourseExercise]:
    """展示/返回时按题型固定顺序；同题型内难度 基础→进阶→挑战。"""

    def _rank(item: CourseExercise) -> tuple:
        item_type = str(item.item_type or "").strip().lower()
        try:
            type_rank = EXERCISE_TYPE_ORDER.index(item_type)
        except ValueError:
            type_rank = len(EXERCISE_TYPE_ORDER)
        try:
            difficulty = int(item.difficulty or 1)
        except (TypeError, ValueError):
            difficulty = 1
        if difficulty <= 1:
            difficulty = 1
        elif difficulty == 2:
            difficulty = 2
        else:
            difficulty = 3
        return (type_rank, difficulty, item_type, int(item.order_index or 0))

    return sorted(items, key=_rank)


def _exercise_meta(exercise_data: Dict[str, Any], *, source: str) -> Dict[str, Any]:
    explanation = exercise_data.get("explanation")
    meta: Dict[str, Any] = {"source": source, "version": "practice-v4-grounded"}
    if explanation:
        meta["explanation"] = str(explanation).strip()
    return meta


async def _chapter_textbook_snippets(
    db: AsyncSession,
    course: Course,
    chapter: CourseChapter,
    *,
    top_k: int = 6,
) -> List[str]:
    """重生成时用 RAG 取本章教材片段，喂给出题 prompt。"""
    points = chapter.key_points if isinstance(chapter.key_points, list) else []
    query = " ".join([chapter.title or "", *[str(p) for p in points[:5]]]).strip() or (course.title or "")
    try:
        snippets = await retrieve_textbook_snippets(
            db,
            course.id,
            query,
            chapter_title=chapter.title,
            top_k=top_k,
        )
    except Exception:
        return []
    return [item.text for item in snippets if getattr(item, "text", None)]


def _content_origin_payload(course: Course) -> Dict[str, Any]:
    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    extraction = layout.get("source_extraction") if isinstance(layout.get("source_extraction"), dict) else {}
    source_text = str(layout.get("source_text") or "")
    mode = str(extraction.get("mode") or ("seed_template" if is_thin_or_seed_source(source_text) else "unknown"))
    is_thin = bool(extraction.get("is_thin")) if "is_thin" in extraction else is_thin_or_seed_source(source_text)
    grounded = mode in {"textbook_extract", "ocr"} and not is_thin and len(source_text.strip()) >= 280
    if grounded:
        label = "本章精讲与习题基于你上传教材的提取原文生成（AI 整理，非逐字照搬）。"
    elif mode == "seed_template" or is_thin:
        label = (
            "当前未能从上传 PDF 提取到足够正文（常见于扫描版）。"
            "章节内容按教材目录知识体系由 AI 编写；请重新上传可复制文本版教材以贴近原书。"
        )
    else:
        label = "章节内容由 AI 根据课程材料生成。"
    return {
        "mode": mode,
        "is_thin": is_thin,
        "grounded_on_textbook": grounded,
        "source_file_name": course.source_file_name,
        "char_count": int(extraction.get("char_count") or len(source_text)),
        "label": label,
    }


def _source_file_label(files: List[CourseImportFileState]) -> Optional[str]:
    if not files:
        return None
    if len(files) == 1:
        return files[0].name
    return f"{files[0].name} 等 {len(files)} 个文件"


def _build_textless_course_seed(
    *,
    title: str,
    description: Optional[str],
    files: List[CourseImportFileState],
) -> str:
    file_label = "、".join(file.relative_path for file in files[:8])
    combined = f"{title}\n{description or ''}\n{file_label}"
    is_probability_course = any(
        keyword in combined
        for keyword in ("概率", "统计", "随机", "分布", "参数估计", "假设检验")
    )

    if is_probability_course:
        chapters = [
            ("第一章 随机事件与概率", "事件关系、概率公理、条件概率、全概率公式和贝叶斯公式"),
            ("第二章 随机变量及其分布", "离散型与连续型随机变量、分布函数、常见分布"),
            ("第三章 多维随机变量及其分布", "联合分布、边缘分布、条件分布和独立性"),
            ("第四章 随机变量的数字特征", "数学期望、方差、协方差、相关系数和矩"),
            ("第五章 大数定律与中心极限定理", "依概率收敛、大数定律、中心极限定理及近似计算"),
            ("第六章 样本与抽样分布", "总体、样本、统计量、抽样分布和常用分布"),
            ("第七章 参数估计", "点估计、矩估计、最大似然估计和区间估计"),
            ("第八章 假设检验", "检验思想、显著性水平、常见参数检验和结论表达"),
        ]
    else:
        chapters = [
            ("第一章 课程导论", "课程目标、学习路径和基础概念"),
            ("第二章 核心概念", "关键术语、知识结构和概念关系"),
            ("第三章 方法与步骤", "典型方法、操作流程和注意事项"),
            ("第四章 例题解析", "代表性问题、解题思路和常见误区"),
            ("第五章 综合应用", "知识迁移、综合练习和学习复盘"),
        ]

    outline = "\n\n".join(
        f"{chapter_title}\n学习重点：{focus}\n练习方向：围绕本章核心概念生成选择题和简答题。"
        for chapter_title, focus in chapters
    )
    return (
        f"{outline}\n\n"
        f"课程名称：{title}\n"
        f"课程说明：{description or '请教师补充课程面向对象、重点和学习要求。'}\n"
        f"来源文件：{file_label or '未记录文件名'}\n"
        "资料状态：上传资料为图片型或暂时无法提取可复制文本的文件。"
        "系统已尝试文本层提取与 OCR；若仍失败，本草稿先依据课程名称和文件名生成基础课程排版。"
        "教师可重新上传可复制文本版 PDF/Word，以获得更贴近教材原文的章节内容。\n"
        "每章包含学习导入、学习目标、核心讲解、重点总结和配套练习题。"
    )


async def _save_import_uploads(
    *,
    task_id: str,
    user: User,
    files: List[UploadFile],
    rel_paths: Optional[List[str]],
) -> List[CourseImportFileState]:
    if not files:
        raise HTTPException(status_code=400, detail="请至少选择一个课程文件")
    if len(files) > MAX_IMPORT_FILES:
        raise HTTPException(status_code=400, detail=f"一次最多上传 {MAX_IMPORT_FILES} 个文件")

    base_dir = PROTECTED_COURSE_DIR / str(user.id) / "imports" / task_id / "raw"
    base_dir.mkdir(parents=True, exist_ok=True)
    used_paths: set[str] = set()
    saved_files: List[CourseImportFileState] = []
    total_bytes = 0

    try:
        for index, upload in enumerate(files):
            original_name = upload.filename or f"course-{index + 1}.txt"
            rel_hint = rel_paths[index] if rel_paths and index < len(rel_paths) else original_name
            rel_path = _dedupe_rel_path(_sanitize_rel_path(rel_hint, original_name), used_paths)
            _validate_course_extension(rel_path)

            target_path = _safe_join(base_dir, rel_path)
            target_path.parent.mkdir(parents=True, exist_ok=True)

            file_size = 0
            with target_path.open("wb") as target:
                while True:
                    chunk = await upload.read(1024 * 1024)
                    if not chunk:
                        break
                    file_size += len(chunk)
                    total_bytes += len(chunk)
                    if file_size > MAX_IMPORT_FILE_BYTES:
                        raise HTTPException(status_code=413, detail=f"{original_name} 超过单文件大小限制")
                    if total_bytes > MAX_IMPORT_BATCH_BYTES:
                        raise HTTPException(status_code=413, detail="本次上传总大小超过限制")
                    target.write(chunk)

            if file_size == 0:
                raise HTTPException(status_code=400, detail=f"{original_name} 是空文件")

            saved_files.append(
                CourseImportFileState(
                    name=original_name,
                    size=file_size,
                    relative_path=rel_path,
                    stored_path=str(target_path),
                )
            )
    except Exception:
        _remove_private_course_file(str(base_dir.parent))
        raise

    return saved_files


async def _process_import_task(task_id: str) -> None:
    task = COURSE_IMPORT_TASKS.get(task_id)
    if not task:
        return

    import_dir = PROTECTED_COURSE_DIR / task.owner_user_id / "imports" / task_id

    def _on_save_progress(
        progress: int,
        message: str,
        *,
        stage: str,
        classroom_done: Optional[int] = None,
        classroom_total: Optional[int] = None,
        classroom_failed: Optional[int] = None,
    ) -> None:
        task.set_progress(
            progress,
            message,
            stage=stage,
            classroom_done=classroom_done,
            classroom_total=classroom_total,
            classroom_failed=classroom_failed,
        )

    try:
        task.status = "processing"
        task.set_progress(8, "课程文件已保存，开始解析文本", stage="parse")

        extracted_chunks: List[str] = []
        extraction_metas: List[Dict[str, Any]] = []
        total_files = max(1, len(task.files))
        for index, file_state in enumerate(task.files, start=1):
            file_state.status = "processing"
            path = Path(file_state.stored_path)
            text, meta = await asyncio.to_thread(_extract_course_text_from_file, path)
            extraction_metas.append({"file": file_state.relative_path, **meta})
            usable = is_usable_textbook_text(text) or (
                len(text.strip()) >= 200 and textbook_text_quality(text) >= 0.28
            )
            if not usable:
                file_state.status = "failed"
                quality = round(textbook_text_quality(text), 3) if text.strip() else 0.0
                file_state.error = f"未能提取到可用教材文本（chars={len(text.strip())}, quality={quality}）"
                task.log(f"{file_state.relative_path} 文本不可用，已跳过 · {file_state.error}")
            else:
                file_state.status = "processed"
                extracted_chunks.append(f"# 文件：{file_state.relative_path}\n\n{text.strip()}")
                engine = meta.get("engine") or "unknown"
                ocr_note = "（OCR）" if meta.get("used_ocr") else ""
                pages_note = ""
                if meta.get("pages_ocr") or meta.get("pages_text"):
                    pages_note = f" · text页{meta.get('pages_text', 0)}/ocr页{meta.get('pages_ocr', 0)}"
                task.log(
                    f"{file_state.relative_path} 解析完成 · {engine}{ocr_note}{pages_note} · {meta.get('char_count', 0)} 字"
                )
            task.progress = 8 + int(index / total_files * 42)
            task.stage = "parse"
            task.updated_at = utcnow_naive()

        if extracted_chunks:
            source_text = "\n\n---\n\n".join(extracted_chunks)
            used_ocr = any(meta.get("used_ocr") for meta in extraction_metas)
            extraction_mode = "ocr" if used_ocr else "textbook_extract"
        else:
            for file_state in task.files:
                file_state.status = "text_unavailable"
                file_state.error = "未提取到可复制文本，已使用课程名生成基础模板"
            source_text = _build_textless_course_seed(
                title=task.title,
                description=task.description,
                files=task.files,
            )
            extraction_mode = "seed_template"
            task.log("未能从文件提取可复制文本，已按课程名称生成基础课程模板；建议重新上传可复制文本版或等待 OCR 完成")

        task.set_progress(58, "开始根据教材原文生成课程精讲和练习题", stage="layout")

        async with get_session() as db:
            user = await db.get(User, uuid.UUID(task.owner_user_id))
            if not user:
                raise RuntimeError("教师账号不存在，无法生成课程")

            source_files = [
                {
                    "name": file.name,
                    "relative_path": file.relative_path,
                    "size": file.size,
                    "status": file.status,
                    "error": file.error,
                }
                for file in task.files
            ]
            course = await _save_generated_course(
                db=db,
                user=user,
                title=task.title,
                description=task.description,
                class_scope=task.class_scope,
                status_value=task.status_value,
                source_file_name=_source_file_label(task.files),
                source_mime_type="mixed/course-import",
                protected_file_path=str(import_dir),
                source_text=source_text,
                import_task_id=task.task_id,
                source_files=source_files,
                extraction_mode=extraction_mode,
                extraction_metas=extraction_metas,
                on_progress=_on_save_progress,
            )

        task.course_id = str(course.id)
        task.status = "completed"
        layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
        gen = layout.get("classroom_generation") if isinstance(layout, dict) else None
        if isinstance(gen, dict):
            task.classroom_done = int(gen.get("done") or 0)
            task.classroom_total = int(gen.get("total") or 0)
            task.classroom_failed = int(gen.get("failed") or 0)
        done_msg = "课程草稿已生成，教师可预览后发布"
        if task.classroom_total:
            done_msg = (
                f"课程草稿已生成（互动课堂 {task.classroom_done}/{task.classroom_total}"
                + (f"，失败 {task.classroom_failed}" if task.classroom_failed else "")
                + "），教师可预览后发布"
            )
        task.set_progress(100, done_msg, stage="done")
    except Exception as exc:
        task.status = "failed"
        task.error = str(exc)
        task.set_progress(
            max(task.progress, 100 if task.progress >= 100 else task.progress),
            f"导入失败：{exc}",
            stage="failed",
        )
        if not task.course_id:
            _remove_private_course_file(str(import_dir))


async def _course_counts(db: AsyncSession, course_id) -> tuple[int, int]:
    chapter_count = await db.scalar(
        select(func.count(CourseChapter.id)).where(CourseChapter.course_id == course_id)
    )
    exercise_count = await db.scalar(
        select(func.count(CourseExercise.id)).where(CourseExercise.course_id == course_id)
    )
    return int(chapter_count or 0), int(exercise_count or 0)


async def _chapter_exercise_count(db: AsyncSession, chapter_id) -> int:
    count = await db.scalar(
        select(func.count(CourseExercise.id)).where(CourseExercise.chapter_id == chapter_id)
    )
    return int(count or 0)


async def _classroom_generation_snapshot(db: AsyncSession, course: Course) -> Dict[str, Any]:
    """汇总课程互动课堂进度（以 DB 会话为准，ai_layout 作兜底）。"""
    sessions = await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
    total = len(sessions)
    done = sum(1 for s in sessions if s.status == "ready" and s.scenes_json)
    failed = sum(1 for s in sessions if s.status == "failed")
    generating = sum(1 for s in sessions if s.status == "generating")
    pending = sum(1 for s in sessions if s.status == "pending")

    failure_samples: List[str] = []
    for s in sessions:
        if s.status != "failed":
            continue
        msg = str(s.error_message or "").strip()
        if not msg:
            continue
        title = str(s.title or "课堂").strip() or "课堂"
        # 截断过长错误，便于教师一眼看到 402/质量门
        short = msg if len(msg) <= 80 else msg[:77] + "…"
        failure_samples.append(f"「{title}」{short}")
        if len(failure_samples) >= 3:
            break

    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    stored = layout.get("classroom_generation") if isinstance(layout, dict) else None
    stored_status = ""
    if isinstance(stored, dict):
        stored_status = str(stored.get("status") or "")
        if total == 0:
            total = int(stored.get("total") or 0)
            done = int(stored.get("done") or 0)
            failed = int(stored.get("failed") or 0)

    running = str(course.id) in COURSE_CLASSROOM_BACKFILL_RUNNING
    if total <= 0:
        status = "generating" if running else (stored_status or "none")
    elif generating > 0 or stored_status == "generating" or running:
        status = "generating"
    elif pending > 0:
        status = "pending"
    elif failed > 0 and done > 0:
        status = "partial"
    elif failed > 0 and done == 0:
        status = "failed"
    elif done >= total:
        status = "ready"
    else:
        status = "pending"

    return {
        "status": status,
        "done": done,
        "total": total,
        "failed": failed,
        "pending": pending,
        "generating": generating,
        "skipped_ready": done,
        "failure_samples": failure_samples,
        "error_hint": "；".join(failure_samples) if failure_samples else None,
    }


def _classroom_publish_block_reason(snapshot: Dict[str, Any]) -> Optional[str]:
    """互动课堂未就绪不再阻断发布（教师可先发课再续补失败项）。"""
    return None


async def _to_course_summary(db: AsyncSession, course: Course, user: User) -> CourseSummaryResponse:
    chapter_count, exercise_count = await _course_counts(db, course.id)
    textbook_path = _pick_textbook_file(course)
    classroom = await _classroom_generation_snapshot(db, course)
    return CourseSummaryResponse(
        id=course.id,
        title=course.title,
        description=course.description,
        status=course.status,
        class_scope=_class_scope(course),
        template_version=course.template_version,
        downloadable=course.downloadable,
        knowledge_graph_status=course.knowledge_graph_status,
        classroom_status=str(classroom.get("status") or "none"),
        classroom_done=int(classroom.get("done") or 0),
        classroom_total=int(classroom.get("total") or 0),
        classroom_failed=int(classroom.get("failed") or 0),
        classroom_pending=int(classroom.get("pending") or 0),
        classroom_generating=int(classroom.get("generating") or 0),
        classroom_error_hint=(
            str(classroom.get("error_hint")).strip()
            if classroom.get("error_hint")
            else None
        ),
        owner_user_id=course.owner_user_id,
        source_file_name=course.source_file_name or (textbook_path.name if textbook_path else None),
        source_mime_type=_textbook_mime_type(course, textbook_path) if textbook_path else course.source_mime_type,
        has_textbook=bool(textbook_path and textbook_path.is_file()),
        chapter_count=chapter_count,
        exercise_count=exercise_count,
        can_manage=_can_manage_course(course, user),
        created_at=course.created_at,
        updated_at=course.updated_at,
        published_at=course.published_at,
    )


async def _chapter_summary(db: AsyncSession, chapter: CourseChapter) -> CourseChapterSummary:
    return CourseChapterSummary(
        id=chapter.id,
        code=chapter.code,
        title=chapter.title,
        summary=chapter.summary,
        learning_objectives=chapter.learning_objectives or [],
        key_points=chapter.key_points or [],
        estimated_minutes=chapter.estimated_minutes,
        order_index=chapter.order_index,
        exercise_count=await _chapter_exercise_count(db, chapter.id),
    )


async def _save_generated_course(
    *,
    db: AsyncSession,
    user: User,
    title: str,
    description: Optional[str],
    class_scope: List[str],
    status_value: str,
    source_file_name: Optional[str],
    source_mime_type: Optional[str],
    protected_file_path: Optional[str],
    source_text: str,
    import_task_id: Optional[str] = None,
    source_files: Optional[List[Dict[str, Any]]] = None,
    extraction_mode: str = "unknown",
    extraction_metas: Optional[List[Dict[str, Any]]] = None,
    on_progress: Optional[Callable[..., Any]] = None,
) -> Course:
    async def _emit(
        progress: int,
        message: str,
        *,
        stage: str,
        classroom_done: Optional[int] = None,
        classroom_total: Optional[int] = None,
        classroom_failed: Optional[int] = None,
    ) -> None:
        if not on_progress:
            return
        maybe = on_progress(
            progress,
            message,
            stage=stage,
            classroom_done=classroom_done,
            classroom_total=classroom_total,
            classroom_failed=classroom_failed,
        )
        if asyncio.iscoroutine(maybe):
            await maybe

    if status_value not in {"draft", "published"}:
        status_value = "draft"

    await _emit(60, "正在生成章节精讲与练习题…", stage="layout")
    layout = await generate_course_layout(title, description, source_text)
    outline = build_source_outline(source_text)
    thin = is_thin_or_seed_source(source_text)
    now = utcnow_naive()
    course = Course(
        id=uuid.uuid4(),
        owner_user_id=user.id,
        title=title.strip(),
        description=description.strip() if description else layout.get("summary"),
        status=status_value,
        class_scope=class_scope,
        template_version=layout.get("template_version") or "practice-v3",
        ai_layout={
            "summary": layout.get("summary"),
            "target_audience": layout.get("target_audience"),
            "generation_source": layout.get("generation_source"),
            "import_task_id": import_task_id,
            "source_files": source_files or [],
            # Persist textbook extract so regenerate can ground on the same material.
            "source_text": (source_text or "")[:SOURCE_TEXT_STORE_CHARS],
            "source_extraction": {
                "mode": extraction_mode if not thin else ("seed_template" if thin else extraction_mode),
                "is_thin": thin,
                "char_count": len(source_text or ""),
                "files": extraction_metas or [],
            },
        },
        source_outline=outline,
        source_file_name=source_file_name,
        source_mime_type=source_mime_type,
        protected_file_path=protected_file_path,
        downloadable=False,
        knowledge_graph_status="not_started",
        published_at=now if status_value == "published" else None,
    )
    db.add(course)
    await db.flush()

    for chapter_index, chapter_data in enumerate(layout.get("chapters", []), start=1):
        chapter = CourseChapter(
            id=uuid.uuid4(),
            course_id=course.id,
            code=str(chapter_data.get("code") or f"ch{chapter_index}")[:64],
            title=str(chapter_data.get("title") or f"第 {chapter_index} 章")[:255],
            summary=chapter_data.get("summary"),
            content=chapter_data.get("content"),
            learning_objectives=chapter_data.get("learning_objectives") or [],
            key_points=chapter_data.get("key_points") or [],
            activities=chapter_data.get("activities") or [],
            estimated_minutes=int(chapter_data.get("estimated_minutes") or 30),
            order_index=int(chapter_data.get("order_index") or chapter_index),
        )
        db.add(chapter)
        await db.flush()

        for exercise_index, exercise_data in enumerate(chapter_data.get("exercises", []), start=1):
            if not exercise_data.get("stem"):
                continue
            db.add(
                CourseExercise(
                    id=uuid.uuid4(),
                    course_id=course.id,
                    chapter_id=chapter.id,
                    item_type=str(exercise_data.get("item_type") or "mcq")[:32],
                    stem=str(exercise_data.get("stem")),
                    options=exercise_data.get("options"),
                    answer_key=exercise_data.get("answer_key"),
                    rubric=exercise_data.get("rubric"),
                    hints=exercise_data.get("hints") or [],
                    difficulty=int(exercise_data.get("difficulty") or 2),
                    order_index=exercise_index,
                    llm_generation_meta=_exercise_meta(
                        exercise_data,
                        source=str(layout.get("generation_source") or "fallback"),
                    ),
                )
            )

    await _emit(68, "章节与练习已写入，正在索引教材…", stage="layout")

    # 教材切块入库，供「能引用教材的 AI」检索
    try:
        await index_course_source_text(
            db,
            course.id,
            (source_text or "")[:SOURCE_TEXT_STORE_CHARS],
            source_file=source_file_name,
        )
    except Exception:
        # 切块失败不阻断发课
        pass

    # 上传草稿只到知识图谱；互动课堂由教师在完成后勾选知识点再生成
    try:
        chapter_rows = (
            await db.execute(
                select(CourseChapter)
                .where(CourseChapter.course_id == course.id)
                .order_by(CourseChapter.order_index, CourseChapter.created_at)
            )
        ).scalars().all()
        await _emit(78, "正在生成知识图谱…", stage="knowledge_graph")
        await ensure_course_knowledge_graph(
            db,
            course,
            chapter_rows,
            force=True,
            use_llm=True,
        )
        await _emit(96, "知识图谱已就绪，可勾选知识点生成互动课堂", stage="knowledge_graph")
    except Exception:
        course.knowledge_graph_status = "not_started"
        await db.commit()
        await _emit(85, "知识图谱生成失败，课程草稿仍可用", stage="knowledge_graph")

    await db.commit()
    await db.refresh(course)
    return course


@router.get("", response_model=CourseListResponse)
async def list_courses(
    mine: bool = False,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseListResponse:
    if mine:
        _require_teacher(user)
        query = select(Course).where(Course.owner_user_id == user.id)
    else:
        query = select(Course).where(Course.status == "published")

    result = await db.execute(query.order_by(Course.updated_at.desc()))
    courses = [course for course in result.scalars().all() if mine or _can_view_course(course, user)]
    summaries = [await _to_course_summary(db, course, user) for course in courses]
    return CourseListResponse(courses=summaries, total=len(summaries))


@router.get("/upload-policy", response_model=CourseUploadPolicyResponse)
async def get_upload_policy(user: User = Depends(_get_current_user)) -> CourseUploadPolicyResponse:
    _require_teacher(user)
    return CourseUploadPolicyResponse(
        allowed_extensions=sorted(SUPPORTED_COURSE_EXTENSIONS),
        max_file_bytes=MAX_IMPORT_FILE_BYTES,
        max_batch_bytes=MAX_IMPORT_BATCH_BYTES,
        max_files=MAX_IMPORT_FILES,
        supports_folder_upload=True,
    )


@router.post("", response_model=CourseDetailResponse, status_code=status.HTTP_201_CREATED)
async def create_course_from_outline(
    request: CourseCreateRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseDetailResponse:
    _require_teacher(user)
    scoped = _require_class_scope_allowed(user, list(request.class_scope[:10]))
    course = await _save_generated_course(
        db=db,
        user=user,
        title=request.title,
        description=request.description,
        class_scope=scoped,
        status_value=request.status,
        source_file_name=None,
        source_mime_type=None,
        protected_file_path=None,
        source_text=request.outline_text,
    )
    return await get_course(course.id, db=db, user=user)


@router.post("/upload-v2", response_model=CourseImportTaskResponse, status_code=status.HTTP_202_ACCEPTED)
async def upload_course_v2(
    title: str = Form(...),
    description: Optional[str] = Form(None),
    class_scope: Optional[str] = Form(None),
    status_value: str = Form("draft"),
    files: List[UploadFile] = File(...),
    rel_paths: Optional[List[str]] = Form(None),
    user: User = Depends(_get_current_user),
) -> CourseImportTaskResponse:
    _require_teacher(user)
    clean_title = title.strip()
    if len(clean_title) < 2:
        raise HTTPException(status_code=400, detail="课程名称至少需要 2 个字符")

    scoped = _require_class_scope_allowed(user, _parse_class_scope(class_scope))

    task_id = uuid.uuid4().hex
    saved_files = await _save_import_uploads(
        task_id=task_id,
        user=user,
        files=files,
        rel_paths=rel_paths,
    )
    task = CourseImportTaskState(
        task_id=task_id,
        owner_user_id=str(user.id),
        title=clean_title[:255],
        description=description.strip() if description else None,
        class_scope=scoped,
        status_value=status_value if status_value in {"draft", "published"} else "draft",
        files=saved_files,
    )
    task.set_progress(4, f"已接收 {len(saved_files)} 个文件，进入后台生成队列", stage="queued")
    COURSE_IMPORT_TASKS[task_id] = task
    asyncio.create_task(_process_import_task(task_id))
    return _task_to_response(task)


@router.post("/upload", response_model=CourseDetailResponse, status_code=status.HTTP_201_CREATED)
async def upload_course(
    title: str = Form(...),
    description: Optional[str] = Form(None),
    class_scope: Optional[str] = Form(None),
    status_value: str = Form("draft"),
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseDetailResponse:
    _require_teacher(user)
    scoped = _require_class_scope_allowed(user, _parse_class_scope(class_scope))
    data = await file.read()
    if len(data) > MAX_UPLOAD_BYTES:
        raise HTTPException(status_code=413, detail="上传文件不能超过 8MB")

    PROTECTED_COURSE_DIR.mkdir(parents=True, exist_ok=True)
    teacher_dir = PROTECTED_COURSE_DIR / str(user.id)
    teacher_dir.mkdir(parents=True, exist_ok=True)
    filename = f"{uuid.uuid4().hex}_{_safe_filename(file.filename or 'course.txt')}"
    protected_path = teacher_dir / filename
    protected_path.write_bytes(data)

    source_text = decode_course_bytes(data)
    extraction_mode = "textbook_extract"
    extraction_metas: List[Dict[str, Any]] = []
    if _extension_for(file.filename or "") == ".pdf":
        pdf_text, meta = await asyncio.to_thread(extract_pdf_text_rich, protected_path)
        extraction_metas.append({"file": file.filename or protected_path.name, **meta})
        if is_usable_textbook_text(pdf_text) or (
            len(pdf_text.strip()) >= 200 and textbook_text_quality(pdf_text) >= 0.28
        ):
            source_text = pdf_text
            extraction_mode = "ocr" if meta.get("used_ocr") else "textbook_extract"
        else:
            extraction_mode = "seed_template"
            source_text = _build_textless_course_seed(
                title=title,
                description=description,
                files=[
                    CourseImportFileState(
                        name=file.filename or protected_path.name,
                        size=len(data),
                        relative_path=file.filename or protected_path.name,
                        stored_path=str(protected_path),
                    )
                ],
            )
    course = await _save_generated_course(
        db=db,
        user=user,
        title=title,
        description=description,
        class_scope=scoped,
        status_value=status_value,
        source_file_name=file.filename,
        source_mime_type=file.content_type,
        protected_file_path=str(protected_path),
        source_text=source_text,
        extraction_mode=extraction_mode,
        extraction_metas=extraction_metas or None,
    )
    return await get_course(course.id, db=db, user=user)


@router.get("/import-tasks/{task_id}", response_model=CourseImportTaskResponse)
async def get_import_task(
    task_id: str,
    user: User = Depends(_get_current_user),
) -> CourseImportTaskResponse:
    task = COURSE_IMPORT_TASKS.get(task_id)
    if not task:
        raise HTTPException(status_code=404, detail="导入任务不存在或已过期")
    if str(user.id) != task.owner_user_id and user.role != "admin":
        raise HTTPException(status_code=404, detail="导入任务不存在或已过期")
    return _task_to_response(task)


@router.get("/rewrite-tasks/{task_id}", response_model=CourseRewriteTaskResponse)
async def get_rewrite_task(
    task_id: str,
    user: User = Depends(_get_current_user),
) -> CourseRewriteTaskResponse:
    """查询 AI 重写进度（跳页后可继续轮询）。"""
    _require_teacher(user)
    task = COURSE_REWRITE_TASKS.get(task_id)
    if not task or task.owner_user_id != str(user.id):
        raise HTTPException(status_code=404, detail="重写任务不存在")
    return _rewrite_task_to_response(task)


@router.post("/rewrite-tasks/{task_id}/cancel", response_model=CourseRewriteTaskResponse)
async def cancel_rewrite_task(
    task_id: str,
    user: User = Depends(_get_current_user),
) -> CourseRewriteTaskResponse:
    """中断进行中的 AI 重写（当前章跑完后停止，已完成章节保留）。"""
    _require_teacher(user)
    task = COURSE_REWRITE_TASKS.get(task_id)
    if not task or task.owner_user_id != str(user.id):
        raise HTTPException(status_code=404, detail="重写任务不存在")
    if task.status in {"completed", "failed", "cancelled"}:
        return _rewrite_task_to_response(task)
    task.cancel_requested = True
    task.log("已收到中断请求，将在当前章完成后停止")
    return _rewrite_task_to_response(task)


@router.get("/{course_id}", response_model=CourseDetailResponse)
async def get_course(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseDetailResponse:
    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    summary = await _to_course_summary(db, course, user)
    chapters_result = await db.execute(
        select(CourseChapter)
        .where(CourseChapter.course_id == course.id)
        .order_by(CourseChapter.order_index, CourseChapter.created_at)
    )
    chapters = [await _chapter_summary(db, chapter) for chapter in chapters_result.scalars().all()]
    return CourseDetailResponse(**summary.model_dump(), ai_layout=course.ai_layout, source_outline=course.source_outline, chapters=chapters)


@router.get("/{course_id}/textbook/preview")
async def preview_course_textbook(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
):
    """在线预览教材原文（inline）。师生只要能看课即可预览；不提供学生下载入口。"""
    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")
    return _textbook_file_response(course, inline=True)


@router.get("/{course_id}/textbook/download")
async def download_course_textbook(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
):
    """下载教材原文。仅课程管理教师可用，学生端不可下载。"""
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限下载")
    return _textbook_file_response(course, inline=False)


@router.post("/{course_id}/reextract-textbook")
async def reextract_course_textbook(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
):
    """
    用改进后的 PDF/OCR 管线重新提取已上传教材文本，并重建 RAG 切块。
    不自动重写章节正文/练习——教师确认提取质量后再点「重写练习」。
    """
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限")

    protected = Path(course.protected_file_path or "")
    if not protected.exists():
        raise HTTPException(status_code=400, detail="课程未保存教材文件，无法重新提取")

    files: List[Path] = []
    if protected.is_file():
        files = [protected]
    else:
        files = sorted(
            path
            for path in protected.rglob("*")
            if path.is_file() and _extension_for(path.name) in SUPPORTED_COURSE_EXTENSIONS
        )
    if not files:
        raise HTTPException(status_code=400, detail="未找到可解析的教材文件")

    chunks: List[str] = []
    metas: List[Dict[str, Any]] = []
    for path in files:
        text, meta = await asyncio.to_thread(_extract_course_text_from_file, path)
        metas.append({"file": path.name, **meta})
        usable = is_usable_textbook_text(text) or (
            len(text.strip()) >= 200 and textbook_text_quality(text) >= 0.28
        )
        if usable:
            prefix = f"# 文件：{path.name}\n\n" if len(files) > 1 else ""
            chunks.append(f"{prefix}{text.strip()}")

    if not chunks:
        raise HTTPException(
            status_code=422,
            detail={
                "message": "重新提取后仍无可用教材文本（可能是扫描质量过低或缺少 OCR 依赖）",
                "files": metas,
            },
        )

    source_text = "\n\n---\n\n".join(chunks)[:SOURCE_TEXT_STORE_CHARS]
    used_ocr = any(bool(m.get("used_ocr")) for m in metas)
    extraction_mode = "ocr" if used_ocr else "textbook_extract"
    thin = is_thin_or_seed_source(source_text)

    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    layout = dict(layout)
    layout["source_text"] = source_text
    layout["source_extraction"] = {
        "mode": "seed_template" if thin else extraction_mode,
        "is_thin": thin,
        "char_count": len(source_text),
        "files": metas,
        "reextracted_at": utcnow_naive().isoformat(),
    }
    course.ai_layout = layout
    course.source_outline = build_source_outline(source_text)
    await db.flush()

    try:
        await index_course_source_text(db, course.id, source_text)
    except Exception:
        # Extraction success still valuable even if chunk index fails.
        pass

    await db.commit()
    await db.refresh(course)
    return {
        "course_id": str(course.id),
        "content_origin": _content_origin_payload(course),
        "source_extraction": layout.get("source_extraction"),
        "char_count": len(source_text),
        "message": "教材文本已重新提取并重建检索索引；可继续对章节执行「重写练习」。",
    }


def _to_course_kg_response(course: Course, graph: Dict[str, Any]) -> CourseKnowledgeGraphResponse:
    nodes = list(graph.get("nodes") if isinstance(graph.get("nodes"), list) else [])
    edges = list(graph.get("edges") if isinstance(graph.get("edges"), list) else [])

    # 兼容旧图谱：补上课程根节点，便于放射式浏览
    if nodes and not any(str(n.get("kind") or "") == "course" for n in nodes if isinstance(n, dict)):
        root_id = f"course-{str(course.id)[:8]}"
        nodes = [
            {
                "id": root_id,
                "kind": "course",
                "title": course.title,
                "chapter_id": None,
                "chapter_code": None,
                "order_index": 0,
                "summary": (course.description or "").strip() or f"本课程知识图谱依据教材「{course.title}」生成。",
                "study_suggestion": "从中心课程节点展开到各章，再进入具体知识点学习。",
                "textbook_excerpt": "",
                "key_points": [],
                "grounded_on_textbook": bool(graph.get("grounded_on_textbook")),
            },
            *nodes,
        ]
        chapter_ids = [n["id"] for n in nodes if isinstance(n, dict) and n.get("kind") == "chapter"]
        existing_pairs = {(e.get("source"), e.get("target")) for e in edges if isinstance(e, dict)}
        for chapter_id in chapter_ids:
            if (root_id, chapter_id) not in existing_pairs:
                edges.append(
                    {
                        "id": f"e-contains-{root_id}-{chapter_id}"[:120],
                        "source": root_id,
                        "target": chapter_id,
                        "relation": "contains",
                    }
                )

    return CourseKnowledgeGraphResponse(
        course_id=course.id,
        status=course.knowledge_graph_status or "not_started",
        grounded_on_textbook=bool(graph.get("grounded_on_textbook")),
        generation_source=str(graph.get("generation_source") or "") or None,
        source_chars=int(graph.get("source_chars") or 0),
        generated_at=str(graph.get("generated_at") or "") or None,
        nodes=nodes,
        edges=edges,
    )


@router.get("/{course_id}/knowledge-graph", response_model=CourseKnowledgeGraphResponse)
async def get_course_knowledge_graph(
    course_id: uuid.UUID,
    enrich: bool = False,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseKnowledgeGraphResponse:
    """返回课程知识图谱（章节/知识点均锚定上传教材）。缺省时自动从教材生成。"""
    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    chapters = (
        await db.execute(
            select(CourseChapter)
            .where(CourseChapter.course_id == course.id)
            .order_by(CourseChapter.order_index, CourseChapter.created_at)
        )
    ).scalars().all()

    stored = get_stored_course_knowledge_graph(course)
    needs_build = stored is None or course.knowledge_graph_status in {"not_started", "failed", "pending"}
    use_llm = enrich or (needs_build and bool((course.ai_layout or {}).get("source_text") if isinstance(course.ai_layout, dict) else False))

    if needs_build or (enrich and _can_manage_course(course, user)):
        graph = await ensure_course_knowledge_graph(
            db,
            course,
            chapters,
            force=enrich and _can_manage_course(course, user),
            use_llm=use_llm,
        )
    else:
        layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
        source_text = str(layout.get("source_text") or "")
        graph = sanitize_course_knowledge_graph(
            stored or {"nodes": [], "edges": [], "grounded_on_textbook": False},
            course=course,
            chapters=chapters,
            source_text=source_text,
        )
        # 纠错后写回，避免下次仍出现知识点互相 contains / 缺教材小节
        prev = stored or {}
        if graph.get("nodes") != prev.get("nodes") or graph.get("edges") != prev.get("edges"):
            await persist_course_knowledge_graph(db, course, graph, status="ready")
        # 摘要/法则仍空泛或串章时，按教材让 AI 补全知识点卡片
        graph = await refresh_concept_cards_if_needed(
            db,
            course,
            chapters,
            graph,
            source_text=source_text,
            force_all=False,
        )

    await db.refresh(course)
    return _to_course_kg_response(course, graph)


@router.post("/{course_id}/knowledge-graph/rebuild", response_model=CourseKnowledgeGraphResponse)
async def rebuild_course_knowledge_graph(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseKnowledgeGraphResponse:
    """教师：按教材原文重新抽取知识图谱（DeepSeek + 教材摘录）。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    chapters = (
        await db.execute(
            select(CourseChapter)
            .where(CourseChapter.course_id == course.id)
            .order_by(CourseChapter.order_index, CourseChapter.created_at)
        )
    ).scalars().all()
    graph = await ensure_course_knowledge_graph(
        db,
        course,
        chapters,
        force=True,
        use_llm=True,
    )
    try:
        sessions = await classroom_svc.ensure_course_classroom_sessions(
            db,
            course=course,
            graph=graph,
            owner_user_id=course.owner_user_id,
            regenerate_existing=True,
        )
        await classroom_svc.generate_pending_course_classrooms(
            db,
            course=course,
            sessions=sessions,
            force_all=True,
        )
    except Exception:
        logger.exception("重建图谱后互动课堂生成失败 course_id=%s", course.id)

    await db.refresh(course)
    return _to_course_kg_response(course, graph)


class ClassroomGenerateBody(BaseModel):
    node_ids: Optional[List[str]] = Field(
        default=None,
        description="仅生成勾选的概念节点；传入时会为这些节点确保会话",
    )
    existing_only: bool = Field(
        default=True,
        description="未传 node_ids 时：只续补已有会话的 pending/failed，不按图谱新建全部概念会话",
    )


def _classroom_session_node_id(session: Any) -> str:
    seed = session.seed_json if isinstance(getattr(session, "seed_json", None), dict) else {}
    nid = str(seed.get("node_id") or "").strip()
    if nid:
        return nid
    key = str(getattr(session, "source_scope_key", "") or "")
    marker = ":node:"
    idx = key.rfind(marker)
    return key[idx + len(marker) :] if idx >= 0 else ""


@router.post(
    "/{course_id}/interactive-classrooms/generate",
    status_code=status.HTTP_202_ACCEPTED,
)
async def generate_course_interactive_classrooms(
    course_id: uuid.UUID,
    force: bool = Query(False, description="是否强制重生成已有课堂"),
    body: ClassroomGenerateBody = Body(default_factory=ClassroomGenerateBody),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> Dict[str, Any]:
    """教师：后台续补/生成互动课堂（立即返回，前端轮询课程摘要进度）。

    - 传入 node_ids：仅为勾选知识点建会话并生成
    - 不传 node_ids 且 existing_only=true（默认）：只重试已有 pending/failed，不会按图谱全量新建
    - existing_only=false 且无 node_ids：按图谱全部概念生成（显式全量，慎用）
    """
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    course_key = str(course.id)
    if course_key in COURSE_CLASSROOM_BACKFILL_RUNNING:
        snapshot = await _classroom_generation_snapshot(db, course)
        raise HTTPException(
            status_code=409,
            detail={
                "message": "该课程互动课堂正在后台生成中",
                "generation": snapshot,
            },
        )

    selected_ids = [str(nid).strip() for nid in (body.node_ids or []) if str(nid).strip()]
    node_filter: Optional[List[str]] = selected_ids if body.node_ids is not None else None
    if body.node_ids is not None and not selected_ids:
        raise HTTPException(status_code=400, detail="请至少勾选一个知识点")

    chapters = (
        await db.execute(
            select(CourseChapter)
            .where(CourseChapter.course_id == course.id)
            .order_by(CourseChapter.order_index, CourseChapter.created_at)
        )
    ).scalars().all()
    graph = get_stored_course_knowledge_graph(course)
    if (node_filter is not None or not body.existing_only) and (
        not graph or course.knowledge_graph_status != "ready"
    ):
        graph = await ensure_course_knowledge_graph(
            db,
            course,
            chapters,
            force=True,
            use_llm=True,
        )

    if node_filter is not None:
        target_sessions = await classroom_svc.ensure_course_classroom_sessions(
            db,
            course=course,
            graph=graph or {},
            owner_user_id=course.owner_user_id,
            regenerate_existing=force,
            node_ids=node_filter,
        )
        if not target_sessions:
            raise HTTPException(status_code=400, detail="勾选的知识点无法匹配到概念节点")
    elif body.existing_only:
        # 默认续补：绝不按图谱扩容，只处理已有会话
        all_existing = await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
        target_sessions = [
            s
            for s in all_existing
            if force or s.status in {"pending", "failed", "generating"} or not (s.status == "ready" and s.scenes_json)
        ]
        if not target_sessions and all_existing:
            snapshot = await _classroom_generation_snapshot(db, course)
            return {
                "accepted": False,
                "already_ready": True,
                "course_id": course_key,
                "stats": {
                    "total": snapshot["total"],
                    "done": snapshot["done"],
                    "failed": snapshot["failed"],
                    "pending": int(snapshot.get("pending") or 0),
                    "generating": int(snapshot.get("generating") or 0),
                    "skipped": int(snapshot.get("done") or 0),
                    "queued": 0,
                },
                "generation": snapshot,
                "message": f"已就绪 {snapshot['done']}/{snapshot['total']}，跳过续补（不消耗额度）",
            }
        if not all_existing:
            raise HTTPException(
                status_code=400,
                detail="尚无已创建的互动课堂，请先通过「生成课堂」勾选知识点",
            )
    else:
        target_sessions = await classroom_svc.ensure_course_classroom_sessions(
            db,
            course=course,
            graph=graph or {},
            owner_user_id=course.owner_user_id,
            regenerate_existing=force,
            node_ids=None,
        )

    all_sessions = await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
    total = len(all_sessions)
    done = sum(1 for s in all_sessions if s.status == "ready" and s.scenes_json)
    failed = sum(1 for s in all_sessions if s.status == "failed")

    pending_targets = [
        s
        for s in target_sessions
        if force or not (s.status == "ready" and s.scenes_json)
    ]
    skipped_ready = sum(
        1 for s in target_sessions if s.status == "ready" and s.scenes_json and not force
    )

    if not pending_targets and total > 0 and not force:
        classroom_svc._update_course_classroom_progress(
            course,
            status="ready" if done >= total and failed == 0 else ("partial" if failed else "ready"),
            total=total,
            done=done,
            failed=failed,
        )
        await db.commit()
        await db.refresh(course)
        snapshot = await _classroom_generation_snapshot(db, course)
        return {
            "accepted": False,
            "already_ready": True,
            "course_id": course_key,
            "stats": {
                "total": total,
                "done": done,
                "failed": failed,
                "pending": int(snapshot.get("pending") or 0),
                "generating": int(snapshot.get("generating") or 0),
                "skipped": skipped_ready or done,
                "queued": 0,
            },
            "generation": snapshot,
            "message": f"已跳过 {skipped_ready or done} 个就绪课堂，无需消耗额度",
        }

    classroom_svc._update_course_classroom_progress(
        course,
        status="generating",
        total=total,
        done=done,
        failed=failed,
    )
    await db.commit()
    await db.refresh(course)

    COURSE_CLASSROOM_BACKFILL_CANCEL.discard(course_key)
    COURSE_CLASSROOM_BACKFILL_RUNNING.add(course_key)
    asyncio.create_task(
        _process_classroom_backfill_task(
            course_id=course.id,
            force=force,
            node_ids=node_filter,
            session_ids=[s.id for s in pending_targets] if body.existing_only and node_filter is None else None,
        )
    )
    snapshot = await _classroom_generation_snapshot(db, course)
    return {
        "accepted": True,
        "already_ready": False,
        "course_id": course_key,
        "stats": {
            "total": total,
            "done": done,
            "failed": failed,
            "pending": int(snapshot.get("pending") or 0),
            "generating": int(snapshot.get("generating") or 0),
            "skipped": skipped_ready,
            "queued": len(pending_targets),
        },
        "generation": snapshot,
        "message": (
            f"排队生成 {len(pending_targets)} 个"
            + (f"，跳过已就绪 {skipped_ready} 个" if skipped_ready else "")
            + "（不消耗就绪课堂额度）"
        ),
    }


@router.post("/{course_id}/interactive-classrooms/cancel")
async def cancel_course_interactive_classrooms(
    course_id: uuid.UUID,
    prune_pending: bool = Query(
        True,
        description="取消后删除仍为 pending/generating 的课堂会话（保留 ready/failed），用于撤销误触全量续补",
    ),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> Dict[str, Any]:
    """教师：取消正在进行的互动课堂后台生成。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    course_key = str(course.id)
    was_running = course_key in COURSE_CLASSROOM_BACKFILL_RUNNING
    COURSE_CLASSROOM_BACKFILL_CANCEL.add(course_key)

    pruned = 0
    if prune_pending:
        sessions = await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
        for session in sessions:
            # 只清队列中的 pending；正在 LLM 的 generating 等当前节写完
            if session.status == "pending":
                await db.delete(session)
                pruned += 1
        await db.commit()

    snapshot = await _classroom_generation_snapshot(db, course)
    if not was_running:
        # 任务已不在内存中跑（如进程重启后状态残留），直接按 DB 收敛进度
        sessions = await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
        total = len(sessions)
        done = sum(1 for s in sessions if s.status == "ready" and s.scenes_json)
        failed = sum(1 for s in sessions if s.status == "failed")
        pending = sum(1 for s in sessions if s.status == "pending")
        generating = sum(1 for s in sessions if s.status == "generating")
        for s in sessions:
            if s.status == "generating":
                s.status = "pending"
                s.error_message = (s.error_message or "生成已取消")[:500]
                pending += 1
                generating -= 1
        if generating > 0:
            status = "generating"
        elif pending > 0:
            status = "pending"
        elif failed and done:
            status = "partial"
        elif failed and not done:
            status = "failed"
        elif total == 0:
            status = "none"
        else:
            status = "ready"
        classroom_svc._update_course_classroom_progress(
            course,
            status=status,
            total=total,
            done=done,
            failed=failed,
        )
        await db.commit()
        await db.refresh(course)
        snapshot = await _classroom_generation_snapshot(db, course)
    elif pruned:
        # 后台仍在跑：进度总数先按清理后刷新，避免 UI 一直显示 2/45
        sessions = await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
        classroom_svc._update_course_classroom_progress(
            course,
            status="generating",
            total=len(sessions),
            done=sum(1 for s in sessions if s.status == "ready" and s.scenes_json),
            failed=sum(1 for s in sessions if s.status == "failed"),
        )
        await db.commit()
        await db.refresh(course)
        snapshot = await _classroom_generation_snapshot(db, course)

    return {
        "accepted": True,
        "was_running": was_running,
        "prune_pending": prune_pending,
        "pruned": pruned,
        "message": (
            "已请求取消"
            + ("，当前正在生成的一节会写完后停止" if was_running else "")
            + (f"，并清理了 {pruned} 个排队中的课堂" if pruned else "")
        ),
        "generation": snapshot,
    }


async def _process_classroom_backfill_task(
    *,
    course_id: uuid.UUID,
    force: bool,
    node_ids: Optional[List[str]] = None,
    session_ids: Optional[List[uuid.UUID]] = None,
) -> None:
    from app.services.course_notification_service import notify_course_classrooms_updated

    course_key = str(course_id)
    allow = {str(nid).strip() for nid in (node_ids or []) if str(nid).strip()} or None
    allow_session_ids = {str(sid) for sid in (session_ids or [])} or None
    try:
        async with get_session() as db:
            course = await db.get(Course, course_id)
            if not course:
                return
            sessions = await classroom_svc.list_course_classroom_sessions(
                db, course_id=course.id
            )
            if allow_session_ids is not None:
                sessions = [s for s in sessions if str(s.id) in allow_session_ids]
            elif allow is not None:
                sessions = [s for s in sessions if _classroom_session_node_id(s) in allow]
            if force:
                for session in sessions:
                    session.status = "pending"
                    session.error_message = None
                    session.outline_json = None
                    session.scenes_json = None
                await db.commit()
                sessions = await classroom_svc.list_course_classroom_sessions(
                    db, course_id=course.id
                )
                if allow_session_ids is not None:
                    sessions = [s for s in sessions if str(s.id) in allow_session_ids]
                elif allow is not None:
                    sessions = [s for s in sessions if _classroom_session_node_id(s) in allow]

            before_ready = sum(
                1
                for s in await classroom_svc.list_course_classroom_sessions(db, course_id=course.id)
                if s.status == "ready" and s.scenes_json
            )

            async def _on_progress(stats: Dict[str, int]):
                await db.refresh(course)

            await classroom_svc.generate_pending_course_classrooms(
                db,
                course=course,
                sessions=sessions,
                force_all=force,
                on_progress=_on_progress,
                should_cancel=lambda: course_key in COURSE_CLASSROOM_BACKFILL_CANCEL,
            )

            await db.refresh(course)
            after_sessions = await classroom_svc.list_course_classroom_sessions(
                db, course_id=course.id
            )
            after_ready = sum(
                1 for s in after_sessions if s.status == "ready" and s.scenes_json
            )
            added_ready = max(0, after_ready - before_ready)
            if course.status == "published" and added_ready > 0:
                try:
                    await notify_course_classrooms_updated(
                        db,
                        course=course,
                        actor_id=course.owner_user_id,
                        added_ready=added_ready,
                        ready_total=after_ready,
                    )
                    await db.commit()
                except Exception:
                    logger.exception(
                        "互动课堂续补完成通知失败 course_id=%s", course_id
                    )
    except Exception:
        logger.exception("后台续补互动课堂失败 course_id=%s", course_id)
        try:
            async with get_session() as db:
                course = await db.get(Course, course_id)
                if not course:
                    return
                snapshot = await _classroom_generation_snapshot(db, course)
                classroom_svc._update_course_classroom_progress(
                    course,
                    status="failed" if int(snapshot.get("done") or 0) == 0 else "partial",
                    total=int(snapshot.get("total") or 0),
                    done=int(snapshot.get("done") or 0),
                    failed=max(
                        int(snapshot.get("failed") or 0),
                        1 if int(snapshot.get("total") or 0) > int(snapshot.get("done") or 0) else 0,
                    ),
                )
                await db.commit()
        except Exception:
            logger.exception("写入续补失败状态时出错 course_id=%s", course_id)
    finally:
        COURSE_CLASSROOM_BACKFILL_RUNNING.discard(course_key)
        COURSE_CLASSROOM_BACKFILL_CANCEL.discard(course_key)


@router.put("/{course_id}/knowledge-graph", response_model=CourseKnowledgeGraphResponse)
async def save_course_knowledge_graph(
    course_id: uuid.UUID,
    payload: CourseKnowledgeGraphSaveRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseKnowledgeGraphResponse:
    """教师：保存节点/关系管理后的知识图谱快照。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    previous = get_stored_course_knowledge_graph(course) or {}
    graph = normalize_manual_knowledge_graph(
        payload.model_dump(),
        course=course,
        previous=previous,
    )
    if not graph["nodes"]:
        raise HTTPException(status_code=400, detail="至少保留一个图谱节点")
    await persist_course_knowledge_graph(db, course, graph, status="ready")
    await db.refresh(course)
    return _to_course_kg_response(course, graph)


@router.delete("/{course_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_course(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> None:
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限删除")

    protected_file_path = course.protected_file_path
    await db.execute(delete(CourseExercise).where(CourseExercise.course_id == course.id))
    await db.execute(delete(CourseChapter).where(CourseChapter.course_id == course.id))
    await db.delete(course)
    await db.commit()

    _remove_private_course_file(protected_file_path)


@router.post("/{course_id}/chapters/{chapter_id}/regenerate-exercises", response_model=CourseChapterDetail)
async def regenerate_chapter_exercises(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    quota_mode: Optional[str] = Query(None, description="strict|loose，默认读配置"),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseChapterDetail:
    """教师：活书块 — 重写本章精讲 + 练习（同步）。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    source_text = _course_source_text(course)
    source_excerpt = excerpt_for_chapter(source_text, chapter.title) if source_text else ""
    textbook_snippets = await _chapter_textbook_snippets(db, course, chapter)

    try:
        bundle = await generate_chapter_bundle(
            course_title=course.title,
            chapter_title=chapter.title,
            order_index=int(chapter.order_index or 1),
            source_excerpt=source_excerpt,
            existing_summary=chapter.summary or "",
            existing_content=chapter.content or "",
            key_points=chapter.key_points or [],
            textbook_snippets=textbook_snippets,
            quota_mode=quota_mode,
        )
    except ExerciseQuotaInsufficientError as exc:
        # 精讲往往已生成：先落库正文，再返回练习配额失败（避免「重写本章」看起来毫无变化）
        draft = exc.chapter_draft if isinstance(exc.chapter_draft, dict) else None
        if draft and (draft.get("content") or draft.get("summary")):
            chapter.summary = str(draft.get("summary") or chapter.summary or "") or chapter.summary
            chapter.content = str(draft.get("content") or chapter.content or "") or chapter.content
            if isinstance(draft.get("learning_objectives"), list):
                chapter.learning_objectives = draft.get("learning_objectives") or []
            if isinstance(draft.get("key_points"), list):
                chapter.key_points = draft.get("key_points") or []
            if isinstance(draft.get("activities"), list):
                chapter.activities = draft.get("activities") or []
            if draft.get("estimated_minutes") is not None:
                try:
                    chapter.estimated_minutes = int(draft.get("estimated_minutes") or chapter.estimated_minutes or 45)
                except (TypeError, ValueError):
                    pass
            course.updated_at = utcnow_naive()
            await db.commit()
            await db.refresh(chapter)
        warn = ""
        if isinstance(getattr(exc, "chapter_draft", None), dict):
            warn = str(exc.chapter_draft.get("generation_warning") or "").strip()
        if not warn and draft:
            warn = str(draft.get("generation_warning") or "").strip()
        hint = (
            "可点击「重新生成」再试，或「使用已生成的题目」以宽松模式保存当前有效题；精讲正文已保存时可刷新本页查看。"
        )
        if warn:
            hint = f"{warn} {hint}"
        elif "Insufficient Balance" in str(exc):
            hint = (
                "DeepSeek 余额不足，练习无法生成；若精讲已保存请刷新查看本地教材级精讲。"
                "请充值后再重试。 "
                + hint
            )
        raise HTTPException(
            status_code=422,
            detail={
                "message": (
                    "本章精讲已更新，但练习题未达到严格配额。"
                    if draft and (draft.get("content") or draft.get("summary"))
                    else (exc.message or EXERCISE_QUOTA_FAIL_MESSAGE)
                ),
                "code": "exercise_quota_insufficient",
                "missing": exc.missing,
                "report": exc.report,
                "exercises": exc.exercises,
                "partial_count": len(exc.exercises or []),
                "chapter_content_saved": bool(draft and (draft.get("content") or draft.get("summary"))),
                "generation_warning": warn or None,
                "hint": hint,
            },
        ) from exc

    chapter.summary = bundle.get("summary")
    chapter.content = bundle.get("content")
    chapter.learning_objectives = bundle.get("learning_objectives") or []
    chapter.key_points = bundle.get("key_points") or []
    chapter.activities = bundle.get("activities") or []
    chapter.estimated_minutes = int(bundle.get("estimated_minutes") or chapter.estimated_minutes or 45)

    await invalidate_chapter_reviews_for_rewrite(
        db,
        course_id=course.id,
        chapter_id=chapter.id,
        course_title=course.title or "班级课程",
        chapter_title=chapter.title or "章节",
        actor_id=user.id,
        class_scope=_class_scope(course),
    )
    await db.execute(delete(CourseExercise).where(CourseExercise.chapter_id == chapter.id))
    for exercise_index, exercise_data in enumerate(bundle.get("exercises") or [], start=1):
        if not exercise_data.get("stem"):
            continue
        db.add(
            CourseExercise(
                id=uuid.uuid4(),
                course_id=course.id,
                chapter_id=chapter.id,
                item_type=str(exercise_data.get("item_type") or "mcq")[:32],
                stem=str(exercise_data.get("stem")),
                options=exercise_data.get("options"),
                answer_key=exercise_data.get("answer_key"),
                rubric=exercise_data.get("rubric"),
                hints=exercise_data.get("hints") or [],
                difficulty=int(exercise_data.get("difficulty") or 2),
                order_index=exercise_index,
                llm_generation_meta=_exercise_meta(exercise_data, source="deepseek-chapter-bundle-grounded"),
            )
        )

    course.updated_at = utcnow_naive()
    await db.commit()

    exercises_result = await db.execute(
        select(CourseExercise)
        .where(CourseExercise.chapter_id == chapter.id)
        .order_by(CourseExercise.order_index, CourseExercise.created_at)
    )
    exercises = [
        _to_exercise_response(item)
        for item in _sort_exercise_models(list(exercises_result.scalars().all()))
    ]
    summary = await _chapter_summary(db, chapter)
    return CourseChapterDetail(
        **summary.model_dump(),
        content=chapter.content,
        activities=chapter.activities or [],
        exercises=exercises,
        content_origin=_content_origin_payload(course),
    )


class AcceptChapterPracticeBody(BaseModel):
    """宽松落库：使用严格模式失败时已生成的有效题目。"""

    exercises: List[Dict[str, Any]] = Field(default_factory=list)


@router.post("/{course_id}/chapters/{chapter_id}/accept-practice", response_model=CourseChapterDetail)
async def accept_chapter_practice(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    body: AcceptChapterPracticeBody,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseChapterDetail:
    """教师：宽松模式 — 保存已生成的有效题目（不强制配额、不伪造补齐）。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    exercise_list = filter_valid_exercises_for_accept(body.exercises)
    if not exercise_list:
        raise HTTPException(
            status_code=422,
            detail={
                "message": "没有可保存的有效题目（可能均为占位或空壳题）。请调整章节范围后重新生成。",
                "code": "no_valid_partial_exercises",
            },
        )

    await invalidate_chapter_reviews_for_rewrite(
        db,
        course_id=course.id,
        chapter_id=chapter.id,
        course_title=course.title or "班级课程",
        chapter_title=chapter.title or "章节",
        actor_id=user.id,
        class_scope=_class_scope(course),
    )
    await db.execute(delete(CourseExercise).where(CourseExercise.chapter_id == chapter.id))
    for exercise_index, exercise_data in enumerate(exercise_list, start=1):
        if not exercise_data.get("stem"):
            continue
        db.add(
            CourseExercise(
                id=uuid.uuid4(),
                course_id=course.id,
                chapter_id=chapter.id,
                item_type=str(exercise_data.get("item_type") or "mcq")[:32],
                stem=str(exercise_data.get("stem")),
                options=exercise_data.get("options"),
                answer_key=exercise_data.get("answer_key"),
                rubric=exercise_data.get("rubric"),
                hints=exercise_data.get("hints") or [],
                difficulty=int(exercise_data.get("difficulty") or 2),
                order_index=exercise_index,
                llm_generation_meta=_exercise_meta(
                    exercise_data, source="teacher-accept-partial-loose"
                ),
            )
        )

    course.updated_at = utcnow_naive()
    await db.commit()

    exercises_result = await db.execute(
        select(CourseExercise)
        .where(CourseExercise.chapter_id == chapter.id)
        .order_by(CourseExercise.order_index, CourseExercise.created_at)
    )
    exercises = [
        _to_exercise_response(item)
        for item in _sort_exercise_models(list(exercises_result.scalars().all()))
    ]
    summary = await _chapter_summary(db, chapter)
    return CourseChapterDetail(
        **summary.model_dump(),
        content=chapter.content,
        activities=chapter.activities or [],
        exercises=exercises,
        content_origin=_content_origin_payload(course),
    )


@router.post("/{course_id}/chapters/{chapter_id}/regenerate-practice", response_model=CourseChapterDetail)
async def regenerate_chapter_practice(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    quota_mode: Optional[str] = Query(None, description="strict|loose，默认读配置"),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseChapterDetail:
    """教师：活书块 — 仅重写本章练习，保留精讲正文。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    source_text = _course_source_text(course)
    source_excerpt = excerpt_for_chapter(source_text, chapter.title) if source_text else ""
    textbook_snippets = await _chapter_textbook_snippets(db, course, chapter)

    try:
        exercise_list = await generate_chapter_exercises(
            course_title=course.title,
            chapter_title=chapter.title,
            chapter_summary=chapter.summary or "",
            key_points=chapter.key_points or [],
            source_excerpt=source_excerpt,
            chapter_content=chapter.content or "",
            textbook_snippets=textbook_snippets,
            quota_mode=quota_mode,
        )
    except ExerciseQuotaInsufficientError as exc:
        raise HTTPException(
            status_code=422,
            detail={
                "message": exc.message or EXERCISE_QUOTA_FAIL_MESSAGE,
                "code": "exercise_quota_insufficient",
                "missing": exc.missing,
                "report": exc.report,
                "exercises": exc.exercises,
                "partial_count": len(exc.exercises or []),
                "hint": "可点击「重新生成」再试，或「使用已生成的题目」以宽松模式保存当前有效题。",
            },
        ) from exc

    await invalidate_chapter_reviews_for_rewrite(
        db,
        course_id=course.id,
        chapter_id=chapter.id,
        course_title=course.title or "班级课程",
        chapter_title=chapter.title or "章节",
        actor_id=user.id,
        class_scope=_class_scope(course),
    )
    await db.execute(delete(CourseExercise).where(CourseExercise.chapter_id == chapter.id))
    for exercise_index, exercise_data in enumerate(exercise_list or [], start=1):
        if not exercise_data.get("stem"):
            continue
        db.add(
            CourseExercise(
                id=uuid.uuid4(),
                course_id=course.id,
                chapter_id=chapter.id,
                item_type=str(exercise_data.get("item_type") or "mcq")[:32],
                stem=str(exercise_data.get("stem")),
                options=exercise_data.get("options"),
                answer_key=exercise_data.get("answer_key"),
                rubric=exercise_data.get("rubric"),
                hints=exercise_data.get("hints") or [],
                difficulty=int(exercise_data.get("difficulty") or 2),
                order_index=exercise_index,
                llm_generation_meta=_exercise_meta(exercise_data, source="deepseek-chapter-practice-grounded"),
            )
        )

    course.updated_at = utcnow_naive()
    await db.commit()

    exercises_result = await db.execute(
        select(CourseExercise)
        .where(CourseExercise.chapter_id == chapter.id)
        .order_by(CourseExercise.order_index, CourseExercise.created_at)
    )
    exercises = [
        _to_exercise_response(item)
        for item in _sort_exercise_models(list(exercises_result.scalars().all()))
    ]
    summary = await _chapter_summary(db, chapter)
    return CourseChapterDetail(
        **summary.model_dump(),
        content=chapter.content,
        activities=chapter.activities or [],
        exercises=exercises,
        content_origin=_content_origin_payload(course),
    )


@router.get("/{course_id}/rewrite-task", response_model=CourseRewriteTaskResponse)
async def get_course_rewrite_task(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseRewriteTaskResponse:
    """获取该课程进行中或最近一次重写任务（用于回到课程工坊恢复进度）。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    active = _find_active_rewrite_task(str(course.id), str(user.id))
    if active:
        return _rewrite_task_to_response(active)

    latest: Optional[CourseRewriteTaskState] = None
    for task in COURSE_REWRITE_TASKS.values():
        if task.course_id != str(course.id) or task.owner_user_id != str(user.id):
            continue
        if latest is None or task.updated_at > latest.updated_at:
            latest = task
    if not latest:
        raise HTTPException(status_code=404, detail="暂无重写任务")
    return _rewrite_task_to_response(latest)


async def _process_rewrite_task(task_id: str) -> None:
    task = COURSE_REWRITE_TASKS.get(task_id)
    if not task:
        return

    try:
        task.raise_if_cancelled()
        task.status = "processing"
        task.set_progress(2, "已开始后台重写，可离开本页")

        async with get_session() as db:
            course = await db.get(Course, uuid.UUID(task.course_id))
            if not course:
                raise RuntimeError("课程不存在")

            chapters_result = await db.execute(
                select(CourseChapter)
                .where(CourseChapter.course_id == course.id)
                .order_by(CourseChapter.order_index, CourseChapter.created_at)
            )
            chapters = list(chapters_result.scalars().all())
            if not chapters:
                raise RuntimeError("课程暂无章节，无法重写")

            task.total_chapters = len(chapters)
            task.completed_chapters = 0
            task.set_progress(5, f"共 {len(chapters)} 章，开始逐章重写")

            source_text = _course_source_text(course)

            for index, chapter in enumerate(chapters, start=1):
                task.raise_if_cancelled()
                task.current_chapter = chapter.title
                task.set_progress(
                    5 + int((index - 1) / max(1, len(chapters)) * 90),
                    f"正在重写第 {index}/{len(chapters)} 章：{chapter.title}",
                )

                source_excerpt = excerpt_for_chapter(source_text, chapter.title) if source_text else ""
                textbook_snippets = await _chapter_textbook_snippets(db, course, chapter)
                bundle = await generate_chapter_bundle(
                    course_title=course.title,
                    chapter_title=chapter.title,
                    order_index=int(chapter.order_index or 1),
                    source_excerpt=source_excerpt,
                    existing_summary=chapter.summary or "",
                    existing_content=chapter.content or "",
                    key_points=chapter.key_points or [],
                    textbook_snippets=textbook_snippets,
                )

                chapter.summary = bundle.get("summary")
                chapter.content = bundle.get("content")
                chapter.learning_objectives = bundle.get("learning_objectives") or []
                chapter.key_points = bundle.get("key_points") or []
                chapter.activities = bundle.get("activities") or []
                chapter.estimated_minutes = int(bundle.get("estimated_minutes") or 45)

                actor_id = uuid.UUID(task.owner_user_id) if task.owner_user_id else None
                await invalidate_chapter_reviews_for_rewrite(
                    db,
                    course_id=course.id,
                    chapter_id=chapter.id,
                    course_title=course.title or "班级课程",
                    chapter_title=chapter.title or "章节",
                    actor_id=actor_id,
                    class_scope=_class_scope(course),
                )
                await db.execute(delete(CourseExercise).where(CourseExercise.chapter_id == chapter.id))
                exercise_count = 0
                for exercise_index, exercise_data in enumerate(bundle.get("exercises") or [], start=1):
                    if not exercise_data.get("stem"):
                        continue
                    exercise_count += 1
                    db.add(
                        CourseExercise(
                            id=uuid.uuid4(),
                            course_id=course.id,
                            chapter_id=chapter.id,
                            item_type=str(exercise_data.get("item_type") or "mcq")[:32],
                            stem=str(exercise_data.get("stem")),
                            options=exercise_data.get("options"),
                            answer_key=exercise_data.get("answer_key"),
                            rubric=exercise_data.get("rubric"),
                            hints=exercise_data.get("hints") or [],
                            difficulty=int(exercise_data.get("difficulty") or 2),
                            order_index=exercise_index,
                            llm_generation_meta=_exercise_meta(
                                exercise_data, source="deepseek-chapter-bundle-grounded"
                            ),
                        )
                    )

                await db.commit()
                task.completed_chapters = index
                task.log(f"完成《{chapter.title}》· {exercise_count} 题")
                # 当前章落库后再响应中断，避免半章状态
                task.raise_if_cancelled()

            layout = dict(course.ai_layout or {})
            if source_text and not layout.get("source_text"):
                layout["source_text"] = source_text[:SOURCE_TEXT_STORE_CHARS]
            layout["generation_source"] = "deepseek-chapter-bundle"
            layout["template_version"] = "practice-v4-grounded"
            layout["summary"] = f"《{course.title}》按教材章节知识点生成精讲、正式练习与题解。"
            course.ai_layout = layout
            course.template_version = "practice-v4-grounded"
            if not course.description or "标准化课程排版" in (course.description or ""):
                course.description = layout["summary"]
            course.updated_at = utcnow_naive()
            await db.commit()

        task.current_chapter = None
        task.status = "completed"
        task.set_progress(100, f"全部 {task.total_chapters} 章重写完成，可预览查看")
    except RewriteCancelled as exc:
        task.current_chapter = None
        task.status = "cancelled"
        task.error = str(exc)
        done = task.completed_chapters
        total = task.total_chapters
        task.set_progress(
            task.progress,
            f"已中断：保留已完成的 {done}/{total or '?'} 章，可再次点击「AI 重写」继续",
        )
    except Exception as exc:
        task.status = "failed"
        task.error = str(exc)
        task.set_progress(task.progress, f"重写失败：{exc}")


@router.post(
    "/{course_id}/regenerate-exercises",
    response_model=CourseRewriteTaskResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
async def regenerate_course_exercises(
    course_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseRewriteTaskResponse:
    """Teacher-only: 后台重写全部章节；立即返回任务，前端轮询进度。"""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")

    existing = _find_active_rewrite_task(str(course.id), str(user.id))
    if existing:
        return _rewrite_task_to_response(existing)

    chapter_count = await db.scalar(
        select(func.count(CourseChapter.id)).where(CourseChapter.course_id == course.id)
    )
    if int(chapter_count or 0) <= 0:
        raise HTTPException(status_code=400, detail="课程暂无章节，无法生成练习")

    task_id = uuid.uuid4().hex
    task = CourseRewriteTaskState(
        task_id=task_id,
        owner_user_id=str(user.id),
        course_id=str(course.id),
        course_title=course.title or "",
        total_chapters=int(chapter_count or 0),
        message="已加入重写队列",
    )
    COURSE_REWRITE_TASKS[task_id] = task
    asyncio.create_task(_process_rewrite_task(task_id))
    task.set_progress(1, "已加入后台队列，可离开本页")
    return _rewrite_task_to_response(task)


def _normalize_answer_text(raw: str) -> str:
    text = (raw or "").strip().lower()
    text = re.sub(r"\$+", "", text)
    text = re.sub(r"\\left|\\right", "", text)
    text = re.sub(r"\\frac\s*\{([^}]*)\}\s*\{([^}]*)\}", r"(\1)/(\2)", text)
    text = text.replace("\\div", "/").replace("\\times", "*").replace("\\cdot", "*")
    text = text.replace("\\", "")
    text = re.sub(r"\s+", "", text)
    return text


@router.post(
    "/{course_id}/chapters/{chapter_id}/exercises/{exercise_id}/attachments",
    summary="上传章节练习作答附件（手写拍照）",
)
async def upload_course_exercise_attachment(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    exercise_id: uuid.UUID,
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> Dict[str, Any]:
    from pathlib import Path
    from datetime import datetime

    from app.services.image_ocr_service import ocr_image_file

    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    exercise = await db.get(CourseExercise, exercise_id)
    if not exercise or str(exercise.chapter_id) != str(chapter.id):
        raise HTTPException(status_code=404, detail="练习不存在")

    ext = Path(file.filename or "").suffix.lower() or ".jpg"
    if ext not in {".jpg", ".jpeg", ".png", ".webp", ".gif", ".bmp"}:
        raise HTTPException(status_code=400, detail="仅支持图片附件")

    content = await file.read()
    if not content:
        raise HTTPException(status_code=400, detail="空文件")
    if len(content) > 8 * 1024 * 1024:
        raise HTTPException(status_code=400, detail="图片不能超过 8MB")

    save_dir = Path("uploads") / "course-attempts" / str(user.id)
    save_dir.mkdir(parents=True, exist_ok=True)
    filename = f"{exercise_id}_{int(datetime.now().timestamp())}{ext}"
    save_path = save_dir / filename
    save_path.write_bytes(content)

    url = f"/uploads/course-attempts/{user.id}/{filename}"
    ocr_text = ocr_image_file(save_path)
    return {"url": url, "ocr_text": ocr_text, "filename": filename}


@router.post(
    "/{course_id}/chapters/{chapter_id}/exercises/{exercise_id}/attempts",
    response_model=CourseAttemptResponse,
    summary="提交班级课程练习作答",
)
async def submit_course_exercise_attempt(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    exercise_id: uuid.UUID,
    payload: CourseAttemptSubmitRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseAttemptResponse:
    from app.services.course_attempt_grading_service import grade_course_exercise_attempt
    from app.services.course_generation_service import AI_GRADED_EXERCISE_TYPES

    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    exercise = await db.get(CourseExercise, exercise_id)
    if not exercise or str(exercise.chapter_id) != str(chapter.id):
        raise HTTPException(status_code=404, detail="练习不存在")

    existing = await db.execute(
        select(CourseAttempt.id).where(
            CourseAttempt.user_id == user.id,
            CourseAttempt.exercise_id == exercise.id,
        ).limit(1)
    )
    if existing.scalar_one_or_none() is not None:
        raise HTTPException(status_code=409, detail="本题已作答，不可重做")

    attachments = [
        str(u).strip()
        for u in (payload.attachment_urls or [])
        if str(u).strip().startswith("/uploads/course-attempts/")
    ][:4]

    graded = await grade_course_exercise_attempt(
        db,
        user_id=str(user.id),
        exercise=exercise,
        response=payload.response or "",
        ocr_text=payload.ocr_text or "",
    )

    item_type = str(exercise.item_type or "").strip().lower()
    # 客观题允许客户端初判兜底；开放题一律以服务端 AI/规则为准
    if item_type in AI_GRADED_EXERCISE_TYPES or graded.get("grading_method") in {"ai", "fallback"}:
        is_correct = graded.get("is_correct")
        score = graded.get("score")
    else:
        is_correct = graded.get("is_correct") if payload.is_correct is None else bool(payload.is_correct)
        score = graded.get("score") if is_correct else 0
        if is_correct and not score:
            score = 100

    attempt = CourseAttempt(
        user_id=user.id,
        course_id=course.id,
        chapter_id=chapter.id,
        exercise_id=exercise.id,
        response=(payload.response or "")[:8000],
        is_correct=is_correct,
        score=score,
        attachment_urls=attachments or None,
        feedback=(graded.get("feedback") or None),
        grading_method=graded.get("grading_method"),
    )
    db.add(attempt)
    await apply_attempt_to_review(
        db,
        user_id=user.id,
        course_id=course.id,
        chapter_id=chapter.id,
        exercise_id=exercise.id,
        is_correct=bool(is_correct) if is_correct is not None else False,
    )
    await db.commit()
    await db.refresh(attempt)
    return CourseAttemptResponse(
        id=attempt.id,
        exercise_id=attempt.exercise_id,
        chapter_id=attempt.chapter_id,
        response=attempt.response,
        is_correct=attempt.is_correct,
        score=attempt.score,
        attachment_urls=attempt.attachment_urls if isinstance(attempt.attachment_urls, list) else None,
        feedback=attempt.feedback,
        grading_method=attempt.grading_method,
        created_at=attempt.created_at,
    )


@router.get(
    "/{course_id}/chapters/{chapter_id}/attempts",
    response_model=CourseChapterAttemptsResponse,
    summary="获取本章最近作答（用于恢复进度）",
)
async def list_chapter_attempts(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseChapterAttemptsResponse:
    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    result = await db.execute(
        select(CourseAttempt)
        .where(
            CourseAttempt.user_id == user.id,
            CourseAttempt.chapter_id == chapter.id,
        )
        .order_by(CourseAttempt.created_at.desc())
        .limit(200)
    )
    rows = list(result.scalars().all())
    # 每题只保留最近一次
    latest: Dict[str, CourseAttempt] = {}
    for row in rows:
        key = str(row.exercise_id)
        if key not in latest:
            latest[key] = row

    return CourseChapterAttemptsResponse(
        attempts=[
            CourseAttemptResponse(
                id=item.id,
                exercise_id=item.exercise_id,
                chapter_id=item.chapter_id,
                response=item.response,
                is_correct=item.is_correct,
                score=item.score,
                attachment_urls=item.attachment_urls if isinstance(item.attachment_urls, list) else None,
                feedback=item.feedback,
                grading_method=item.grading_method,
                created_at=item.created_at,
            )
            for item in latest.values()
        ]
    )


@router.post("/{course_id}/rag/retrieve", response_model=CourseRagRetrieveResponse, summary="检索教材原文片段")
async def retrieve_course_rag(
    course_id: uuid.UUID,
    payload: CourseRagRetrieveRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseRagRetrieveResponse:
    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")
    snippets = await retrieve_textbook_snippets(
        db,
        course.id,
        payload.query,
        chapter_title=payload.chapter_title,
        top_k=payload.top_k,
    )
    await db.commit()  # 可能懒加载建了 chunks
    return CourseRagRetrieveResponse(
        snippets=[
            {
                "text": s.text,
                "score": s.score,
                "chunk_index": s.chunk_index,
                "source_file": s.source_file,
                "chapter_title": s.chapter_title,
            }
            for s in snippets
        ]
    )


@router.get("/{course_id}/chapters/{chapter_id}", response_model=CourseChapterDetail)
async def get_course_chapter(
    course_id: uuid.UUID,
    chapter_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseChapterDetail:
    course = await db.get(Course, course_id)
    if not course or not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    chapter = await db.get(CourseChapter, chapter_id)
    if not chapter or str(chapter.course_id) != str(course.id):
        raise HTTPException(status_code=404, detail="章节不存在")

    exercises_result = await db.execute(
        select(CourseExercise)
        .where(CourseExercise.chapter_id == chapter.id)
        .order_by(CourseExercise.order_index, CourseExercise.created_at)
    )
    exercises = [
        _to_exercise_response(item)
        for item in _sort_exercise_models(list(exercises_result.scalars().all()))
    ]
    summary = await _chapter_summary(db, chapter)
    return CourseChapterDetail(
        **summary.model_dump(),
        content=chapter.content,
        activities=chapter.activities or [],
        exercises=exercises,
        content_origin=_content_origin_payload(course),
    )


@router.patch("/{course_id}/publish", response_model=CourseSummaryResponse)
async def publish_course(
    course_id: uuid.UUID,
    force: bool = Query(False, description="忽略互动课堂未就绪强制发布"),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseSummaryResponse:
    from app.services.course_notification_service import notify_course_published

    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限发布")

    classroom = await _classroom_generation_snapshot(db, course)
    block_reason = _classroom_publish_block_reason(classroom)
    if block_reason and not force:
        raise HTTPException(status_code=409, detail=block_reason)

    first_publish = course.status != "published"
    course.status = "published"
    course.published_at = utcnow_naive()
    if first_publish:
        try:
            await notify_course_published(db, course=course, actor_id=user.id)
        except Exception:
            logger.exception("发布课程站内通知失败 course_id=%s", course.id)
    await db.commit()
    await db.refresh(course)
    return await _to_course_summary(db, course, user)


class CourseDownloadableRequest(BaseModel):
    downloadable: bool


@router.patch("/{course_id}/downloadable", response_model=CourseSummaryResponse)
async def set_course_downloadable(
    course_id: uuid.UUID,
    payload: CourseDownloadableRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(_get_current_user),
) -> CourseSummaryResponse:
    """Teacher toggles whether students can only read or unlock materials."""
    _require_teacher(user)
    course = await db.get(Course, course_id)
    if not course or not _can_manage_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限操作")
    course.downloadable = bool(payload.downloadable)
    await db.commit()
    await db.refresh(course)
    return await _to_course_summary(db, course, user)

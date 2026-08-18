"""AI 互动课堂 API。

课程课堂由教师上传/重建时预生成；学生仅可查看已 ready 的课堂。
个人概念学习（concept_task）仍可由本人生成。
"""
from __future__ import annotations

import logging
from datetime import datetime
from typing import Any, Dict, List, Optional
from uuid import UUID

from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status
from fastapi.responses import Response
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.dependencies.auth import get_current_user_id
from app.models.classroom_session import ClassroomSession
from app.models.course import Course
from app.models.user import User
from app.services import interactive_classroom_service as classroom_svc
from app.services.classroom_pptx_export import build_classroom_pptx_bytes
from app.services.classroom_zip_export import (
    build_classroom_zip_bytes,
    parse_classroom_zip_bytes,
)

logger = logging.getLogger(__name__)
router = APIRouter()


class CreateClassroomSessionRequest(BaseModel):
    source_type: str = Field(..., description="concept_task | course_concept")
    title: str
    subject: Optional[str] = None
    description: str = ""
    chapter_title: Optional[str] = None
    study_suggestion: Optional[str] = None
    key_points: List[str] = []
    markmap_markdown: Optional[str] = None
    concept_map: Optional[Dict[str, Any]] = None
    textbook_excerpt: Optional[str] = None
    article_content: Optional[str] = None
    task_id: Optional[str] = None
    concept_scope_key: Optional[str] = None
    course_id: Optional[str] = None
    node_id: Optional[str] = None
    force_new: bool = False


class ClassroomSessionResponse(BaseModel):
    id: str
    source_type: str
    source_scope_key: str
    title: str
    subject: Optional[str] = None
    status: str
    error_message: Optional[str] = None
    outline: Optional[Dict[str, Any]] = None
    scenes: Optional[List[Dict[str, Any]]] = None
    course_id: Optional[str] = None
    node_id: Optional[str] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None


class CourseClassroomListResponse(BaseModel):
    course_id: str
    sessions: List[ClassroomSessionResponse]
    generation: Optional[Dict[str, Any]] = None


def _to_response(session: ClassroomSession) -> ClassroomSessionResponse:
    scenes = session.scenes_json if isinstance(session.scenes_json, list) else None
    outline = session.outline_json if isinstance(session.outline_json, dict) else None
    seed = session.seed_json if isinstance(session.seed_json, dict) else {}
    course_id, node_id = classroom_svc.parse_course_ref_from_scope(session.source_scope_key)
    return ClassroomSessionResponse(
        id=str(session.id),
        source_type=session.source_type,
        source_scope_key=session.source_scope_key,
        title=session.title,
        subject=session.subject,
        status=session.status,
        error_message=session.error_message,
        outline=outline,
        scenes=scenes,
        course_id=course_id or (str(seed.get("course_id")) if seed.get("course_id") else None),
        node_id=node_id or (str(seed.get("node_id")) if seed.get("node_id") else None),
        created_at=session.created_at,
        updated_at=session.updated_at,
    )


async def _get_user(db: AsyncSession, user_id: UUID) -> User:
    user = await db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=401, detail="用户不存在")
    return user


def _is_teacher(user: User) -> bool:
    return user.role in {"teacher", "admin"}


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


async def _load_course(db: AsyncSession, course_id: str | UUID) -> Course:
    try:
        course_uuid = course_id if isinstance(course_id, UUID) else UUID(str(course_id))
    except ValueError as exc:
        raise HTTPException(status_code=400, detail="course_id 无效") from exc
    course = await db.get(Course, course_uuid)
    if not course:
        raise HTTPException(status_code=404, detail="课程不存在")
    return course


async def _require_session_access(
    db: AsyncSession,
    *,
    session: ClassroomSession,
    user: User,
    manage: bool = False,
) -> None:
    if session.source_type == "course_concept":
        course_id, _ = classroom_svc.parse_course_ref_from_scope(session.source_scope_key)
        if not course_id:
            raise HTTPException(status_code=404, detail="课堂不存在")
        course = await _load_course(db, course_id)
        if manage:
            if not _can_manage_course(course, user):
                raise HTTPException(status_code=403, detail="仅课程教师可生成互动课堂")
        elif not _can_view_course(course, user):
            raise HTTPException(status_code=404, detail="课堂不存在或无权限查看")
        return

    if str(session.user_id) != str(user.id):
        raise HTTPException(status_code=404, detail="课堂不存在")


@router.post("/sessions", response_model=ClassroomSessionResponse)
async def create_or_get_session(
    body: CreateClassroomSessionRequest,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    user = await _get_user(db, user_id)
    if body.source_type not in {"concept_task", "course_concept"}:
        raise HTTPException(status_code=400, detail="source_type 仅支持 concept_task / course_concept")

    try:
        scope_key = classroom_svc.build_source_scope_key(
            source_type=body.source_type,
            task_id=body.task_id,
            concept_scope_key=body.concept_scope_key,
            course_id=body.course_id,
            node_id=body.node_id,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    seed = {
        "title": body.title,
        "subject": body.subject,
        "description": body.description,
        "chapter_title": body.chapter_title,
        "study_suggestion": body.study_suggestion,
        "key_points": body.key_points,
        "markmap_markdown": body.markmap_markdown,
        "concept_map": body.concept_map,
        "textbook_excerpt": body.textbook_excerpt,
        "article_content": body.article_content,
        "task_id": body.task_id,
        "course_id": body.course_id,
        "node_id": body.node_id,
    }

    if body.source_type == "course_concept":
        if not body.course_id or not body.node_id:
            raise HTTPException(status_code=400, detail="course_concept 需要 course_id 与 node_id")
        course = await _load_course(db, body.course_id)
        if not _can_view_course(course, user):
            raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

        existing = await classroom_svc.get_session_by_scope_key(db, source_scope_key=scope_key)
        if existing and not body.force_new:
            return _to_response(existing)
        if existing and body.force_new:
            if not _can_manage_course(course, user):
                raise HTTPException(status_code=403, detail="仅课程教师可重新生成互动课堂")
            existing.title = body.title[:255]
            existing.subject = body.subject
            existing.status = "pending"
            existing.error_message = None
            existing.seed_json = seed
            existing.outline_json = None
            existing.scenes_json = None
            await db.commit()
            await db.refresh(existing)
            return _to_response(existing)

        # 课程课堂应由上传流水线预创建；这里仅教师可手动补建占位
        if not _can_manage_course(course, user):
            raise HTTPException(status_code=404, detail="互动课堂尚未生成")

        session = ClassroomSession(
            user_id=course.owner_user_id,
            source_type="course_concept",
            source_scope_key=scope_key,
            title=body.title[:255],
            subject=body.subject,
            status="pending",
            seed_json=seed,
        )
        db.add(session)
        await db.commit()
        await db.refresh(session)
        return _to_response(session)

    # concept_task：本人作用域
    existing = await classroom_svc.get_session_by_scope(
        db, user_id=user_id, source_scope_key=scope_key
    )
    if existing and not body.force_new:
        return _to_response(existing)
    if existing and body.force_new:
        existing.title = body.title[:255]
        existing.subject = body.subject
        existing.status = "pending"
        existing.error_message = None
        existing.seed_json = seed
        existing.outline_json = None
        existing.scenes_json = None
        await db.commit()
        await db.refresh(existing)
        return _to_response(existing)

    session = ClassroomSession(
        user_id=user_id,
        source_type="concept_task",
        source_scope_key=scope_key,
        title=body.title[:255],
        subject=body.subject,
        status="pending",
        seed_json=seed,
    )
    db.add(session)
    await db.commit()
    await db.refresh(session)
    return _to_response(session)


@router.get("/sessions/{session_id}", response_model=ClassroomSessionResponse)
async def get_session(
    session_id: UUID,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    user = await _get_user(db, user_id)
    session = await classroom_svc.get_session_by_id(db, session_id=session_id)
    if not session:
        raise HTTPException(status_code=404, detail="课堂不存在")
    await _require_session_access(db, session=session, user=user, manage=False)
    return _to_response(session)


@router.get("/by-course/{course_id}/node/{node_id}", response_model=ClassroomSessionResponse)
async def get_course_node_classroom(
    course_id: UUID,
    node_id: str,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    user = await _get_user(db, user_id)
    course = await _load_course(db, course_id)
    if not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    scope_key = classroom_svc.build_source_scope_key(
        source_type="course_concept",
        course_id=str(course_id),
        node_id=node_id,
    )
    session = await classroom_svc.get_session_by_scope_key(db, source_scope_key=scope_key)
    if not session:
        raise HTTPException(status_code=404, detail="互动课堂尚未生成")
    if not _can_manage_course(course, user) and not (session.status == "ready" and session.scenes_json):
        raise HTTPException(status_code=404, detail="互动课堂尚未就绪")
    return _to_response(session)


@router.post(
    "/by-course/{course_id}/node/{node_id}/generate",
    response_model=ClassroomSessionResponse,
)
async def generate_course_node_classroom(
    course_id: UUID,
    node_id: str,
    force: bool = Query(False, description="是否强制重生成已就绪课堂"),
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    """教师：单补某个知识点的互动课堂。"""
    from app.services.course_knowledge_graph_service import get_stored_course_knowledge_graph

    user = await _get_user(db, user_id)
    course = await _load_course(db, course_id)
    if not _can_manage_course(course, user):
        raise HTTPException(status_code=403, detail="仅课程教师可单补互动课堂")

    graph = get_stored_course_knowledge_graph(course) or {}
    nodes = graph.get("nodes") if isinstance(graph, dict) else []
    node = None
    if isinstance(nodes, list):
        for item in nodes:
            if isinstance(item, dict) and str(item.get("id") or "") == node_id:
                node = item
                break
    if not node or str(node.get("kind") or "").strip().lower() != "concept":
        raise HTTPException(status_code=404, detail="知识点不存在或不是概念节点")

    try:
        session = await classroom_svc.ensure_single_course_classroom_session(
            db,
            course=course,
            node=node,
            owner_user_id=course.owner_user_id,
            regenerate_existing=False,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    if session.status == "generating":
        raise HTTPException(status_code=409, detail="该知识点课堂正在生成中")

    if session.status == "ready" and session.scenes_json and not force:
        return _to_response(session)

    session.status = "pending"
    session.error_message = None
    session.outline_json = None
    session.scenes_json = None
    # 刷新 seed，避免图谱改过后仍用旧材料
    session.seed_json = {
        "title": str(node.get("title") or session.title),
        "subject": str(getattr(course, "title", "") or ""),
        "description": str(node.get("summary") or ""),
        "chapter_title": "",
        "study_suggestion": str(node.get("study_suggestion") or ""),
        "key_points": [
            str(p).strip()
            for p in (node.get("key_points") or [])
            if str(p).strip()
        ]
        if isinstance(node.get("key_points"), list)
        else [],
        "textbook_excerpt": str(node.get("textbook_excerpt") or ""),
        "course_id": str(course.id),
        "node_id": node_id,
    }
    await db.commit()
    await db.refresh(session)

    updated = await classroom_svc.generate_classroom_content(db, session)
    if updated.status == "failed":
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=updated.error_message or "单补互动课堂失败",
        )

    if course.status == "published" and updated.status == "ready":
        try:
            from app.services.course_notification_service import notify_course_classrooms_updated

            all_sessions = await classroom_svc.list_course_classroom_sessions(
                db, course_id=course.id
            )
            ready_total = sum(
                1 for s in all_sessions if s.status == "ready" and s.scenes_json
            )
            await notify_course_classrooms_updated(
                db,
                course=course,
                actor_id=user.id,
                added_ready=1,
                ready_total=ready_total,
            )
            await db.commit()
        except Exception:
            logger.exception("单补课堂完成通知失败 course_id=%s node_id=%s", course_id, node_id)

    return _to_response(updated)


@router.get("/by-course/{course_id}", response_model=CourseClassroomListResponse)
async def list_course_classrooms(
    course_id: UUID,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    user = await _get_user(db, user_id)
    course = await _load_course(db, course_id)
    if not _can_view_course(course, user):
        raise HTTPException(status_code=404, detail="课程不存在或无权限查看")

    sessions = await classroom_svc.list_course_classroom_sessions(db, course_id=course_id)
    if not _can_manage_course(course, user):
        sessions = [s for s in sessions if s.status == "ready" and s.scenes_json]
        generation = None
    else:
        total = len(sessions)
        done = sum(1 for s in sessions if s.status == "ready" and s.scenes_json)
        failed = sum(1 for s in sessions if s.status == "failed")
        pending = sum(1 for s in sessions if s.status == "pending")
        generating = sum(1 for s in sessions if s.status == "generating")
        samples = []
        for s in sessions:
            if s.status != "failed" or not s.error_message:
                continue
            samples.append(f"「{s.title}」{str(s.error_message)[:80]}")
            if len(samples) >= 3:
                break
        if failed and done:
            status = "partial"
        elif failed and not done:
            status = "failed"
        elif generating:
            status = "generating"
        elif pending:
            status = "pending"
        elif total and done >= total:
            status = "ready"
        elif total:
            status = "pending"
        else:
            status = "none"
        generation = {
            "status": status,
            "total": total,
            "done": done,
            "failed": failed,
            "pending": pending,
            "generating": generating,
            "failure_samples": samples,
            "error_hint": "；".join(samples) if samples else None,
        }
    return CourseClassroomListResponse(
        course_id=str(course_id),
        sessions=[_to_response(s) for s in sessions],
        generation=generation,
    )


@router.post("/sessions/{session_id}/generate", response_model=ClassroomSessionResponse)
async def generate_session(
    session_id: UUID,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    user = await _get_user(db, user_id)
    session = await classroom_svc.get_session_by_id(db, session_id=session_id)
    if not session:
        raise HTTPException(status_code=404, detail="课堂不存在")

    if session.source_type == "course_concept":
        await _require_session_access(db, session=session, user=user, manage=True)
    else:
        await _require_session_access(db, session=session, user=user, manage=False)

    if session.status == "generating":
        raise HTTPException(status_code=409, detail="课堂正在生成中")
    if session.status == "ready" and session.scenes_json:
        return _to_response(session)

    updated = await classroom_svc.generate_classroom_content(db, session)
    if updated.status == "failed":
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=updated.error_message or "课堂生成失败",
        )
    return _to_response(updated)


@router.post("/sessions/{session_id}/regenerate", response_model=ClassroomSessionResponse)
async def regenerate_session(
    session_id: UUID,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    """重生成会消耗 LLM 额度：课程课堂仅教师；概念课堂仅本人。学生不可导出/不可替他人生成。"""
    user = await _get_user(db, user_id)
    session = await classroom_svc.get_session_by_id(db, session_id=session_id)
    if not session:
        raise HTTPException(status_code=404, detail="课堂不存在")

    if session.source_type == "course_concept":
        await _require_session_access(db, session=session, user=user, manage=True)
    else:
        # 概念课堂：仅会话所有者可重生成（防他人蹭额度）
        if str(session.user_id) != str(user.id):
            raise HTTPException(status_code=403, detail="仅本人可重新生成该互动课堂")
        await _require_session_access(db, session=session, user=user, manage=False)

    if session.status == "generating":
        raise HTTPException(status_code=409, detail="课堂正在生成中")

    session.status = "pending"
    session.error_message = None
    session.outline_json = None
    session.scenes_json = None
    await db.commit()
    await db.refresh(session)

    updated = await classroom_svc.generate_classroom_content(db, session)
    if updated.status == "failed":
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=updated.error_message or "课堂生成失败",
        )
    return _to_response(updated)


@router.get("/sessions/{session_id}/export-pptx")
async def export_session_pptx(
    session_id: UUID,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    """教师专属：导出互动课堂 PPTX（不调 LLM）。学生禁止下载。"""
    user = await _get_user(db, user_id)
    if not _is_teacher(user):
        raise HTTPException(status_code=403, detail="仅教师可导出课件 PPTX")

    session = await classroom_svc.get_session_by_id(db, session_id=session_id)
    if not session:
        raise HTTPException(status_code=404, detail="课堂不存在")

    if session.source_type == "course_concept":
        await _require_session_access(db, session=session, user=user, manage=True)
    else:
        if str(session.user_id) != str(user.id) and user.role != "admin":
            raise HTTPException(status_code=403, detail="无权导出该互动课堂")
        await _require_session_access(db, session=session, user=user, manage=False)

    if session.status != "ready" or not isinstance(session.scenes_json, list) or not session.scenes_json:
        raise HTTPException(status_code=409, detail="课堂尚未就绪，请先生成后再导出")

    try:
        data, filename = build_classroom_pptx_bytes(
            title=session.title or "互动课堂",
            subject=session.subject,
            scenes=list(session.scenes_json),
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc
    except Exception as exc:
        logger.exception("PPTX 导出失败 session=%s", session_id)
        raise HTTPException(status_code=500, detail=f"导出失败：{exc}") from exc

    from urllib.parse import quote

    ascii_name = "classroom.pptx"
    disposition = f"attachment; filename=\"{ascii_name}\"; filename*=UTF-8''{quote(filename)}"
    return Response(
        content=data,
        media_type="application/vnd.openxmlformats-officedocument.presentationml.presentation",
        headers={
            "Content-Disposition": disposition,
            "Cache-Control": "no-store",
            "X-Content-Type-Options": "nosniff",
        },
    )


async def _require_teacher_export_access(
    db: AsyncSession,
    *,
    session: ClassroomSession,
    user: User,
) -> None:
    """导出/导入：仅教师；课程课堂须可管理；概念课堂须本人。"""
    if not _is_teacher(user):
        raise HTTPException(status_code=403, detail="仅教师可导出或导入课堂包")
    if session.source_type == "course_concept":
        await _require_session_access(db, session=session, user=user, manage=True)
    else:
        if str(session.user_id) != str(user.id) and user.role != "admin":
            raise HTTPException(status_code=403, detail="无权操作该互动课堂")
        await _require_session_access(db, session=session, user=user, manage=False)


@router.get("/sessions/{session_id}/export-zip")
async def export_session_zip(
    session_id: UUID,
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    """教师专属：导出互动课堂 ZIP（可再导入）。学生禁止下载。"""
    user = await _get_user(db, user_id)
    session = await classroom_svc.get_session_by_id(db, session_id=session_id)
    if not session:
        raise HTTPException(status_code=404, detail="课堂不存在")
    await _require_teacher_export_access(db, session=session, user=user)

    if session.status != "ready" or not isinstance(session.scenes_json, list) or not session.scenes_json:
        raise HTTPException(status_code=409, detail="课堂尚未就绪，请先生成后再导出")

    try:
        data, filename = build_classroom_zip_bytes(
            title=session.title or "互动课堂",
            subject=session.subject,
            source_type=session.source_type,
            source_scope_key=session.source_scope_key,
            outline=session.outline_json if isinstance(session.outline_json, dict) else {},
            scenes=list(session.scenes_json),
            seed=session.seed_json if isinstance(session.seed_json, dict) else {},
            session_id=str(session.id),
        )
    except ValueError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    except Exception as exc:
        logger.exception("课堂 ZIP 导出失败 session=%s", session_id)
        raise HTTPException(status_code=500, detail=f"导出失败：{exc}") from exc

    from urllib.parse import quote

    ascii_name = "classroom.stuai-classroom.zip"
    disposition = f"attachment; filename=\"{ascii_name}\"; filename*=UTF-8''{quote(filename)}"
    return Response(
        content=data,
        media_type="application/zip",
        headers={
            "Content-Disposition": disposition,
            "Cache-Control": "no-store",
            "X-Content-Type-Options": "nosniff",
        },
    )


@router.post("/sessions/{session_id}/import-zip", response_model=ClassroomSessionResponse)
async def import_session_zip(
    session_id: UUID,
    file: UploadFile = File(..., description="StuAI 课堂 ZIP（.stuai-classroom.zip）"),
    db: AsyncSession = Depends(get_db),
    user_id: UUID = Depends(get_current_user_id),
):
    """教师专属：将课堂 ZIP 回灌到指定会话（覆盖 outline/scenes，不调 LLM）。"""
    user = await _get_user(db, user_id)
    session = await classroom_svc.get_session_by_id(db, session_id=session_id)
    if not session:
        raise HTTPException(status_code=404, detail="课堂不存在")
    await _require_teacher_export_access(db, session=session, user=user)

    if session.status == "generating":
        raise HTTPException(status_code=409, detail="课堂正在生成中，请稍后再导入")

    raw = await file.read()
    if not raw:
        raise HTTPException(status_code=400, detail="上传文件为空")
    if len(raw) > 20 * 1024 * 1024:
        raise HTTPException(status_code=400, detail="课堂包过大（上限 20MB）")

    try:
        parsed = parse_classroom_zip_bytes(raw)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    scenes = parsed["scenes"]
    outline = parsed["outline"]
    seed_in = parsed["seed"]
    manifest = parsed["manifest"]

    # 保留本会话 scope/身份；只合并可复用的 seed 教学字段
    base_seed = session.seed_json if isinstance(session.seed_json, dict) else {}
    merged_seed = dict(base_seed)
    for key in (
        "description",
        "chapter_title",
        "study_suggestion",
        "key_points",
        "markmap_markdown",
        "textbook_excerpt",
        "article_content",
        "concept_map_summary",
    ):
        if key in seed_in and seed_in[key] not in (None, "", []):
            merged_seed[key] = seed_in[key]

    title = str(manifest.get("title") or session.title or "互动课堂").strip()[:255]
    subject = manifest.get("subject")
    if subject is not None:
        subject = str(subject).strip()[:64] or session.subject

    session.title = title
    if subject:
        session.subject = subject
    session.outline_json = outline
    session.scenes_json = scenes
    session.seed_json = merged_seed
    session.status = "ready"
    session.error_message = None
    await db.commit()
    await db.refresh(session)
    return _to_response(session)

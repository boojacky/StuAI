"""Course-scoped knowledge graph grounded on uploaded textbook text.

Mirrors the KG pipeline idea (structure → entities → relations) but stays inside
StuAI: DeepSeek extraction + Postgres JSON snapshot, no Neo4j dependency.
"""

from __future__ import annotations

import asyncio
import logging
import re
from typing import Any, Dict, List, Optional, Sequence, Tuple

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.base import utcnow_naive
from app.models.course import Course, CourseChapter
from app.services.course_generation_service import (
    PRIMARY_MATH_CHAPTER_FOCI,
    _create_course_llm,
    excerpt_for_chapter,
    is_thin_or_seed_source,
    lookup_primary_math_concept_card,
    resolve_chapter_foci,
)
from app.services.llm_json_utils import parse_llm_json

logger = logging.getLogger(__name__)

KG_VERSION = 1
MAX_GRAPH_SOURCE_CHARS = 22000
MAX_NODE_EXCERPT_CHARS = 420
MAX_CONCEPTS_PER_CHAPTER = 6


def _slug(value: str, fallback: str = "node") -> str:
    cleaned = re.sub(r"\s+", "-", (value or "").strip().lower())
    cleaned = re.sub(r"[^a-z0-9\u4e00-\u9fff\-]+", "", cleaned)
    return (cleaned[:48] or fallback)


def _course_source_text(course: Course) -> str:
    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    return str(layout.get("source_text") or "").strip()


def _clip(text: str, limit: int) -> str:
    value = re.sub(r"\s+", " ", (text or "").strip())
    if len(value) <= limit:
        return value
    return value[: max(0, limit - 1)].rstrip() + "…"


def _is_messy_text(value: str) -> bool:
    """Detect OCR dumps / mashed exercises that should not be shown as summary."""
    text = (value or "").strip()
    if not text:
        return False
    if any(
        marker in text
        for marker in (
            "教材要点：",
            "教材要点:",
            "计算下面各题",
            "可先对照教材片段",
        )
    ):
        return True
    if re.match(r"^[，,。．、\d]", text):
        return True
    expr_count = len(re.findall(r"\d+\.?\d*\s*[x×*]\s*\d+", text, flags=re.I))
    if expr_count >= 2:
        return True
    if re.search(r"[x×*]\s*\d+\s*[x×*]\s*\d+", text, flags=re.I):
        return True
    if re.search(r"[÷/]\s*\d{2,}", text) and expr_count >= 1:
        return True
    digits = sum(ch.isdigit() for ch in text)
    if len(text) > 48 and digits / len(text) > 0.2:
        return True
    return False


_DECIMAL_FOREIGN_MARKERS = (
    "小数位数",
    "积的近似",
    "因数与积",
    "补足位数",
    "点小数点",
    "先填出课本的单价",
    "计算总价",
    "四舍五入",
)
_EQUATION_MARKERS = ("方程", "未知数", "等式", "解方程", "用字母")


def _is_off_topic_content(point: str, chapter_title: str, text: str) -> bool:
    """Detect when extracted copy clearly belongs to another chapter/topic."""
    value = (text or "").strip()
    if not value:
        return False
    scope = f"{point}{chapter_title}"
    if any(k in scope for k in _EQUATION_MARKERS) or "简易方程" in scope or "字母表示" in scope:
        has_foreign = any(m in value for m in _DECIMAL_FOREIGN_MARKERS)
        has_local = any(m in value for m in _EQUATION_MARKERS)
        if has_foreign and not has_local:
            return True
    if any(k in scope for k in ("小数乘", "积的", "小数除")):
        if any(m in value for m in ("方程", "未知数", "解方程")) and not any(
            m in value for m in ("小数", "积", "商", "因数")
        ):
            return True
    return False


def _needs_summary_rewrite(summary: str, *, point: str = "", chapter_title: str = "") -> bool:
    value = (summary or "").strip()
    if len(value) < 36:
        return True
    if _is_messy_text(value):
        return True
    if _is_off_topic_content(point, chapter_title, value):
        return True
    markers = (
        "核心知识点，内容依据教材原文提炼",
        "中的教材知识点",
        "内容依据教材原文提炼",
        "提炼自教材",
        "重要小节，需掌握相关定义",
        "先填出课本的单价",
        "观察例3和上面各题",
    )
    return any(marker in value for marker in markers)


def _needs_suggestion_rewrite(suggestion: str, *, point: str = "", chapter_title: str = "") -> bool:
    value = (suggestion or "").strip()
    if len(value) < 28:
        return True
    if _is_messy_text(value):
        return True
    if _is_off_topic_content(point, chapter_title, value):
        return True
    markers = (
        "弄清适用条件后再练习",
        "理解后再练习",
        "先预览教材对应章节",
        "可先对照教材片段",
        "标出定义/法则关键词",
    )
    return any(marker in value for marker in markers)


def _needs_key_points_rewrite(key_points: Any, *, point: str = "", chapter_title: str = "") -> bool:
    if not isinstance(key_points, list) or not key_points:
        return True
    cleaned = [str(p).strip() for p in key_points if str(p).strip()]
    if not cleaned:
        return True
    if len(cleaned) == 1 and len(cleaned[0]) <= 12:
        return True
    if any(_is_messy_text(p) for p in cleaned):
        return True
    joined = "；".join(cleaned)
    if _is_off_topic_content(point, chapter_title, joined):
        return True
    # 摘要句被整段塞进法则列表时，通常会重复出现单价/小数点等无关碎片
    if any(m in joined for m in ("先填出课本的单价", "观察例3和上面各题", "62+27+10")):
        return True
    return False


def _point_tokens(point: str) -> List[str]:
    tokens = [t for t in re.split(r"[\s，,、:：\-—]+", point or "") if len(t) >= 2]
    # 补常见词根，帮助「列方程解决实际问题」匹配含「方程」的句子
    extras: List[str] = []
    for token in tokens:
        if "方程" in token:
            extras.append("方程")
        if "小数" in token:
            extras.append("小数")
        if "字母" in token:
            extras.append("字母")
    return list(dict.fromkeys(tokens + extras))


def _extract_rule_sentences(excerpt: str, point: str) -> List[str]:
    """Only extract sentences near the point title; require topical overlap."""
    text = (excerpt or "").strip()
    if not text or not (point or "").strip():
        return []
    # 必须能定位到知识点标题，否则宁可不抽，避免串章
    if point not in text:
        tokens = _point_tokens(point)
        hit = next((tok for tok in tokens if tok in text), None)
        if not hit:
            return []
        pos = text.find(hit)
        text = text[max(0, pos - 40) : pos + 320]
    else:
        pos = text.find(point)
        text = text[max(0, pos - 40) : pos + 320]

    text = re.sub(r"\s+", " ", text)
    parts = re.split(r"[。！？；\n]", text)
    tokens = _point_tokens(point)
    rules: List[str] = []
    for part in parts:
        sentence = part.strip(" ，,、:：")
        if len(sentence) < 10 or len(sentence) > 72:
            continue
        if _is_messy_text(sentence):
            continue
        if _is_off_topic_content(point, "", sentence):
            continue
        # 句子需与知识点有交集，或含通用法则词且不离题
        topical = any(tok in sentence for tok in tokens)
        rule_like = any(k in sentence for k in ("定义", "性质", "步骤", "方法", "注意", "等于", "设", "检验", "移项"))
        if not (topical or rule_like):
            continue
        # 排除明显练习指令/对话句
        if any(bad in sentence for bad in ("你能发现", "计算下面", "先填出课本", "再买一盒")):
            continue
        rules.append(sentence)
        if len(rules) >= 5:
            break
    return rules


def _build_concept_payload(point: str, chapter_title: str, excerpt: str = "") -> Dict[str, Any]:
    card = lookup_primary_math_concept_card(point)
    if card:
        key_points = [str(p).strip() for p in (card.get("key_points") or []) if str(p).strip()]
        return {
            "summary": str(card.get("summary") or "").strip(),
            "study_suggestion": str(card.get("study_suggestion") or "").strip(),
            "key_points": key_points,
            # 详情展示用法则列表，不再塞 OCR 碎片
            "textbook_excerpt": "",
        }

    rules = _extract_rule_sentences(excerpt, point)
    # 摘要只做定位+概括，不把法则原文再粘一遍（避免与核心法则重复）
    summary = (
        f"「{point}」属于「{chapter_title}」。抓住定义、关键步骤与典型例题中的等量/运算关系，"
        "先理解法则再动手练习。"
    )
    if rules:
        return {
            "summary": summary,
            "study_suggestion": (
                f"① 精读教材「{chapter_title}」中「{point}」例题，标出关键词；"
                f"② 对照下列法则独立完成 2–3 道同类题并检验；"
                f"③ 整理错题中的易错步骤后再进入本章练习。"
            ),
            "key_points": rules[:5],
            "textbook_excerpt": "",
        }

    return {
        "summary": summary,
        "study_suggestion": (
            f"① 先读教材「{chapter_title}」中「{point}」的定义与例题；"
            f"② 用自己的话写出 2–3 条步骤或注意点；"
            f"③ 完成同类练习并对照解答订正。"
        ),
        "key_points": [
            f"理解「{point}」的定义与适用条件",
            "跟做教材例题，分清每一步在做什么",
            "独立练习后回看易错步骤",
        ],
        "textbook_excerpt": "",
    }


def _build_chapter_suggestion(chapter_title: str, foci: List[str]) -> str:
    focus_text = "、".join(foci[:4]) if foci else "本章核心概念"
    if "小数乘法" in chapter_title:
        return (
            "① 先掌握「积的小数位数 = 因数小数位数之和」；"
            "② 专练小数点定位、末尾去 0、位数不够补 0；"
            f"③ 再按「{focus_text}」逐个过关并完成本章练习。"
        )
    return (
        f"① 先通读教材「{chapter_title}」对应小节，建立整体框架；"
        f"② 按「{focus_text}」逐个攻克定义与例题；"
        f"③ 完成本章练习并针对错题回看教材原文。"
    )


def _node_id(kind: str, *parts: str) -> str:
    raw = "-".join(_slug(part, "x") for part in parts if part)
    return f"{kind}-{raw}"[:96]


def build_fallback_course_knowledge_graph(
    course: Course,
    chapters: Sequence[CourseChapter],
    *,
    source_text: str,
) -> Dict[str, Any]:
    """Deterministic graph from textbook-derived chapters + key points."""
    nodes: List[Dict[str, Any]] = []
    edges: List[Dict[str, Any]] = []
    thin = is_thin_or_seed_source(source_text)
    grounded = bool(source_text.strip()) and not thin

    sorted_chapters = sorted(chapters, key=lambda c: (int(c.order_index or 0), str(c.created_at or "")))
    prev_chapter_node_id: Optional[str] = None

    course_root_id = _node_id("course", str(course.id)[:8], course.title or "course")
    nodes.append(
        {
            "id": course_root_id,
            "kind": "course",
            "title": course.title,
            "chapter_id": None,
            "chapter_code": None,
            "order_index": 0,
            "summary": (course.description or "").strip()
            or f"本课程知识图谱依据上传教材「{course.title}」生成。",
            "study_suggestion": "从中心课程节点展开到各章，再进入具体知识点学习。",
            "textbook_excerpt": _clip(source_text, MAX_NODE_EXCERPT_CHARS),
            "key_points": [],
            "grounded_on_textbook": grounded,
        }
    )

    for chapter in sorted_chapters:
        chapter_code = str(chapter.code or f"ch{chapter.order_index or 1}")
        chapter_node_id = _node_id("chapter", chapter_code, str(chapter.id)[:8])
        excerpt = excerpt_for_chapter(source_text, chapter.title or "") if source_text else ""
        foci = resolve_chapter_foci(chapter.title or "", chapter.key_points if isinstance(chapter.key_points, list) else [])
        summary = (chapter.summary or "").strip() or (
            f"本章围绕「{chapter.title}」展开，覆盖{'、'.join(foci[:5])}等教材小节，需掌握对应概念、方法与应用。"
            if foci
            else f"本章对应教材「{course.title}」中的「{chapter.title}」，建议结合原文精读与练习。"
        )
        suggestion = _build_chapter_suggestion(chapter.title or "", foci)
        nodes.append(
            {
                "id": chapter_node_id,
                "kind": "chapter",
                "title": chapter.title,
                "chapter_id": str(chapter.id),
                "chapter_code": chapter_code,
                "order_index": int(chapter.order_index or 0),
                "summary": summary,
                "study_suggestion": suggestion,
                "textbook_excerpt": _clip(excerpt, MAX_NODE_EXCERPT_CHARS),
                "key_points": foci[:MAX_CONCEPTS_PER_CHAPTER],
                "grounded_on_textbook": bool(excerpt.strip()) or grounded,
            }
        )
        edges.append(
            {
                "id": f"e-contains-{course_root_id}-{chapter_node_id}"[:120],
                "source": course_root_id,
                "target": chapter_node_id,
                "relation": "contains",
            }
        )

        if prev_chapter_node_id:
            edges.append(
                {
                    "id": f"e-precedes-{prev_chapter_node_id}-{chapter_node_id}"[:120],
                    "source": prev_chapter_node_id,
                    "target": chapter_node_id,
                    "relation": "precedes",
                }
            )
        prev_chapter_node_id = chapter_node_id

        for index, point in enumerate(foci[:MAX_CONCEPTS_PER_CHAPTER]):
            concept_id = _node_id("concept", chapter_code, point, str(index))
            payload = _build_concept_payload(point, chapter.title or "", excerpt)
            nodes.append(
                {
                    "id": concept_id,
                    "kind": "concept",
                    "title": point,
                    "chapter_id": str(chapter.id),
                    "chapter_code": chapter_code,
                    "order_index": int(chapter.order_index or 0) * 100 + index + 1,
                    "summary": payload["summary"],
                    "study_suggestion": payload["study_suggestion"],
                    "textbook_excerpt": payload["textbook_excerpt"],
                    "key_points": payload["key_points"],
                    "grounded_on_textbook": bool(excerpt.strip()) or grounded or bool(lookup_primary_math_concept_card(point)),
                }
            )
            edges.append(
                {
                    "id": f"e-contains-{chapter_node_id}-{concept_id}"[:120],
                    "source": chapter_node_id,
                    "target": concept_id,
                    "relation": "contains",
                }
            )

    return {
        "version": KG_VERSION,
        "grounded_on_textbook": grounded,
        "generation_source": "textbook-structure",
        "source_chars": len(source_text or ""),
        "generated_at": utcnow_naive().isoformat(),
        "nodes": nodes,
        "edges": edges,
    }


async def _llm_enrich_course_knowledge_graph(
    *,
    course: Course,
    chapters: Sequence[CourseChapter],
    source_text: str,
    base_graph: Dict[str, Any],
) -> Dict[str, Any]:
    if not settings.use_system_llm or not settings.deepseek_api_key:
        return base_graph
    if not source_text.strip() or is_thin_or_seed_source(source_text):
        return base_graph

    chapter_payload = []
    for chapter in sorted(chapters, key=lambda c: int(c.order_index or 0)):
        excerpt = excerpt_for_chapter(source_text, chapter.title or "", max_chars=1800)
        foci = resolve_chapter_foci(
            chapter.title or "",
            chapter.key_points if isinstance(chapter.key_points, list) else [],
        )
        chapter_payload.append(
            {
                "chapter_id": str(chapter.id),
                "chapter_code": chapter.code,
                "title": chapter.title,
                "existing_key_points": foci[:8],
                "textbook_excerpt": excerpt[:1800],
            }
        )

    messages = [
        {
            "role": "system",
            "content": (
                "你是教材知识图谱抽取助手。只能依据给定的教材原文摘录抽取章节与知识点及关系。"
                "禁止编造教材中未出现的概念。只返回 JSON，不要 markdown 围栏。"
            ),
        },
        {
            "role": "user",
            "content": (
                f"课程标题：{course.title}\n"
                "请根据每章 textbook_excerpt 抽取知识图谱。\n"
                + str(
                    {
                        "required_schema": {
                            "nodes": [
                                {
                                    "id": "concept-xxx",
                                    "kind": "concept|chapter",
                                    "title": "知识点或章节名",
                                    "chapter_code": "ch1",
                                    "summary": "2句提炼法则（禁止粘贴例题算式）",
                                    "study_suggestion": "①②③针对易错点；禁止粘贴原文碎片",
                                    "key_points": ["法则1", "法则2", "易错点"],
                                }
                            ],
                            "edges": [
                                {
                                    "source": "chapter-or-concept-id",
                                    "target": "concept-id",
                                    "relation": "contains|precedes|related_to|prerequisite",
                                }
                            ],
                        },
                        "chapters": chapter_payload,
                        "rules": [
                            "chapter 节点必须覆盖输入的每一章，title 用原章节名",
                            "concept 必须能在 textbook_excerpt 中找到依据",
                            "summary 至少两句，写清定义/算法要点，禁止套话，禁止粘贴算式与「计算下面各题」",
                            "key_points 3-5条短法则（每条一句），不要例题堆砌",
                            "study_suggestion 用①②③分步，点明易错点（如小数点位置、去末尾0、补0）",
                            "每章 concept 2-6 个",
                            "用 precedes 连接相邻章节，用 contains 只连接「章→知识点」",
                            "禁止知识点之间用 contains（知识点彼此是并列小节，不是从属）",
                            "例如「积的近似数」与「小数乘小数」同属「小数乘法」，不得互相 contains",
                            "教材中出现的并列小节都要建成 concept，如「整数乘法运算律推广到小数」",
                        ],
                    }
                )
            ),
        },
    ]

    try:
        service = _create_course_llm(timeout=120, max_tokens=4096, temperature=0.2)
        raw, _ = await service.raw_completion(
            messages,
            temperature=0.2,
            max_tokens=4096,
            timeout_override=120,
            use_json_mode=True,
        )
        data = parse_llm_json(raw)
    except Exception as exc:
        logger.warning("[CourseKG] LLM enrich failed: %s", exc)
        return base_graph

    return _merge_llm_graph(base_graph, data, course=course, chapters=chapters, source_text=source_text)


def _merge_llm_graph(
    base: Dict[str, Any],
    llm_data: Dict[str, Any],
    *,
    course: Course,
    chapters: Sequence[CourseChapter],
    source_text: str,
) -> Dict[str, Any]:
    by_code = {str(c.code): c for c in chapters}
    chapter_nodes = {n["id"]: n for n in base.get("nodes", []) if n.get("kind") == "chapter"}
    code_to_chapter_node = {n.get("chapter_code"): n for n in chapter_nodes.values()}

    nodes: Dict[str, Dict[str, Any]] = {n["id"]: dict(n) for n in base.get("nodes", [])}
    edges: List[Dict[str, Any]] = list(base.get("edges") or [])
    edge_keys = {(e.get("source"), e.get("target"), e.get("relation")) for e in edges}

    llm_nodes = llm_data.get("nodes") if isinstance(llm_data.get("nodes"), list) else []
    for raw in llm_nodes:
        if not isinstance(raw, dict):
            continue
        title = str(raw.get("title") or "").strip()
        if not title:
            continue
        kind = str(raw.get("kind") or "concept").strip().lower()
        if kind not in {"chapter", "concept"}:
            kind = "concept"
        chapter_code = str(raw.get("chapter_code") or "").strip()
        chapter = by_code.get(chapter_code)
        if kind == "chapter":
            existing = code_to_chapter_node.get(chapter_code)
            if not existing:
                continue
            node = nodes[existing["id"]]
            if raw.get("summary"):
                node["summary"] = str(raw["summary"]).strip()[:600]
            if raw.get("study_suggestion"):
                node["study_suggestion"] = str(raw["study_suggestion"]).strip()[:600]
            node["generation_source"] = "deepseek+textbook"
            continue

        if not chapter:
            # attach to first chapter if missing
            chapter = chapters[0] if chapters else None
            chapter_code = str(chapter.code) if chapter else "ch1"
        if not chapter:
            continue

        concept_id = _node_id("concept", chapter_code, title)
        excerpt = excerpt_for_chapter(source_text, chapter.title or "")
        if title and excerpt and title not in excerpt:
            # soft check: require at least one character overlap token from title in excerpt
            tokens = [t for t in re.split(r"[\s，,、:：\-—]+", title) if len(t) >= 2]
            if tokens and not any(tok in excerpt for tok in tokens[:3]):
                continue

        payload = _build_concept_payload(title, chapter.title or "", excerpt)
        llm_summary = str(raw.get("summary") or "").strip()
        llm_suggestion = str(raw.get("study_suggestion") or "").strip()
        llm_points = raw.get("key_points") if isinstance(raw.get("key_points"), list) else []
        llm_points_clean = [str(p).strip() for p in llm_points if str(p).strip() and not _is_messy_text(str(p))]
        parent = code_to_chapter_node.get(chapter_code)
        nodes[concept_id] = {
            "id": concept_id,
            "kind": "concept",
            "title": title[:80],
            "chapter_id": str(chapter.id),
            "chapter_code": chapter_code,
            "order_index": int(chapter.order_index or 0) * 100 + len(nodes),
            "summary": (
                llm_summary
                if llm_summary
                and not _needs_summary_rewrite(llm_summary, point=title, chapter_title=chapter.title or "")
                else payload["summary"]
            )[:600],
            "study_suggestion": (
                llm_suggestion
                if llm_suggestion
                and not _needs_suggestion_rewrite(
                    llm_suggestion, point=title, chapter_title=chapter.title or ""
                )
                else payload["study_suggestion"]
            )[:600],
            "textbook_excerpt": "",
            "key_points": (
                llm_points_clean[:5]
                if len(llm_points_clean) >= 2
                and not _needs_key_points_rewrite(
                    llm_points_clean, point=title, chapter_title=chapter.title or ""
                )
                else payload["key_points"]
            ),
            "grounded_on_textbook": True,
            "generation_source": "deepseek+textbook",
        }
        if parent:
            key = (parent["id"], concept_id, "contains")
            if key not in edge_keys:
                edges.append(
                    {
                        "id": f"e-contains-{parent['id']}-{concept_id}"[:120],
                        "source": parent["id"],
                        "target": concept_id,
                        "relation": "contains",
                    }
                )
                edge_keys.add(key)

    llm_edges = llm_data.get("edges") if isinstance(llm_data.get("edges"), list) else []
    valid_ids = set(nodes.keys())
    kind_by_id = {nid: str(n.get("kind") or "") for nid, n in nodes.items()}
    for raw in llm_edges:
        if not isinstance(raw, dict):
            continue
        source = str(raw.get("source") or "").strip()
        target = str(raw.get("target") or "").strip()
        relation = str(raw.get("relation") or "related_to").strip() or "related_to"
        if source not in valid_ids or target not in valid_ids or source == target:
            continue
        # contains 只允许 课程→章 / 章→知识点，禁止知识点互相从属
        if relation == "contains":
            sk = kind_by_id.get(source)
            tk = kind_by_id.get(target)
            ok = (sk == "course" and tk == "chapter") or (sk == "chapter" and tk == "concept")
            if not ok:
                continue
        key = (source, target, relation)
        if key in edge_keys:
            continue
        edges.append(
            {
                "id": f"e-{relation}-{source}-{target}"[:120],
                "source": source,
                "target": target,
                "relation": relation[:32],
            }
        )
        edge_keys.add(key)

    return sanitize_course_knowledge_graph(
        {
            "version": KG_VERSION,
            "grounded_on_textbook": True,
            "generation_source": "deepseek+textbook",
            "source_chars": len(source_text or ""),
            "generated_at": utcnow_naive().isoformat(),
            "nodes": list(nodes.values()),
            "edges": edges,
        },
        course=course,
        chapters=chapters,
        source_text=source_text,
    )


def sanitize_course_knowledge_graph(
    graph: Dict[str, Any],
    *,
    course: Course,
    chapters: Sequence[CourseChapter] | None = None,
    source_text: str = "",
) -> Dict[str, Any]:
    """Fix invalid concept→concept contains edges and backfill textbook foci."""
    nodes = [dict(n) for n in (graph.get("nodes") if isinstance(graph.get("nodes"), list) else []) if isinstance(n, dict)]
    edges = [dict(e) for e in (graph.get("edges") if isinstance(graph.get("edges"), list) else []) if isinstance(e, dict)]
    kind_by_id = {str(n.get("id")): str(n.get("kind") or "") for n in nodes}

    cleaned_edges: List[Dict[str, Any]] = []
    edge_keys: set[tuple[str, str, str]] = set()
    for edge in edges:
        source = str(edge.get("source") or "")
        target = str(edge.get("target") or "")
        relation = str(edge.get("relation") or "related_to")
        if not source or not target or source == target:
            continue
        if relation == "contains":
            sk = kind_by_id.get(source)
            tk = kind_by_id.get(target)
            if not ((sk == "course" and tk == "chapter") or (sk == "chapter" and tk == "concept")):
                continue
        key = (source, target, relation)
        if key in edge_keys:
            continue
        edge_keys.add(key)
        cleaned_edges.append({**edge, "source": source, "target": target, "relation": relation})

    chapter_nodes = [n for n in nodes if n.get("kind") == "chapter"]
    chapter_models = list(chapters or [])
    by_code = {str(c.code): c for c in chapter_models}
    by_id = {str(c.id): c for c in chapter_models}

    for chapter_node in chapter_nodes:
        chapter_code = str(chapter_node.get("chapter_code") or "")
        chapter_title = str(chapter_node.get("title") or "")
        chapter_model = by_code.get(chapter_code) or by_id.get(str(chapter_node.get("chapter_id") or ""))
        stored_points = []
        if chapter_model and isinstance(chapter_model.key_points, list):
            stored_points = chapter_model.key_points
        # Prefer textbook chapter foci catalog for primary math chapters
        foci: List[str] = []
        for needle, points in PRIMARY_MATH_CHAPTER_FOCI.items():
            if needle in chapter_title:
                foci = list(points)
                break
        if not foci:
            foci = resolve_chapter_foci(chapter_title, stored_points)

        existing_titles = {
            str(n.get("title") or "").strip()
            for n in nodes
            if n.get("kind") == "concept"
            and (
                str(n.get("chapter_id") or "") == str(chapter_node.get("chapter_id") or "")
                or str(n.get("chapter_code") or "") == chapter_code
            )
        }

        for index, point in enumerate(foci):
            title = str(point).strip()
            if not title or title in existing_titles:
                continue
            concept_id = _node_id("concept", chapter_code or chapter_node.get("id", "ch"), title, str(index))
            if any(str(n.get("id")) == concept_id for n in nodes):
                continue
            excerpt = ""
            if source_text:
                excerpt = excerpt_for_chapter(source_text, chapter_title)
            payload = _build_concept_payload(title, chapter_title, excerpt)
            nodes.append(
                {
                    "id": concept_id,
                    "kind": "concept",
                    "title": title[:80],
                    "chapter_id": chapter_node.get("chapter_id"),
                    "chapter_code": chapter_code or None,
                    "order_index": int(chapter_node.get("order_index") or 0) * 100 + index + 1,
                    "summary": payload["summary"],
                    "study_suggestion": payload["study_suggestion"],
                    "textbook_excerpt": payload["textbook_excerpt"],
                    "key_points": payload["key_points"],
                    "grounded_on_textbook": True,
                    "generation_source": "textbook-foci-backfill",
                }
            )
            existing_titles.add(title)
            kind_by_id[concept_id] = "concept"
            parent_id = str(chapter_node.get("id"))
            key = (parent_id, concept_id, "contains")
            if key not in edge_keys:
                cleaned_edges.append(
                    {
                        "id": f"e-contains-{parent_id}-{concept_id}"[:120],
                        "source": parent_id,
                        "target": concept_id,
                        "relation": "contains",
                    }
                )
                edge_keys.add(key)

        # Enrich empty/template/messy copy on existing chapter + concept nodes
        chapter_excerpt = ""
        if source_text:
            chapter_excerpt = excerpt_for_chapter(source_text, chapter_title)
        if _needs_summary_rewrite(
            str(chapter_node.get("summary") or ""), point=chapter_title, chapter_title=chapter_title
        ):
            chapter_node["summary"] = (
                (chapter_model.summary if chapter_model and (chapter_model.summary or "").strip() else "")
                or (
                    f"本章围绕「{chapter_title}」展开，覆盖{'、'.join(foci[:5])}等小节；"
                    "重点掌握各知识点的定义、算法步骤与易错点。"
                    if foci
                    else f"本章对应教材「{course.title}」中的「{chapter_title}」，建议先抓法则再练习。"
                )
            )
        if _needs_suggestion_rewrite(
            str(chapter_node.get("study_suggestion") or ""),
            point=chapter_title,
            chapter_title=chapter_title,
        ):
            chapter_node["study_suggestion"] = _build_chapter_suggestion(chapter_title, foci)
        if _is_messy_text(str(chapter_node.get("textbook_excerpt") or "")) or _is_off_topic_content(
            chapter_title, chapter_title, str(chapter_node.get("textbook_excerpt") or "")
        ):
            chapter_node["textbook_excerpt"] = ""
        if (
            _needs_key_points_rewrite(
                chapter_node.get("key_points"), point=chapter_title, chapter_title=chapter_title
            )
            and foci
        ):
            chapter_node["key_points"] = foci[:MAX_CONCEPTS_PER_CHAPTER]

        for node in nodes:
            if node.get("kind") != "concept":
                continue
            same_chapter = str(node.get("chapter_id") or "") == str(chapter_node.get("chapter_id") or "") or str(
                node.get("chapter_code") or ""
            ) == chapter_code
            if not same_chapter:
                continue
            point = str(node.get("title") or "").strip()
            if not point:
                continue
            payload = _build_concept_payload(point, chapter_title, chapter_excerpt)
            if _needs_summary_rewrite(
                str(node.get("summary") or ""), point=point, chapter_title=chapter_title
            ):
                node["summary"] = payload["summary"]
            if _needs_suggestion_rewrite(
                str(node.get("study_suggestion") or ""), point=point, chapter_title=chapter_title
            ):
                node["study_suggestion"] = payload["study_suggestion"]
            if _needs_key_points_rewrite(
                node.get("key_points"), point=point, chapter_title=chapter_title
            ):
                node["key_points"] = payload["key_points"]
            # 有结构化法则或原文混乱时，不再展示 OCR 碎片
            if _is_messy_text(str(node.get("textbook_excerpt") or "")) or (
                isinstance(node.get("key_points"), list) and len(node.get("key_points") or []) >= 2
            ):
                node["textbook_excerpt"] = ""

    out = dict(graph)
    out["nodes"] = nodes
    out["edges"] = cleaned_edges
    return out


def _concept_needs_ai_card(node: Dict[str, Any], *, chapter_title: str = "") -> bool:
    if str(node.get("kind") or "") != "concept":
        return False
    point = str(node.get("title") or "").strip()
    source = str(node.get("generation_source") or "")
    summary = str(node.get("summary") or "")
    suggestion = str(node.get("study_suggestion") or "")
    key_points = node.get("key_points")
    content_bad = (
        _needs_summary_rewrite(summary, point=point, chapter_title=chapter_title)
        or _needs_suggestion_rewrite(suggestion, point=point, chapter_title=chapter_title)
        or _needs_key_points_rewrite(key_points, point=point, chapter_title=chapter_title)
    )
    # 已尝试/已生成过 AI 卡片：仅在内容仍差时重试，避免每次打开都打模型
    if source in {"deepseek+concept-cards", "concept-cards-attempted"}:
        return content_bad
    if content_bad:
        return True
    # 结构图/回填节点：尚未走过 AI 卡片阶段，补一轮生成
    return source in {"", "textbook-structure", "textbook-foci-backfill", "deepseek+textbook"}


def _graph_needs_ai_cards(graph: Dict[str, Any]) -> bool:
    nodes = graph.get("nodes") if isinstance(graph.get("nodes"), list) else []
    chapter_title_by_id = {
        str(n.get("chapter_id") or ""): str(n.get("title") or "")
        for n in nodes
        if isinstance(n, dict) and n.get("kind") == "chapter"
    }
    chapter_title_by_code = {
        str(n.get("chapter_code") or ""): str(n.get("title") or "")
        for n in nodes
        if isinstance(n, dict) and n.get("kind") == "chapter"
    }
    for node in nodes:
        if not isinstance(node, dict) or node.get("kind") != "concept":
            continue
        chapter_title = chapter_title_by_id.get(str(node.get("chapter_id") or "")) or chapter_title_by_code.get(
            str(node.get("chapter_code") or ""), ""
        )
        if _concept_needs_ai_card(node, chapter_title=chapter_title):
            return True
    return False


def _apply_ai_concept_card(
    node: Dict[str, Any],
    raw: Dict[str, Any],
    *,
    chapter_title: str,
) -> bool:
    """Apply one AI card onto node. Returns True if applied."""
    point = str(node.get("title") or "").strip()
    summary = str(raw.get("summary") or "").strip()
    suggestion = str(raw.get("study_suggestion") or "").strip()
    raw_points = raw.get("key_points") if isinstance(raw.get("key_points"), list) else []
    key_points = [str(p).strip() for p in raw_points if str(p).strip() and not _is_messy_text(str(p))]
    key_points = [p for p in key_points if not _is_off_topic_content(point, chapter_title, p)][:5]

    if _needs_summary_rewrite(summary, point=point, chapter_title=chapter_title):
        summary = ""
    if _needs_suggestion_rewrite(suggestion, point=point, chapter_title=chapter_title):
        suggestion = ""
    if _needs_key_points_rewrite(key_points, point=point, chapter_title=chapter_title):
        key_points = []

    if not summary and not suggestion and not key_points:
        return False

    if summary:
        node["summary"] = summary[:600]
    if suggestion:
        node["study_suggestion"] = suggestion[:600]
    if key_points:
        node["key_points"] = key_points
    node["textbook_excerpt"] = ""
    node["grounded_on_textbook"] = True
    node["generation_source"] = "deepseek+concept-cards"
    return True


async def _llm_fill_concept_cards_for_chapter(
    *,
    course: Course,
    chapter: CourseChapter,
    concepts: List[Dict[str, Any]],
    excerpt: str,
) -> List[Dict[str, Any]]:
    if not concepts:
        return []
    payload = {
        "course_title": course.title,
        "chapter_title": chapter.title,
        "textbook_excerpt": (excerpt or "")[:2200],
        "concepts": [{"id": c.get("id"), "title": c.get("title")} for c in concepts],
        "required_schema": {
            "cards": [
                {
                    "id": "concept-id",
                    "title": "知识点名",
                    "summary": "2句：归属章节 + 核心定义/算法（勿与 key_points 逐句重复）",
                    "key_points": ["法则1", "法则2", "易错点"],
                    "study_suggestion": "①②③针对本知识点易错点",
                }
            ]
        },
        "rules": [
            "必须为每个输入 concept 输出一张卡片，title/id 保持一致",
            "内容必须紧扣该 concept 标题主题，严禁串章（如方程写成小数乘法）",
            "summary 两句提炼，不要粘贴例题算式或练习指令",
            "key_points 3-5 条短法则，每条一句，不要与 summary 重复粘贴",
            "study_suggestion 用①②③，具体可执行",
            "摘录不足时，可依据小学数学课标常识补全该知识点，但仍不得写其他章节内容",
            "禁止出现：计算下面各题、你能发现什么、先填出课本的单价、62+27+10",
        ],
    }
    messages = [
        {
            "role": "system",
            "content": (
                "你是小学/初中数学教研助手，负责把教材知识点整理成学习卡片。"
                "只返回 JSON，不要 markdown 围栏。"
            ),
        },
        {
            "role": "user",
            "content": f"请为下列知识点生成学习卡片：\n{payload}",
        },
    ]
    service = _create_course_llm(timeout=90, max_tokens=3000, temperature=0.2)
    raw, _ = await service.raw_completion(
        messages,
        temperature=0.2,
        max_tokens=3000,
        timeout_override=90,
        use_json_mode=True,
    )
    data = parse_llm_json(raw)
    cards = data.get("cards") if isinstance(data.get("cards"), list) else []
    if not cards and isinstance(data.get("nodes"), list):
        cards = data.get("nodes")
    return [c for c in cards if isinstance(c, dict)]


async def _llm_fill_concept_cards(
    *,
    course: Course,
    chapters: Sequence[CourseChapter],
    source_text: str,
    base_graph: Dict[str, Any],
    force_all: bool = False,
) -> Dict[str, Any]:
    """Use DeepSeek to generate summary / key_points / study_suggestion for concept nodes."""
    if not settings.use_system_llm or not settings.deepseek_api_key:
        return base_graph

    graph = dict(base_graph)
    nodes = [dict(n) for n in (graph.get("nodes") if isinstance(graph.get("nodes"), list) else []) if isinstance(n, dict)]
    by_id = {str(n.get("id")): n for n in nodes}
    jobs: List[Tuple[CourseChapter, List[Dict[str, Any]], str]] = []
    for chapter in sorted(chapters, key=lambda c: int(c.order_index or 0)):
        chapter_concepts = [
            n
            for n in nodes
            if n.get("kind") == "concept"
            and (
                str(n.get("chapter_id") or "") == str(chapter.id)
                or str(n.get("chapter_code") or "") == str(chapter.code)
            )
        ]
        if not chapter_concepts:
            continue
        targets = (
            chapter_concepts
            if force_all
            else [n for n in chapter_concepts if _concept_needs_ai_card(n, chapter_title=chapter.title or "")]
        )
        if not targets:
            continue
        excerpt = excerpt_for_chapter(source_text, chapter.title or "", max_chars=2200) if source_text else ""
        jobs.append((chapter, targets, excerpt))

    if not jobs:
        return base_graph

    sem = asyncio.Semaphore(3)

    async def _run_one(
        chapter: CourseChapter, targets: List[Dict[str, Any]], excerpt: str
    ) -> Tuple[CourseChapter, List[Dict[str, Any]], List[Dict[str, Any]]]:
        async with sem:
            try:
                cards = await _llm_fill_concept_cards_for_chapter(
                    course=course,
                    chapter=chapter,
                    concepts=targets,
                    excerpt=excerpt,
                )
                return chapter, targets, cards
            except Exception as exc:
                logger.warning("[CourseKG] AI concept cards failed for %s: %s", chapter.title, exc)
                return chapter, targets, []

    results = await asyncio.gather(*[_run_one(ch, targets, excerpt) for ch, targets, excerpt in jobs])
    filled_any = False
    touched = False
    for chapter, targets, cards in results:
        by_title = {str(c.get("title") or "").strip(): c for c in cards}
        by_card_id = {str(c.get("id") or "").strip(): c for c in cards}
        for node in targets:
            live = by_id.get(str(node.get("id") or ""))
            if not live:
                continue
            raw = by_card_id.get(str(node.get("id") or "")) or by_title.get(str(node.get("title") or "").strip())
            if raw and _apply_ai_concept_card(live, raw, chapter_title=chapter.title or ""):
                filled_any = True
                touched = True
            else:
                # 标记已尝试，避免失败后每次 GET 重复请求
                if str(live.get("generation_source") or "") != "deepseek+concept-cards":
                    live["generation_source"] = "concept-cards-attempted"
                    touched = True

    if touched:
        graph["nodes"] = list(by_id.values())
        if filled_any:
            graph["generation_source"] = "deepseek+concept-cards"
            graph["generated_at"] = utcnow_naive().isoformat()
    return graph


async def refresh_concept_cards_if_needed(
    db: AsyncSession,
    course: Course,
    chapters: Sequence[CourseChapter],
    graph: Dict[str, Any],
    *,
    source_text: str = "",
    force_all: bool = False,
) -> Dict[str, Any]:
    """Fill/repair concept cards via AI when current copy is thin or off-topic."""
    text = (source_text or _course_source_text(course))[:MAX_GRAPH_SOURCE_CHARS]
    if not force_all and not _graph_needs_ai_cards(graph):
        return graph
    if not settings.use_system_llm or not settings.deepseek_api_key:
        return graph

    filled = await _llm_fill_concept_cards(
        course=course,
        chapters=chapters,
        source_text=text,
        base_graph=graph,
        force_all=force_all,
    )
    filled = sanitize_course_knowledge_graph(
        filled,
        course=course,
        chapters=chapters,
        source_text=text,
    )
    prev_nodes = graph.get("nodes") if isinstance(graph.get("nodes"), list) else []
    new_nodes = filled.get("nodes") if isinstance(filled.get("nodes"), list) else []
    if new_nodes != prev_nodes:
        await persist_course_knowledge_graph(db, course, filled, status="ready")
    return filled


async def build_course_knowledge_graph(
    course: Course,
    chapters: Sequence[CourseChapter],
    *,
    use_llm: bool = True,
) -> Dict[str, Any]:
    source_text = _course_source_text(course)[:MAX_GRAPH_SOURCE_CHARS]
    graph = build_fallback_course_knowledge_graph(course, chapters, source_text=source_text)
    if use_llm:
        graph = await _llm_enrich_course_knowledge_graph(
            course=course,
            chapters=chapters,
            source_text=source_text,
            base_graph=graph,
        )
        # 第二阶段：专门让 AI 生成摘要/核心法则/学习建议（不依赖手写卡片）
        graph = await _llm_fill_concept_cards(
            course=course,
            chapters=chapters,
            source_text=source_text,
            base_graph=graph,
            force_all=True,
        )
    return sanitize_course_knowledge_graph(
        graph,
        course=course,
        chapters=chapters,
        source_text=source_text,
    )


def get_stored_course_knowledge_graph(course: Course) -> Optional[Dict[str, Any]]:
    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    graph = layout.get("knowledge_graph")
    if isinstance(graph, dict) and isinstance(graph.get("nodes"), list):
        return graph
    return None


async def persist_course_knowledge_graph(
    db: AsyncSession,
    course: Course,
    graph: Dict[str, Any],
    *,
    status: str = "ready",
) -> Course:
    layout = dict(course.ai_layout) if isinstance(course.ai_layout, dict) else {}
    layout["knowledge_graph"] = graph
    course.ai_layout = layout
    course.knowledge_graph_status = status
    course.updated_at = utcnow_naive()
    await db.commit()
    await db.refresh(course)
    return course


async def ensure_course_knowledge_graph(
    db: AsyncSession,
    course: Course,
    chapters: Sequence[CourseChapter],
    *,
    force: bool = False,
    use_llm: bool = True,
) -> Dict[str, Any]:
    existing = get_stored_course_knowledge_graph(course)
    if existing and not force and course.knowledge_graph_status == "ready":
        return existing

    course.knowledge_graph_status = "processing"
    await db.commit()

    try:
        graph = await build_course_knowledge_graph(course, chapters, use_llm=use_llm)
        await persist_course_knowledge_graph(db, course, graph, status="ready")
        return graph
    except Exception as exc:
        logger.exception("[CourseKG] build failed: %s", exc)
        # Keep a structural fallback if possible
        try:
            source_text = _course_source_text(course)
            graph = build_fallback_course_knowledge_graph(course, chapters, source_text=source_text)
            await persist_course_knowledge_graph(db, course, graph, status="ready")
            return graph
        except Exception:
            course.knowledge_graph_status = "failed"
            await db.commit()
            raise


def normalize_manual_knowledge_graph(
    payload: Dict[str, Any],
    *,
    course: Course,
    previous: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    """Normalize teacher-edited graph snapshot before persistence."""
    prev = previous if isinstance(previous, dict) else {}
    raw_nodes = payload.get("nodes") if isinstance(payload.get("nodes"), list) else []
    raw_edges = payload.get("edges") if isinstance(payload.get("edges"), list) else []

    nodes: List[Dict[str, Any]] = []
    seen_ids: set[str] = set()
    for index, raw in enumerate(raw_nodes):
        if not isinstance(raw, dict):
            continue
        title = str(raw.get("title") or "").strip()
        if not title:
            continue
        kind = str(raw.get("kind") or "concept").strip().lower()
        if kind not in {"course", "chapter", "concept"}:
            kind = "concept"
        node_id = str(raw.get("id") or "").strip() or _node_id(kind, title, str(index))
        if node_id in seen_ids:
            node_id = f"{node_id}-{index}"
        seen_ids.add(node_id)
        nodes.append(
            {
                "id": node_id[:96],
                "kind": kind,
                "title": title[:120],
                "chapter_id": (str(raw.get("chapter_id")).strip() if raw.get("chapter_id") else None),
                "chapter_code": (str(raw.get("chapter_code")).strip() if raw.get("chapter_code") else None),
                "order_index": int(raw.get("order_index") or index),
                "summary": str(raw.get("summary") or "")[:800],
                "study_suggestion": str(raw.get("study_suggestion") or "")[:800],
                "textbook_excerpt": str(raw.get("textbook_excerpt") or "")[:1200],
                "key_points": [
                    str(p).strip()
                    for p in (raw.get("key_points") if isinstance(raw.get("key_points"), list) else [])
                    if str(p).strip()
                ][:12],
                "grounded_on_textbook": bool(raw.get("grounded_on_textbook", True)),
                "generation_source": str(raw.get("generation_source") or "manual")[:64],
            }
        )

    valid_ids = {n["id"] for n in nodes}
    edges: List[Dict[str, Any]] = []
    edge_keys: set[tuple[str, str, str]] = set()
    for index, raw in enumerate(raw_edges):
        if not isinstance(raw, dict):
            continue
        source = str(raw.get("source") or "").strip()
        target = str(raw.get("target") or "").strip()
        relation = str(raw.get("relation") or "related_to").strip() or "related_to"
        if source not in valid_ids or target not in valid_ids or source == target:
            continue
        key = (source, target, relation)
        if key in edge_keys:
            continue
        edge_keys.add(key)
        edge_id = str(raw.get("id") or "").strip() or f"e-{relation}-{source}-{target}-{index}"
        edges.append(
            {
                "id": edge_id[:120],
                "source": source,
                "target": target,
                "relation": relation[:32],
            }
        )

    return {
        "version": KG_VERSION,
        "grounded_on_textbook": bool(prev.get("grounded_on_textbook", True)),
        "generation_source": "manual+textbook",
        "source_chars": int(prev.get("source_chars") or 0),
        "generated_at": utcnow_naive().isoformat(),
        "edited_at": utcnow_naive().isoformat(),
        "course_title": course.title,
        "nodes": nodes,
        "edges": edges,
    }
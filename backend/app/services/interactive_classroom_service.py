"""AI 互动课堂生成服务（大纲 → slide/diagram/simulation/quiz 场景）。"""
from __future__ import annotations

import asyncio
import json
import logging
import re
from typing import Any, Awaitable, Callable, Dict, List, Optional
from uuid import UUID

from openai import AsyncOpenAI
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.llm_limits import clamp_llm_output_tokens
from app.models.classroom_session import ClassroomSession
from app.services.llm_service import complete_disabling_thinking
from app.prompts.registry import PromptRenderError, get_prompt_registry
from app.routers.concept_learning import get_user_llm_service

logger = logging.getLogger(__name__)

ALLOWED_SCENE_TYPES = {"slide", "quiz", "diagram", "simulation"}

# 算术表达式白名单：变量名、数字与 + - * / ( ) ^
_SAFE_EXPR_RE = re.compile(r"^[0-9A-Za-z_+\-*/().^\s]+$")

# 单变量原样回显探测采样点
_IDENTITY_PROBE_VALUES = (2.0, 3.5, 7.0)


def _probe_single_var_expression(expr: str, var: str, value: float) -> float | None:
    """极简安全求值：仅数字、单变量与 + - * / ( ) ^，其余返回 None。"""
    e = re.sub(r"\s+", "", str(expr or ""))
    if not e or not _SAFE_EXPR_RE.match(e):
        return None
    body = e.replace("^", "**")
    body = re.sub(rf"\b{re.escape(var)}\b", repr(value), body)
    if re.search(r"[A-Za-z_]", body):
        return None
    try:
        result = eval(body, {"__builtins__": {}}, {})  # noqa: S307
    except Exception:
        return None
    if isinstance(result, (int, float)):
        return float(result)
    return None


def _is_single_var_echo(expr: str, var_names: set[str]) -> bool:
    """表达式是否只是单变量原样回显（含 x*1 / x+0 / x/1 / x^1 等恒等变形）。"""
    e = re.sub(r"\s+", "", str(expr or ""))
    if not e:
        return False
    used = {t for t in re.findall(r"[A-Za-z_][A-Za-z0-9_]*", e) if t in var_names}
    if len(used) != 1:
        return False
    var = next(iter(used))
    for x in _IDENTITY_PROBE_VALUES:
        v = _probe_single_var_expression(e, var, x)
        if v is None or abs(v - x) >= 1e-9:
            return False
    return True


def clean_llm_json_text(raw_text: str) -> str:
    text = (raw_text or "").strip()
    fence_match = re.search(r"```(?:json)?\s*(.*?)```", text, re.DOTALL)
    if fence_match:
        return fence_match.group(1).strip()
    open_fence = re.match(r"```(?:json)?\s*", text)
    if open_fence:
        return text[open_fence.end() :].strip()
    return text


def _escape_unquoted_control_chars(text: str) -> str:
    """把字符串字面量内未转义的换行/制表/回车转义。

    模型偶发在字符串里直接裸写换行（常见于 LaTeX 公式或多行说明），
    会导致 json.loads 报 Unterminated string / Invalid control character。
    """
    out: List[str] = []
    in_string = False
    escape = False
    for ch in text:
        if in_string:
            if escape:
                out.append(ch)
                escape = False
            elif ch == "\\":
                out.append(ch)
                escape = True
            elif ch == "\n":
                out.append("\\n")
            elif ch == "\t":
                out.append("\\t")
            elif ch == "\r":
                out.append("\\r")
            elif ch == '"':
                out.append(ch)
                in_string = False
            else:
                out.append(ch)
        else:
            out.append(ch)
            if ch == '"':
                in_string = True
    return "".join(out)


def _repair_truncated_json(text: str) -> str:
    """补齐被 max_tokens 截断的 JSON：闭合未收尾的字符串与括号。"""
    out: List[str] = []
    in_string = False
    escape = False
    stack: List[str] = []
    for ch in text:
        out.append(ch)
        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            continue
        if ch == '"':
            in_string = True
        elif ch in "{[":
            stack.append(ch)
        elif ch in "}]":
            if stack and ((ch == "}" and stack[-1] == "{") or (ch == "]" and stack[-1] == "[")):
                stack.pop()
    if in_string:
        out.append('"')
    while stack:
        out.append("}" if stack.pop() == "{" else "]")
    return "".join(out)


def parse_json_object(raw_text: str) -> Dict[str, Any]:
    """解析模型输出的 JSON 对象，尽量容忍常见缺陷。

    覆盖：围栏/尾部说明文字、前置说明、字符串裸换行、max_tokens 截断。
    """
    cleaned = clean_llm_json_text(raw_text)
    if not cleaned:
        raise ValueError("模型输出为空，无法解析 JSON")

    decoder = json.JSONDecoder()
    candidates = [cleaned]
    start = cleaned.find("{")
    if start > 0:
        candidates.append(cleaned[start:])
    escaped = _escape_unquoted_control_chars(cleaned)
    if escaped != cleaned:
        candidates.append(escaped)
    candidates.append(_repair_truncated_json(escaped))

    parsed_non_object = False
    for candidate in candidates:
        if not candidate:
            continue
        try:
            payload, _end = decoder.raw_decode(candidate)
        except json.JSONDecodeError:
            continue
        if isinstance(payload, dict):
            return payload
        parsed_non_object = True

    if parsed_non_object:
        raise ValueError("模型输出必须是 JSON 对象")
    raise ValueError("模型输出无法解析为 JSON（已尝试原文/截取/转义/截断修复）")


def build_source_scope_key(
    *,
    source_type: str,
    task_id: Optional[str] = None,
    concept_scope_key: Optional[str] = None,
    course_id: Optional[str] = None,
    node_id: Optional[str] = None,
) -> str:
    if source_type == "concept_task":
        if concept_scope_key:
            return f"classroom:concept:{concept_scope_key}"
        if task_id:
            return f"classroom:concept:legacy:{task_id}"
        raise ValueError("concept_task 需要 concept_scope_key 或 task_id")
    if source_type == "course_concept":
        if not course_id or not node_id:
            raise ValueError("course_concept 需要 course_id 与 node_id")
        return f"classroom:course:{course_id}:node:{node_id}"
    raise ValueError(f"不支持的 source_type: {source_type}")


def summarize_concept_map(concept_map: Optional[Dict[str, Any]]) -> str:
    if not concept_map or not isinstance(concept_map, dict):
        return ""
    nodes = concept_map.get("nodes") or []
    lines: List[str] = []
    for node in nodes[:12]:
        if not isinstance(node, dict):
            continue
        title = str(node.get("title") or "").strip()
        summary = str(node.get("summary") or "").strip()
        if title and summary:
            lines.append(f"- {title}: {summary}")
        elif title:
            lines.append(f"- {title}")
    return "\n".join(lines)


def _renumber_scene_ids(scenes: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    out: List[Dict[str, Any]] = []
    for idx, scene in enumerate(scenes):
        item = dict(scene)
        item["id"] = f"s{idx + 1}"
        out.append(item)
    return out


def apply_outline_fallbacks(scenes: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """OpenMAIC 风格：纠偏大纲结构，控制额度与可播放性。"""
    cleaned = [dict(s) for s in scenes if isinstance(s, dict)]
    if not cleaned:
        raise ValueError("大纲中没有合法场景")

    # 互动合计 ≤2：多余的降级为 slide
    interactive_seen = 0
    for scene in cleaned:
        if scene.get("type") in {"diagram", "simulation"}:
            interactive_seen += 1
            if interactive_seen > 2:
                scene["type"] = "slide"
                scene.pop("diagram_type", None)
                scene.pop("key_variables", None)

    # 只保留一个 quiz：多余 quiz → slide
    quiz_seen = 0
    for scene in cleaned:
        if scene.get("type") == "quiz":
            quiz_seen += 1
            if quiz_seen > 1:
                scene["type"] = "slide"
                scene.pop("quiz_config", None)

    if not any(s.get("type") == "quiz" for s in cleaned):
        cleaned.append(
            {
                "id": f"s{len(cleaned) + 1}",
                "type": "quiz",
                "title": "随堂检测",
                "goal": "检查本课核心概念掌握情况",
                "estimated_minutes": 3,
                "quiz_config": {"question_count": 3, "difficulty": "medium"},
            }
        )

    # quiz 不得第一；若第一是 quiz，插一个 slide
    if cleaned and cleaned[0].get("type") == "quiz":
        cleaned.insert(
            0,
            {
                "id": "s0",
                "type": "slide",
                "title": "学习导入",
                "goal": "建立本课学习目标与关键概念",
                "estimated_minutes": 2,
                "key_points": ["明确本课目标"],
            },
        )

    # 至少 1 个 slide
    if not any(s.get("type") == "slide" for s in cleaned):
        cleaned.insert(
            0,
            {
                "id": "s0",
                "type": "slide",
                "title": "核心讲解",
                "goal": "讲清本课关键定义与公式",
                "estimated_minutes": 2,
            },
        )

    # 篇幅：4–6（过长截断，优先保留 slide+quiz+至多两个互动）
    if len(cleaned) > 6:
        keep: List[Dict[str, Any]] = []
        quiz = next((s for s in cleaned if s.get("type") == "quiz"), None)
        slides = [s for s in cleaned if s.get("type") == "slide"]
        interactives = [s for s in cleaned if s.get("type") in {"diagram", "simulation"}]
        keep.extend(slides[:3])
        keep.extend(interactives[:2])
        if quiz:
            keep.append(quiz)
        cleaned = keep[:6]

    if len(cleaned) < 3:
        # 过短时补 slide，避免只有 quiz
        while len(cleaned) < 3:
            cleaned.insert(
                max(0, len(cleaned) - 1),
                {
                    "id": f"pad{len(cleaned)}",
                    "type": "slide",
                    "title": f"要点补充 {len(cleaned)}",
                    "goal": "巩固关键概念",
                    "estimated_minutes": 2,
                },
            )

    return _renumber_scene_ids(cleaned)


def normalize_outline(payload: Dict[str, Any], fallback_title: str) -> Dict[str, Any]:
    scenes_raw = payload.get("scenes") or []
    if not isinstance(scenes_raw, list) or not scenes_raw:
        raise ValueError("大纲缺少 scenes")

    scenes: List[Dict[str, Any]] = []
    for idx, item in enumerate(scenes_raw):
        if not isinstance(item, dict):
            continue
        scene_type = str(item.get("type") or "").strip().lower()
        if scene_type not in ALLOWED_SCENE_TYPES:
            continue
        scene_id = str(item.get("id") or f"s{idx + 1}").strip() or f"s{idx + 1}"
        title = str(item.get("title") or f"场景 {idx + 1}").strip()[:30]
        goal = str(item.get("goal") or "").strip()
        estimated = item.get("estimated_minutes", 2)
        try:
            estimated_minutes = max(1, min(10, int(estimated)))
        except (TypeError, ValueError):
            estimated_minutes = 2
        key_points_raw = item.get("key_points") or []
        key_points: List[str] = []
        if isinstance(key_points_raw, list):
            key_points = [str(p).strip() for p in key_points_raw if str(p).strip()][:4]
        scene: Dict[str, Any] = {
            "id": scene_id,
            "type": scene_type,
            "title": title,
            "goal": goal,
            "estimated_minutes": estimated_minutes,
        }
        if key_points:
            scene["key_points"] = key_points
        if scene_type == "diagram":
            layout = str(item.get("diagram_type") or item.get("layout") or "flowchart").strip().lower()
            if layout in {"flowchart", "mindmap", "hierarchy", "system"}:
                scene["diagram_type"] = layout
            else:
                scene["diagram_type"] = "flowchart"
        if scene_type == "simulation":
            kv = item.get("key_variables") or []
            if isinstance(kv, list):
                names = [str(x).strip() for x in kv if str(x).strip()][:4]
                if names:
                    scene["key_variables"] = names
            gkp = str(item.get("grounded_key_point") or "").strip()
            if gkp:
                scene["grounded_key_point"] = gkp[:80]
        if scene_type == "quiz":
            cfg = item.get("quiz_config") if isinstance(item.get("quiz_config"), dict) else {}
            try:
                qcount = max(2, min(3, int(cfg.get("question_count", 3))))
            except (TypeError, ValueError):
                qcount = 3
            difficulty = str(cfg.get("difficulty") or "medium").strip().lower()
            if difficulty not in {"easy", "medium", "hard"}:
                difficulty = "medium"
            scene["quiz_config"] = {"question_count": qcount, "difficulty": difficulty}
        scenes.append(scene)

    if not scenes:
        raise ValueError("大纲中没有合法的 slide/quiz/diagram/simulation 场景")

    scenes = apply_outline_fallbacks(scenes)
    course_title = str(payload.get("course_title") or fallback_title).strip() or fallback_title
    return {
        "course_title": course_title[:60],
        "language": str(payload.get("language") or "zh-CN"),
        "scenes": scenes,
    }


_WEAK_QUIZ_MARKERS = (
    "需要结合本课要点再判断",
    "我已掌握核心概念",
    "仍需再看一遍讲解",
    "概念之间仍有混淆",
    "还没开始学",
    "与本课无关",
    "请回顾：",
)

# 锚点匹配时忽略的弱词（避免「观察/调节」误判为配套）
_GROUNDING_STOP = frozenset(
    "的了一是在和不与及或等有无本课学习观察调节参数变化如何通过验证结果模拟实验"
)


def _seed_grounding_anchors(seed: Optional[Dict[str, Any]]) -> List[str]:
    if not isinstance(seed, dict):
        return []
    anchors: List[str] = []
    for key in ("title", "chapter_title", "description"):
        text = str(seed.get(key) or "").strip()
        if text:
            anchors.append(text)
    key_points = seed.get("key_points") or []
    if isinstance(key_points, list):
        anchors.extend(str(p).strip() for p in key_points if str(p).strip())
    return anchors


def _meaningful_bigrams(text: str) -> set[str]:
    cleaned = re.sub(r"\s+", "", str(text or ""))
    out: set[str] = set()
    for i in range(len(cleaned) - 1):
        a, b = cleaned[i], cleaned[i + 1]
        pair = a + b
        if a in _GROUNDING_STOP or b in _GROUNDING_STOP:
            continue
        if all(("\u4e00" <= ch <= "\u9fff") or ch.isalnum() for ch in pair):
            out.add(pair.lower())
    return out


def simulation_is_grounded(scene: Dict[str, Any], seed: Optional[Dict[str, Any]]) -> bool:
    """模拟实验须与本课标题/章节/关键要点有实质重合；无要点材料时放行。"""
    anchors = _seed_grounding_anchors(seed)
    if not anchors:
        return True
    blob = " ".join(
        [
            str(scene.get("grounded_key_point") or ""),
            str(scene.get("title") or ""),
            str(scene.get("concept") or ""),
            str(scene.get("description") or ""),
            str(scene.get("observation_prompt") or ""),
            " ".join(
                str(v.get("label") or "")
                for v in (scene.get("variables") or [])
                if isinstance(v, dict)
            ),
        ]
    )
    blob_grams = _meaningful_bigrams(blob)
    if not blob_grams:
        return False
    gkp = str(scene.get("grounded_key_point") or "").strip()
    for anchor in anchors:
        if gkp and (gkp in anchor or anchor in gkp):
            return True
        if _meaningful_bigrams(anchor) & blob_grams:
            return True
    return False


def demote_ungrounded_simulations(
    scenes: List[Dict[str, Any]],
    seed: Optional[Dict[str, Any]],
) -> List[Dict[str, Any]]:
    """把跑题的 simulation 降级为 slide，避免不相干实验进入课堂。"""
    out: List[Dict[str, Any]] = []
    for scene in scenes:
        if scene.get("type") != "simulation":
            out.append(scene)
            continue
        if simulation_is_grounded(scene, seed):
            out.append(scene)
            continue
        title = str(scene.get("title") or "要点讲解").strip() or "要点讲解"
        concept = str(scene.get("concept") or title).strip()
        desc = str(scene.get("description") or "").strip()
        observe = str(scene.get("observation_prompt") or "").strip()
        bullets = [b for b in (concept, desc, observe) if b][:6]
        if len(bullets) < 2:
            bullets = [title, "请结合本课关键要点理解本节内容。"]
        logger.info("降级跑题 simulation → slide: %s", title)
        out.append(
            {
                "id": scene.get("id") or f"s{len(out) + 1}",
                "type": "slide",
                "title": title[:60],
                "bullets": bullets,
                "speaker_notes": "原模拟与本课知识点不够匹配，已改为讲解页。",
                "key_formula": scene.get("formula_hint"),
            }
        )
    return out


def _is_weak_quiz_question(question: Dict[str, Any]) -> bool:
    text = f"{question.get('question') or ''} " + " ".join(
        str(o.get("text") or "") for o in (question.get("options") or []) if isinstance(o, dict)
    )
    return any(m in text for m in _WEAK_QUIZ_MARKERS)


def validate_scenes_quality(
    scenes: List[Dict[str, Any]],
    seed: Optional[Dict[str, Any]] = None,
) -> List[str]:
    """质量门：不通过则应重试或失败，禁止用弱占位题冒充成功。"""
    issues: List[str] = []
    if not scenes:
        return ["没有任何可播放场景"]
    if not any(s.get("type") == "quiz" for s in scenes):
        issues.append("缺少 quiz 场景")
    if scenes and scenes[0].get("type") == "quiz":
        issues.append("quiz 不能作为第一场")

    for scene in scenes:
        st = scene.get("type")
        title = scene.get("title") or scene.get("id") or "?"
        if st == "slide":
            bullets = scene.get("bullets") or []
            if len([b for b in bullets if str(b).strip()]) < 2:
                issues.append(f"slide「{title}」要点少于 2 条")
        elif st == "diagram":
            nodes = scene.get("nodes") or []
            edges = scene.get("edges") or []
            if len(nodes) < 3:
                issues.append(f"diagram「{title}」节点少于 3 个")
            if len(edges) < 1:
                issues.append(f"diagram「{title}」缺少连边")
        elif st == "simulation":
            variables = scene.get("variables") or []
            derived = scene.get("derived_outputs") or []
            if len(variables) < 1:
                issues.append(f"simulation「{title}」缺少变量")
            if len(derived) < 1:
                issues.append(f"simulation「{title}」缺少可计算输出")
            else:
                var_names = {v["name"] for v in variables}
                echoes = [
                    d["name"]
                    for d in derived
                    if _is_single_var_echo(str(d.get("expression") or ""), var_names)
                ]
                if echoes and len(echoes) == len(derived):
                    issues.append(f"simulation「{title}」输出不能只是单变量原样回显")
            if not str(scene.get("grounded_key_point") or "").strip():
                issues.append(f"simulation「{title}」缺少 grounded_key_point（须锚定本课知识点）")
            elif not simulation_is_grounded(scene, seed):
                issues.append(f"simulation「{title}」与本课知识点不匹配，禁止跑题实验")
        elif st == "quiz":
            questions = [q for q in (scene.get("questions") or []) if isinstance(q, dict)]
            real = [q for q in questions if not _is_weak_quiz_question(q)]
            if len(real) < 2:
                issues.append(f"quiz「{title}」有效题目少于 2 道（禁止自我评价占位题）")
            for q in real:
                if not str(q.get("analysis") or "").strip():
                    issues.append(f"quiz「{title}」存在缺少解析的题目")
                    break
    return issues


def _normalize_diagram_nodes(raw: Any) -> List[Dict[str, str]]:
    if not isinstance(raw, list):
        return []
    nodes: List[Dict[str, str]] = []
    for idx, item in enumerate(raw):
        if not isinstance(item, dict):
            continue
        node_id = str(item.get("id") or f"n{idx + 1}").strip() or f"n{idx + 1}"
        label = str(item.get("label") or item.get("title") or "").strip()
        if not label:
            continue
        node: Dict[str, str] = {"id": node_id, "label": label[:80]}
        details = str(item.get("details") or "").strip()
        if details:
            node["details"] = details[:120]
        nodes.append(node)
    return nodes[:12]


def _normalize_diagram_edges(raw: Any, node_ids: set[str]) -> List[Dict[str, str]]:
    if not isinstance(raw, list):
        return []
    edges: List[Dict[str, str]] = []
    for item in raw:
        if not isinstance(item, dict):
            continue
        src = str(item.get("from") or item.get("source") or "").strip()
        dst = str(item.get("to") or item.get("target") or "").strip()
        if not src or not dst or src not in node_ids or dst not in node_ids:
            continue
        edge: Dict[str, str] = {"from": src, "to": dst}
        label = str(item.get("label") or "").strip()
        if label:
            edge["label"] = label[:40]
        edges.append(edge)
    return edges[:20]


def _normalize_simulation_variables(raw: Any) -> List[Dict[str, Any]]:
    if not isinstance(raw, list):
        return []
    variables: List[Dict[str, Any]] = []
    for idx, item in enumerate(raw):
        if not isinstance(item, dict):
            continue
        name = str(item.get("name") or f"v{idx + 1}").strip() or f"v{idx + 1}"
        name = re.sub(r"[^A-Za-z0-9_]", "", name) or f"v{idx + 1}"
        if name[0].isdigit():
            name = f"v{name}"
        label = str(item.get("label") or name).strip()
        try:
            default = float(item.get("default", 0))
        except (TypeError, ValueError):
            default = 0.0
        try:
            min_val = float(item.get("min", 0))
        except (TypeError, ValueError):
            min_val = 0.0
        try:
            max_val = float(item.get("max", 100))
        except (TypeError, ValueError):
            max_val = 100.0
        if max_val <= min_val:
            max_val = min_val + 1.0
        default = max(min_val, min(max_val, default))
        unit = str(item.get("unit") or "").strip()
        variables.append(
            {
                "name": name[:32],
                "label": label[:40],
                "min": min_val,
                "max": max_val,
                "default": default,
                "unit": unit[:16],
            }
        )
    return variables[:6]


def _normalize_derived_outputs(raw: Any, var_names: set[str]) -> List[Dict[str, str]]:
    outputs: List[Dict[str, str]] = []
    if isinstance(raw, list):
        for idx, item in enumerate(raw):
            if not isinstance(item, dict):
                continue
            name = re.sub(r"[^A-Za-z0-9_]", "", str(item.get("name") or f"y{idx + 1}")) or f"y{idx + 1}"
            label = str(item.get("label") or name).strip()[:40]
            expression = str(item.get("expression") or "").strip()
            unit = str(item.get("unit") or "").strip()[:16]
            if not expression or not _SAFE_EXPR_RE.match(expression):
                continue
            outputs.append(
                {
                    "name": name[:32],
                    "label": label,
                    "expression": expression[:80],
                    "unit": unit,
                }
            )
    # 兼容单字段 output_expression
    return outputs[:4]


def _normalize_presets(raw: Any, var_names: set[str]) -> List[Dict[str, Any]]:
    if not isinstance(raw, list):
        return []
    presets: List[Dict[str, Any]] = []
    for item in raw:
        if not isinstance(item, dict):
            continue
        name = str(item.get("name") or "").strip()[:40]
        values_raw = item.get("values") if isinstance(item.get("values"), dict) else {}
        values: Dict[str, float] = {}
        for k, v in values_raw.items():
            key = str(k).strip()
            if key not in var_names:
                continue
            try:
                values[key] = float(v)
            except (TypeError, ValueError):
                continue
        if name and values:
            presets.append({"name": name, "values": values})
    return presets[:3]


def _pick_playback_variable(variables: List[Dict[str, Any]]) -> Optional[str]:
    """优先时间/计数类变量作为播放轴，否则取第一个。"""
    if not variables:
        return None
    preferred = {"t", "time", "n", "k", "x", "steps", "epoch"}
    for var in variables:
        name = str(var.get("name") or "").lower()
        label = str(var.get("label") or "")
        if name in preferred or any(tok in label for tok in ("时间", "次数", "步数", "样本")):
            return str(var["name"])
    return str(variables[0]["name"])


def _normalize_simulation_chart(
    raw: Any,
    *,
    variables: List[Dict[str, Any]],
    derived: List[Dict[str, str]],
) -> Dict[str, Any]:
    """SVG 可视化配置：curve（连续曲线）| histogram（柱状/离散）。"""
    var_names = {v["name"] for v in variables}
    out_names = {d["name"] for d in derived}
    chart_in = raw if isinstance(raw, dict) else {}

    chart_type = str(chart_in.get("type") or "").strip().lower()
    if chart_type not in {"curve", "histogram"}:
        # 离散整数轴（如 k=0..n）默认直方图，更贴概率质量函数
        x_guess = _pick_playback_variable(variables)
        x_var = next((v for v in variables if v["name"] == x_guess), None)
        if x_var:
            span = float(x_var["max"]) - float(x_var["min"])
            looks_discrete = span <= 40 and abs(float(x_var["min"]) - round(float(x_var["min"]))) < 1e-6
            chart_type = "histogram" if looks_discrete and span >= 2 else "curve"
        else:
            chart_type = "curve"

    x_variable = str(chart_in.get("x_variable") or "").strip()
    if x_variable not in var_names:
        x_variable = _pick_playback_variable(variables) or (next(iter(var_names), "") if var_names else "")

    y_output = str(chart_in.get("y_output") or "").strip()
    if y_output not in out_names:
        y_output = derived[0]["name"] if derived else ""

    try:
        bins = int(chart_in.get("bins") or 12)
    except (TypeError, ValueError):
        bins = 12
    bins = max(4, min(40, bins))

    return {
        "type": chart_type,
        "x_variable": x_variable,
        "y_output": y_output,
        "bins": bins,
    }


def _latex_field(value: Any) -> str | None:
    text = str(value or "").strip()
    if not text:
        return None
    try:
        from app.services.chapter_latex import normalize_chapter_content_latex

        return normalize_chapter_content_latex(text) or text
    except Exception:
        return text


def normalize_scenes(payload: Dict[str, Any], outline: Dict[str, Any]) -> List[Dict[str, Any]]:
    outline_by_id = {s["id"]: s for s in outline.get("scenes") or []}
    scenes_raw = payload.get("scenes") or []
    if not isinstance(scenes_raw, list):
        raise ValueError("scenes 必须是数组")

    normalized: List[Dict[str, Any]] = []
    for item in scenes_raw:
        if not isinstance(item, dict):
            continue
        scene_id = str(item.get("id") or "").strip()
        meta = outline_by_id.get(scene_id)
        scene_type = str(item.get("type") or (meta or {}).get("type") or "").strip().lower()
        if scene_type not in ALLOWED_SCENE_TYPES:
            continue
        title = str(item.get("title") or (meta or {}).get("title") or scene_id).strip()

        if scene_type == "slide":
            bullets = item.get("bullets") or []
            if not isinstance(bullets, list):
                bullets = []
            clean_bullets = [_latex_field(b) or str(b).strip() for b in bullets if str(b).strip()][:8]
            if not clean_bullets:
                clean_bullets = [title]
            normalized.append(
                {
                    "id": scene_id or f"s{len(normalized) + 1}",
                    "type": "slide",
                    "title": title,
                    "bullets": clean_bullets,
                    "speaker_notes": _latex_field(item.get("speaker_notes")) or "",
                    "key_formula": _latex_field(item.get("key_formula")),
                }
            )
            continue

        if scene_type == "diagram":
            nodes = _normalize_diagram_nodes(item.get("nodes"))
            node_ids = {n["id"] for n in nodes}
            edges = _normalize_diagram_edges(item.get("edges"), node_ids) if nodes else []
            layout = str(
                item.get("layout") or (meta or {}).get("diagram_type") or "flowchart"
            ).strip().lower()
            if layout not in {"flowchart", "mindmap", "hierarchy", "system"}:
                layout = "flowchart"
            reveal_raw = item.get("reveal_order") or []
            reveal_order: List[str] = []
            if isinstance(reveal_raw, list):
                for rid in reveal_raw:
                    rid_s = str(rid).strip()
                    if rid_s in node_ids and rid_s not in reveal_order:
                        reveal_order.append(rid_s)
            if not reveal_order and nodes:
                reveal_order = [n["id"] for n in nodes]
            normalized.append(
                {
                    "id": scene_id or f"s{len(normalized) + 1}",
                    "type": "diagram",
                    "title": title,
                    "description": str(item.get("description") or "").strip(),
                    "layout": layout,
                    "nodes": nodes,
                    "edges": edges,
                    "reveal_order": reveal_order,
                }
            )
            continue

        if scene_type == "simulation":
            variables = _normalize_simulation_variables(item.get("variables"))
            var_names = {v["name"] for v in variables}
            derived = _normalize_derived_outputs(item.get("derived_outputs"), var_names)
            single_expr = str(item.get("output_expression") or "").strip()
            if not derived and single_expr and _SAFE_EXPR_RE.match(single_expr):
                derived = [
                    {
                        "name": "y",
                        "label": "观察量",
                        "expression": single_expr[:80],
                        "unit": "",
                    }
                ]
            # 不再注入「expression = 首个变量名」的回显兜底：
            # 缺 derived_outputs 时保持为空，交给质量门报「缺少可计算输出」并重试，
            # 避免把单变量原样回显当成合法模拟流出。
            presets = _normalize_presets(item.get("presets"), var_names)
            chart = _normalize_simulation_chart(
                item.get("chart"),
                variables=variables,
                derived=derived,
            )
            observation = str(item.get("observation_prompt") or "").strip()
            if not observation:
                observation = "调节参数，观察下方结果如何变化，并对照本课结论。"
            grounded = str(item.get("grounded_key_point") or "").strip()
            if not grounded:
                # 回退：用大纲 key_points / concept，便于质量门与前端展示
                meta_kps = (meta or {}).get("key_points") or []
                if isinstance(meta_kps, list) and meta_kps:
                    grounded = str(meta_kps[0]).strip()
                elif (meta or {}).get("grounded_key_point"):
                    grounded = str((meta or {}).get("grounded_key_point")).strip()
                else:
                    grounded = str(item.get("concept") or title).strip()
            normalized.append(
                {
                    "id": scene_id or f"s{len(normalized) + 1}",
                    "type": "simulation",
                    "title": title,
                    "concept": str(item.get("concept") or title).strip(),
                    "description": str(item.get("description") or "").strip(),
                    "variables": variables,
                    "formula_hint": _latex_field(item.get("formula_hint")),
                    "derived_outputs": derived,
                    "presets": presets,
                    "chart": chart,
                    "grounded_key_point": grounded[:80],
                    "observation_prompt": observation,
                }
            )
            continue

        questions_raw = item.get("questions") or []
        if not isinstance(questions_raw, list):
            questions_raw = []
        quiz_cfg = (meta or {}).get("quiz_config") if isinstance((meta or {}).get("quiz_config"), dict) else {}
        try:
            want_count = max(2, min(3, int(quiz_cfg.get("question_count", 3))))
        except (TypeError, ValueError):
            want_count = 3
        questions: List[Dict[str, Any]] = []
        for q_idx, q in enumerate(questions_raw):
            if not isinstance(q, dict):
                continue
            q_type = str(q.get("type") or "single").strip().lower()
            if q_type not in {"single", "multiple"}:
                q_type = "single"
            options_raw = q.get("options") or []
            options: List[Dict[str, str]] = []
            if isinstance(options_raw, list):
                for opt in options_raw:
                    if not isinstance(opt, dict):
                        continue
                    label = str(opt.get("label") or "").strip()
                    text = _latex_field(opt.get("text")) or str(opt.get("text") or "").strip()
                    if label and text:
                        options.append({"label": label, "text": text})
            answer_raw = q.get("answer") or []
            if isinstance(answer_raw, str):
                answer = [answer_raw]
            elif isinstance(answer_raw, list):
                answer = [str(a).strip() for a in answer_raw if str(a).strip()]
            else:
                answer = []
            labels = {o["label"] for o in options}
            answer = [a for a in answer if a in labels]
            if q_type == "multiple" and len(answer) < 2:
                continue
            question_text = _latex_field(q.get("question")) or str(q.get("question") or "").strip()
            if not question_text or len(options) < 2 or not answer:
                continue
            try:
                points = max(1, min(20, int(q.get("points", 1))))
            except (TypeError, ValueError):
                points = 1
            candidate = {
                "id": str(q.get("id") or f"q{q_idx + 1}"),
                "type": q_type,
                "question": question_text,
                "options": options,
                "answer": answer,
                "analysis": _latex_field(q.get("analysis"))
                or str(q.get("analysis") or "").strip()
                or "请结合本课要点理解正确答案。",
                "points": points,
            }
            if _is_weak_quiz_question(candidate):
                continue
            questions.append(candidate)

        # 不再注入弱占位题：题量不足交给质量门重试/失败
        normalized.append(
            {
                "id": scene_id or f"s{len(normalized) + 1}",
                "type": "quiz",
                "title": title,
                "questions": questions[:want_count],
            }
        )

    # 按大纲顺序对齐；缺失场景用可播放但会过不了质量门的最小结构，避免静默成功
    ordered: List[Dict[str, Any]] = []
    by_id = {s["id"]: s for s in normalized}
    missing: List[str] = []
    for meta in outline.get("scenes") or []:
        existing = by_id.get(meta["id"])
        if existing:
            ordered.append(existing)
            continue
        missing.append(f"{meta.get('type')}:{meta.get('id')}")
        # 仅 slide 可用目标文案兜底；互动/测验缺失必须重试
        if meta["type"] == "slide":
            ordered.append(
                {
                    "id": meta["id"],
                    "type": "slide",
                    "title": meta["title"],
                    "bullets": [
                        meta.get("goal") or meta["title"],
                        "请结合教材定义与例题理解本页要点。",
                    ],
                    "speaker_notes": meta.get("goal") or "",
                    "key_formula": None,
                }
            )
        elif meta["type"] == "quiz":
            ordered.append(
                {
                    "id": meta["id"],
                    "type": "quiz",
                    "title": meta["title"],
                    "questions": [],
                }
            )
        elif meta["type"] == "diagram":
            ordered.append(
                {
                    "id": meta["id"],
                    "type": "diagram",
                    "title": meta["title"],
                    "description": meta.get("goal") or "",
                    "layout": meta.get("diagram_type") or "flowchart",
                    "nodes": [],
                    "edges": [],
                    "reveal_order": [],
                }
            )
        elif meta["type"] == "simulation":
            ordered.append(
                {
                    "id": meta["id"],
                    "type": "simulation",
                    "title": meta["title"],
                    "concept": meta["title"],
                    "description": meta.get("goal") or "",
                    "variables": [],
                    "formula_hint": None,
                    "derived_outputs": [],
                    "presets": [],
                    "chart": {
                        "type": "curve",
                        "x_variable": "",
                        "y_output": "",
                        "bins": 12,
                    },
                    "grounded_key_point": str(meta.get("grounded_key_point") or "").strip(),
                    "observation_prompt": "",
                }
            )
    if not ordered:
        raise ValueError("未能生成任何可播放场景")
    if missing:
        # 留给质量门统一报错；这里不吞掉
        logger.info("互动课堂场景缺失，待质量门处理: %s", ", ".join(missing))
    return ordered


async def _render_prompt(prompt_name: str, variables: Dict[str, Any]):
    registry = get_prompt_registry()
    try:
        messages = registry.render_messages(prompt_name, variables)
    except PromptRenderError as exc:
        raise ValueError(str(exc)) from exc
    definition = registry.get_definition(prompt_name)
    max_tokens = clamp_llm_output_tokens(definition.max_tokens)
    return messages, definition.temperature, max_tokens


async def _llm_json(
    *,
    llm_service,
    prompt_name: str,
    variables: Dict[str, Any],
) -> Dict[str, Any]:
    messages, temperature, max_tokens = await _render_prompt(prompt_name, variables)
    client = AsyncOpenAI(
        base_url=llm_service.api_base_url,
        api_key=llm_service.api_key,
        timeout=max(90, getattr(llm_service, "timeout", 30) or 30),
        max_retries=2,
    )
    response = await complete_disabling_thinking(
        client,
        model=llm_service.model_name,
        messages=messages,
        temperature=temperature,
        max_tokens=max_tokens,
        json_mode=True,
        purpose=prompt_name,
    )
    content = response.choices[0].message.content or ""
    return parse_json_object(content)


def seed_prompt_vars(seed: Dict[str, Any]) -> Dict[str, Any]:
    key_points = seed.get("key_points") or []
    if isinstance(key_points, list):
        key_points_text = "\n".join(f"- {str(p).strip()}" for p in key_points if str(p).strip())
    else:
        key_points_text = str(key_points)
    article = str(seed.get("article_content") or "")
    if len(article) > 3500:
        article = article[:3500] + "\n…（已截断）"
    return {
        "subject": str(seed.get("subject") or "通用"),
        "title": str(seed.get("title") or "未命名课堂"),
        "description": str(seed.get("description") or ""),
        "chapter_title": str(seed.get("chapter_title") or ""),
        "study_suggestion": str(seed.get("study_suggestion") or ""),
        "key_points_text": key_points_text or "（无）",
        "markmap_markdown": str(seed.get("markmap_markdown") or "（无）"),
        "concept_map_summary": summarize_concept_map(seed.get("concept_map")) or "（无）",
        "textbook_excerpt": str(seed.get("textbook_excerpt") or "（无）"),
        "article_excerpt": article or "（无）",
    }


async def generate_classroom_content(
    db: AsyncSession,
    session: ClassroomSession,
) -> ClassroomSession:
    # 按章/按会话复用：已就绪则不再烧额度
    if session.status == "ready" and isinstance(session.scenes_json, list) and session.scenes_json:
        return session

    seed = session.seed_json if isinstance(session.seed_json, dict) else {}
    llm_service = await get_user_llm_service(str(session.user_id), db)
    if not llm_service:
        session.status = "failed"
        session.error_message = "未配置 AI 服务，请在个人设置中配置 LLM 或为系统 DeepSeek 充值"
        await db.commit()
        await db.refresh(session)
        return session

    session.status = "generating"
    session.error_message = None
    await db.commit()

    try:
        vars_ = seed_prompt_vars(seed)
        outline_raw = await _llm_json(
            llm_service=llm_service,
            prompt_name="interactive_classroom.generate_outline",
            variables=vars_,
        )
        outline = normalize_outline(outline_raw, fallback_title=session.title)
        session.outline_json = outline
        if outline.get("course_title"):
            session.title = outline["course_title"]
        await db.commit()

        extra_parts = [
            vars_["concept_map_summary"],
            vars_["markmap_markdown"],
            vars_["textbook_excerpt"],
            vars_["article_excerpt"],
        ]
        extra_context = "\n\n".join(p for p in extra_parts if p and p != "（无）")[:4000]

        scenes: List[Dict[str, Any]] = []
        quality_issues: List[str] = []
        base_context = extra_context or "（无）"
        retry_hint = (
            "【重试】上一稿未通过质量门：quiz 须 ≥2 道考查知识点的真题（禁止自我评价题）；"
            "diagram 须 ≥3 节点且有边；simulation 须有可计算 derived_outputs，"
            "且必须填写 grounded_key_point 并与本课关键要点配套，禁止跑题实验。"
            "若本课没有可调参数关系，请把 simulation 改成 slide。"
        )
        for attempt in range(2):
            context = base_context if attempt == 0 else (
                f"{base_context}\n\n{retry_hint}" if base_context != "（无）" else retry_hint
            )
            scenes_raw = await _llm_json(
                llm_service=llm_service,
                prompt_name="interactive_classroom.generate_scenes",
                variables={
                    "subject": vars_["subject"],
                    "title": session.title,
                    "description": vars_["description"],
                    "chapter_title": vars_["chapter_title"],
                    "key_points_text": vars_["key_points_text"],
                    "outline_json": json.dumps(outline, ensure_ascii=False),
                    "extra_context": context,
                },
            )
            scenes = normalize_scenes(scenes_raw, outline)
            quality_issues = validate_scenes_quality(scenes, seed=seed)
            # 跑题 simulation：降级为 slide 后再验，避免硬塞不相干实验
            if any("不匹配" in i or "grounded_key_point" in i for i in quality_issues):
                scenes = demote_ungrounded_simulations(scenes, seed)
                quality_issues = validate_scenes_quality(scenes, seed=seed)
            if not quality_issues:
                break
            logger.warning(
                "互动课堂质量门未过 session=%s attempt=%s issues=%s",
                session.id,
                attempt + 1,
                quality_issues,
            )

        if quality_issues:
            raise ValueError("场景质量不足：" + "；".join(quality_issues[:6]))

        # 最终兜底：再扫一遍，确保没有跑题实验流出
        scenes = demote_ungrounded_simulations(scenes, seed)

        session.scenes_json = scenes
        session.status = "ready"
        session.error_message = None
        await db.commit()
        await db.refresh(session)
        return session
    except Exception as exc:
        logger.exception("互动课堂生成失败 session=%s", session.id)
        session.status = "failed"
        err = str(exc)
        if "Insufficient Balance" in err or "402" in err:
            session.error_message = "AI 额度不足（DeepSeek 402），请充值后再由教师生成课堂"
        else:
            session.error_message = err[:500]
        await db.commit()
        await db.refresh(session)
        return session


async def get_owned_session(
    db: AsyncSession,
    *,
    session_id: UUID,
    user_id: UUID,
) -> Optional[ClassroomSession]:
    result = await db.execute(
        select(ClassroomSession).where(
            ClassroomSession.id == session_id,
            ClassroomSession.user_id == user_id,
        )
    )
    return result.scalar_one_or_none()


async def get_session_by_id(
    db: AsyncSession,
    *,
    session_id: UUID,
) -> Optional[ClassroomSession]:
    result = await db.execute(
        select(ClassroomSession).where(ClassroomSession.id == session_id)
    )
    return result.scalar_one_or_none()


async def get_session_by_scope(
    db: AsyncSession,
    *,
    user_id: UUID,
    source_scope_key: str,
) -> Optional[ClassroomSession]:
    result = await db.execute(
        select(ClassroomSession).where(
            ClassroomSession.user_id == user_id,
            ClassroomSession.source_scope_key == source_scope_key,
        )
    )
    return result.scalar_one_or_none()


async def get_session_by_scope_key(
    db: AsyncSession,
    *,
    source_scope_key: str,
) -> Optional[ClassroomSession]:
    """课程课堂按 scope 查找（不限查看者）。同一课程节点只保留一条。"""
    result = await db.execute(
        select(ClassroomSession)
        .where(ClassroomSession.source_scope_key == source_scope_key)
        .order_by(ClassroomSession.updated_at.desc())
    )
    return result.scalars().first()


def parse_course_ref_from_scope(source_scope_key: str) -> tuple[Optional[str], Optional[str]]:
    prefix = "classroom:course:"
    if not source_scope_key.startswith(prefix):
        return None, None
    rest = source_scope_key[len(prefix) :]
    marker = ":node:"
    idx = rest.find(marker)
    if idx < 0:
        return None, None
    return rest[:idx], rest[idx + len(marker) :]


def _update_course_classroom_progress(
    course,
    *,
    status: str,
    total: int,
    done: int,
    failed: int,
) -> None:
    layout = dict(course.ai_layout) if isinstance(course.ai_layout, dict) else {}
    layout["classroom_generation"] = {
        "status": status,
        "total": total,
        "done": done,
        "failed": failed,
    }
    course.ai_layout = layout


async def ensure_course_classroom_sessions(
    db: AsyncSession,
    *,
    course,
    graph: Dict[str, Any],
    owner_user_id: UUID,
    regenerate_existing: bool = False,
    node_ids: Optional[List[str]] = None,
) -> List[ClassroomSession]:
    """为课程知识图谱中的概念节点确保 ClassroomSession。

    若传入 node_ids，则只处理勾选的概念节点；进度统计仍按课程下全部课堂会话汇总。
    """
    nodes = graph.get("nodes") if isinstance(graph, dict) else None
    if not isinstance(nodes, list):
        return []

    allow = None
    if node_ids is not None:
        allow = {str(nid).strip() for nid in node_ids if str(nid).strip()}
        if not allow:
            return []

    course_id = str(course.id)
    course_title = str(getattr(course, "title", "") or "")
    sessions: List[ClassroomSession] = []

    for node in nodes:
        if not isinstance(node, dict):
            continue
        if str(node.get("kind") or "").strip().lower() != "concept":
            continue
        node_id = str(node.get("id") or "").strip()
        title = str(node.get("title") or "").strip()
        if not node_id or not title:
            continue
        if allow is not None and node_id not in allow:
            continue

        scope_key = build_source_scope_key(
            source_type="course_concept",
            course_id=course_id,
            node_id=node_id,
        )
        existing = await get_session_by_scope_key(db, source_scope_key=scope_key)
        key_points = node.get("key_points") or []
        if not isinstance(key_points, list):
            key_points = []
        seed = {
            "title": title,
            "subject": course_title,
            "description": str(node.get("summary") or ""),
            "chapter_title": "",
            "study_suggestion": str(node.get("study_suggestion") or ""),
            "key_points": [str(p).strip() for p in key_points if str(p).strip()],
            "textbook_excerpt": str(node.get("textbook_excerpt") or ""),
            "course_id": course_id,
            "node_id": node_id,
        }

        if existing:
            if regenerate_existing or existing.status in {"pending", "failed"}:
                existing.title = title[:255]
                existing.subject = course_title[:64] if course_title else existing.subject
                existing.seed_json = seed
                if regenerate_existing or existing.status == "failed":
                    existing.status = "pending"
                    existing.error_message = None
                    existing.outline_json = None
                    existing.scenes_json = None
            sessions.append(existing)
            continue

        session = ClassroomSession(
            user_id=owner_user_id,
            source_type="course_concept",
            source_scope_key=scope_key,
            title=title[:255],
            subject=(course_title[:64] if course_title else None),
            status="pending",
            seed_json=seed,
        )
        db.add(session)
        sessions.append(session)

    await db.commit()
    for session in sessions:
        await db.refresh(session)

    # 进度以课程下全部课堂为准，避免单补/勾选补写坏 total
    all_sessions = await list_course_classroom_sessions(db, course_id=course.id)
    _update_course_classroom_progress(
        course,
        status="pending",
        total=len(all_sessions),
        done=sum(1 for s in all_sessions if s.status == "ready"),
        failed=sum(1 for s in all_sessions if s.status == "failed"),
    )
    await db.commit()
    return sessions


async def generate_pending_course_classrooms(
    db: AsyncSession,
    *,
    course,
    sessions: Optional[List[ClassroomSession]] = None,
    force_all: bool = False,
    on_progress: Optional[Callable[[Dict[str, int]], Awaitable[None] | None]] = None,
    should_cancel: Optional[Callable[[], bool]] = None,
) -> Dict[str, int]:
    """串行生成课程下待处理的互动课堂。

    进度（total/done/failed）始终按该课程全部课堂会话汇总，即使本次只传入子集。
    should_cancel 返回 True 时，在下一节课开始前停止（当前正在 LLM 的一节会跑完）。
    """
    if sessions is None:
        sessions = await list_course_classroom_sessions(db, course_id=course.id)

    async def _course_stats() -> Dict[str, int]:
        all_sessions = await list_course_classroom_sessions(db, course_id=course.id)
        return {
            "total": len(all_sessions),
            "done": sum(1 for s in all_sessions if s.status == "ready" and s.scenes_json),
            "failed": sum(1 for s in all_sessions if s.status == "failed"),
        }

    stats = await _course_stats()
    _update_course_classroom_progress(
        course,
        status="generating",
        total=stats["total"],
        done=stats["done"],
        failed=stats["failed"],
    )
    await db.commit()
    if on_progress:
        maybe = on_progress(dict(stats))
        if asyncio.iscoroutine(maybe):
            await maybe

    batch_done = 0
    batch_failed = 0
    batch_total = len(sessions)
    cancelled = False

    for session in sessions:
        if should_cancel and should_cancel():
            cancelled = True
            break

        # 重新绑定当前 session，避免跨 await 后过期
        fresh = await get_session_by_id(db, session_id=session.id)
        if not fresh:
            if should_cancel and should_cancel():
                cancelled = True
                break
            batch_failed += 1
            stats = await _course_stats()
            if on_progress:
                maybe = on_progress(dict(stats))
                if asyncio.iscoroutine(maybe):
                    await maybe
            continue
        if fresh.status == "ready" and fresh.scenes_json and not force_all:
            batch_done += 1
            stats = await _course_stats()
            if on_progress:
                maybe = on_progress(dict(stats))
                if asyncio.iscoroutine(maybe):
                    await maybe
            continue
        if force_all:
            fresh.status = "pending"
            fresh.error_message = None
            fresh.outline_json = None
            fresh.scenes_json = None
            await db.commit()
            await db.refresh(fresh)

        updated = await generate_classroom_content(db, fresh)
        if updated.status == "ready":
            batch_done += 1
        else:
            batch_failed += 1

        stats = await _course_stats()
        still_working = (not cancelled) and (batch_done + batch_failed < batch_total)
        if should_cancel and should_cancel():
            cancelled = True
            still_working = False
        status = "generating" if still_working else (
            "partial" if stats["failed"] and stats["done"]
            else ("failed" if stats["failed"] else "ready")
        )
        _update_course_classroom_progress(
            course,
            status=status,
            total=stats["total"],
            done=stats["done"],
            failed=stats["failed"],
        )
        await db.commit()
        if on_progress:
            maybe = on_progress(dict(stats))
            if asyncio.iscoroutine(maybe):
                await maybe
        if cancelled:
            break

    stats = await _course_stats()
    all_sessions = await list_course_classroom_sessions(db, course_id=course.id)
    pending_left = sum(1 for s in all_sessions if s.status == "pending")
    generating_left = sum(1 for s in all_sessions if s.status == "generating")
    if cancelled:
        # 中断后：仍有未完成则标记 pending/partial，便于续补
        if generating_left > 0:
            for s in all_sessions:
                if s.status == "generating":
                    s.status = "pending"
                    s.error_message = (s.error_message or "生成已取消")[:500]
            await db.commit()
            stats = await _course_stats()
            pending_left = sum(
                1
                for s in await list_course_classroom_sessions(db, course_id=course.id)
                if s.status == "pending"
            )
            generating_left = 0
        if pending_left > 0 or stats["failed"] > 0:
            final_status = "partial" if stats["done"] else ("failed" if stats["failed"] else "pending")
        else:
            final_status = "ready"
        stats = {**stats, "cancelled": 1}
    elif generating_left > 0:
        final_status = "generating"
    elif pending_left > 0:
        final_status = "pending"
    elif stats["failed"] and stats["done"]:
        final_status = "partial"
    elif stats["failed"] and not stats["done"]:
        final_status = "failed"
    else:
        final_status = "ready"
    _update_course_classroom_progress(
        course,
        status=final_status,
        total=stats["total"],
        done=stats["done"],
        failed=stats["failed"],
    )
    await db.commit()
    return stats


async def ensure_single_course_classroom_session(
    db: AsyncSession,
    *,
    course,
    node: Dict[str, Any],
    owner_user_id: UUID,
    regenerate_existing: bool = False,
) -> ClassroomSession:
    """为单个概念节点确保 ClassroomSession。"""
    graph = {"nodes": [node], "edges": []}
    sessions = await ensure_course_classroom_sessions(
        db,
        course=course,
        graph=graph,
        owner_user_id=owner_user_id,
        regenerate_existing=regenerate_existing,
    )
    if not sessions:
        raise ValueError("无法为该知识点创建互动课堂")
    return sessions[0]


async def list_course_classroom_sessions(
    db: AsyncSession,
    *,
    course_id: UUID,
) -> List[ClassroomSession]:
    prefix = f"classroom:course:{course_id}:node:"
    result = await db.execute(
        select(ClassroomSession)
        .where(ClassroomSession.source_scope_key.like(f"{prefix}%"))
        .order_by(ClassroomSession.created_at.asc())
    )
    return list(result.scalars().all())

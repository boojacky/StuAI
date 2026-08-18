"""互动课堂 ZIP 包（教师专属备份/回灌）。

简化对标 OpenMAIC `.maic.zip`：manifest + outline + scenes + 精简 seed。
不调 LLM；学生不可导出/导入。
"""
from __future__ import annotations

import io
import json
import logging
import re
import zipfile
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple

logger = logging.getLogger(__name__)

CLASSROOM_ZIP_FORMAT = "stuai-classroom"
CLASSROOM_ZIP_VERSION = 1
CLASSROOM_ZIP_EXT = ".stuai-classroom.zip"

_MAX_SEED_CHARS = 8000


def _utc_now_iso() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def _safe_filename(title: str) -> str:
    name = re.sub(r'[\\/:*?"<>|]+', "_", (title or "互动课堂").strip()) or "互动课堂"
    return name[:50]


def _truncate_text(value: Any, limit: int = _MAX_SEED_CHARS) -> str:
    text = str(value or "").strip()
    if len(text) <= limit:
        return text
    return text[: limit - 1] + "…"


def _sanitize_seed(seed: Optional[Dict[str, Any]]) -> Dict[str, Any]:
    if not isinstance(seed, dict):
        return {}
    out: Dict[str, Any] = {}
    for key in (
        "title",
        "subject",
        "description",
        "chapter_title",
        "study_suggestion",
        "key_points",
        "task_id",
        "course_id",
        "node_id",
    ):
        if key not in seed:
            continue
        val = seed.get(key)
        if key == "key_points" and isinstance(val, list):
            out[key] = [str(x).strip() for x in val if str(x).strip()][:12]
        elif isinstance(val, str):
            out[key] = _truncate_text(val, 2000 if key == "description" else 255)
        elif val is not None:
            out[key] = val
    # 大文本只留摘要，避免 ZIP 过大
    for key in ("markmap_markdown", "textbook_excerpt", "article_content"):
        if seed.get(key):
            out[key] = _truncate_text(seed.get(key), _MAX_SEED_CHARS)
    if isinstance(seed.get("concept_map"), dict):
        # 概念图可能很大：只保留节点标题列表
        cmap = seed["concept_map"]
        nodes = cmap.get("nodes") if isinstance(cmap.get("nodes"), list) else []
        titles = []
        for n in nodes[:40]:
            if isinstance(n, dict) and n.get("title"):
                titles.append(str(n["title"])[:80])
        out["concept_map_summary"] = titles
    return out


def build_classroom_zip_bytes(
    *,
    title: str,
    subject: Optional[str],
    source_type: str,
    source_scope_key: str,
    outline: Optional[Dict[str, Any]],
    scenes: List[Dict[str, Any]],
    seed: Optional[Dict[str, Any]] = None,
    session_id: Optional[str] = None,
) -> Tuple[bytes, str]:
    if not scenes:
        raise ValueError("课堂尚无场景，无法导出 ZIP")

    scene_types = sorted({str(s.get("type") or "") for s in scenes if isinstance(s, dict)})
    manifest = {
        "format": CLASSROOM_ZIP_FORMAT,
        "formatVersion": CLASSROOM_ZIP_VERSION,
        "exportedAt": _utc_now_iso(),
        "app": "StuAI",
        "title": title or "互动课堂",
        "subject": subject,
        "source_type": source_type,
        "source_scope_key": source_scope_key,
        "session_id": session_id,
        "sceneCount": len(scenes),
        "sceneTypes": [t for t in scene_types if t],
    }

    buf = io.BytesIO()
    with zipfile.ZipFile(buf, mode="w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr(
            "manifest.json",
            json.dumps(manifest, ensure_ascii=False, indent=2),
        )
        zf.writestr(
            "outline.json",
            json.dumps(outline or {}, ensure_ascii=False, indent=2),
        )
        zf.writestr(
            "scenes.json",
            json.dumps(scenes, ensure_ascii=False, indent=2),
        )
        zf.writestr(
            "seed.json",
            json.dumps(_sanitize_seed(seed), ensure_ascii=False, indent=2),
        )
        zf.writestr(
            "README.txt",
            (
                "StuAI 互动课堂包\n"
                f"格式：{CLASSROOM_ZIP_FORMAT} v{CLASSROOM_ZIP_VERSION}\n"
                "仅教师可在平台导入回灌；学生端无下载入口。\n"
                "包含：manifest.json / outline.json / scenes.json / seed.json\n"
            ),
        )

    filename = f"{_safe_filename(title)}{CLASSROOM_ZIP_EXT}"
    return buf.getvalue(), filename


def parse_classroom_zip_bytes(data: bytes) -> Dict[str, Any]:
    """解析并校验课堂 ZIP，返回 {manifest, outline, scenes, seed}。"""
    if not data or len(data) < 4 or data[:2] != b"PK":
        raise ValueError("不是有效的 ZIP 文件")

    try:
        zf = zipfile.ZipFile(io.BytesIO(data))
    except zipfile.BadZipFile as exc:
        raise ValueError("ZIP 损坏或无法打开") from exc

    names = set(zf.namelist())
    required = {"manifest.json", "scenes.json"}
    missing = required - names
    if missing:
        raise ValueError(f"课堂包缺少文件：{', '.join(sorted(missing))}")

    def _load(name: str, default: Any) -> Any:
        if name not in names:
            return default
        raw = zf.read(name).decode("utf-8")
        return json.loads(raw)

    try:
        manifest = _load("manifest.json", {})
        outline = _load("outline.json", {})
        scenes = _load("scenes.json", [])
        seed = _load("seed.json", {})
    except json.JSONDecodeError as exc:
        raise ValueError("课堂包 JSON 解析失败") from exc
    finally:
        zf.close()

    if not isinstance(manifest, dict):
        raise ValueError("manifest.json 格式无效")
    if str(manifest.get("format") or "") != CLASSROOM_ZIP_FORMAT:
        raise ValueError(
            f"不支持的课堂包格式：{manifest.get('format')!r}（期望 {CLASSROOM_ZIP_FORMAT}）"
        )
    try:
        ver = int(manifest.get("formatVersion") or 0)
    except (TypeError, ValueError):
        ver = 0
    if ver != CLASSROOM_ZIP_VERSION:
        raise ValueError(f"不支持的课堂包版本：{ver}（当前支持 v{CLASSROOM_ZIP_VERSION}）")

    if not isinstance(scenes, list) or not scenes:
        raise ValueError("scenes.json 为空或不是数组")
    if not all(isinstance(s, dict) and s.get("type") and s.get("id") for s in scenes):
        raise ValueError("scenes.json 中存在缺少 id/type 的场景")
    if not isinstance(outline, dict):
        outline = {}
    if not isinstance(seed, dict):
        seed = {}

    return {
        "manifest": manifest,
        "outline": outline,
        "scenes": scenes,
        "seed": seed,
    }

"""Optional MinerU PDF parsing (self-hosted /file_parse API)."""

from __future__ import annotations

import logging
import re
from pathlib import Path
from typing import Any, Dict, Tuple

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)

# 整本教材 PDF 可能很大；pipeline 解析较慢，给足超时并限制页数
# 笔记本 GPU 上约 1–2 页/分钟，40 页通常可在 10 分钟内完成，避免前端/Nginx 超时回退
MINERU_TIMEOUT_SECONDS = 900
MINERU_MAX_PAGES = 40


def mineru_configured() -> bool:
    base = (settings.pdf_mineru_base_url or "").strip()
    return bool(base)


def _sanitize_file_name(name: str) -> str:
    cleaned = re.sub(r"[^\w.\-]+", "_", name.strip()) or "document.pdf"
    if not cleaned.lower().endswith(".pdf"):
        cleaned = f"{cleaned}.pdf"
    return cleaned[:180]


def _extract_md_from_result(file_result: Dict[str, Any]) -> str:
    md = file_result.get("md_content") or file_result.get("markdown") or ""
    if isinstance(md, str) and md.strip():
        return md.strip()

    content_list = file_result.get("content_list")
    if isinstance(content_list, list):
        parts: list[str] = []
        for block in content_list:
            if not isinstance(block, dict):
                continue
            text = block.get("text") or block.get("content") or ""
            if isinstance(text, str) and text.strip():
                parts.append(text.strip())
        if parts:
            return "\n\n".join(parts)
    return ""


def extract_pdf_with_mineru(path: Path) -> Tuple[str, Dict[str, Any]]:
    """
    Parse PDF via MinerU self-hosted API (POST {base_url}/file_parse).
    Returns (markdown_text, meta). Raises on HTTP/parse errors.
    """
    base_url = (settings.pdf_mineru_base_url or "").strip().rstrip("/")
    if not base_url:
        raise RuntimeError("MinerU base URL 未配置")

    file_name = _sanitize_file_name(path.name)
    headers: Dict[str, str] = {}
    api_key = (settings.pdf_mineru_api_key or "").strip()
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"

    end_page_id = max(0, MINERU_MAX_PAGES - 1)
    data = {
        "parse_method": "auto",
        "backend": (settings.pdf_mineru_backend or "pipeline").strip() or "pipeline",
        "lang_list": "ch",
        "formula_enable": "true",
        "table_enable": "true",
        "return_md": "true",
        "return_content_list": "true",
        "return_images": "false",
        "start_page_id": "0",
        "end_page_id": str(end_page_id),
    }

    logger.info(
        "[MinerU] parsing %s via %s (pages 0-%s, backend=%s)",
        path.name,
        base_url,
        end_page_id,
        data["backend"],
    )

    timeout = httpx.Timeout(MINERU_TIMEOUT_SECONDS, connect=30.0)
    with httpx.Client(timeout=timeout) as client:
        with path.open("rb") as handle:
            files = {"files": (file_name, handle, "application/pdf")}
            response = client.post(
                f"{base_url}/file_parse",
                data=data,
                files=files,
                headers=headers,
            )

    if response.status_code >= 400:
        detail = response.text[:400] if response.text else response.reason_phrase
        raise RuntimeError(f"MinerU HTTP {response.status_code}: {detail}")

    payload = response.json()
    results = payload.get("results") if isinstance(payload, dict) else None
    if not isinstance(results, dict) or not results:
        raise RuntimeError("MinerU 响应缺少 results")

    file_result = results.get(file_name)
    if not isinstance(file_result, dict):
        first_key = next(iter(results.keys()), None)
        if first_key:
            logger.warning(
                "[MinerU] filename mismatch, using %s instead of %s",
                first_key,
                file_name,
            )
            file_result = results[first_key]
        else:
            raise RuntimeError("MinerU 未返回任何文件结果")

    md_text = _extract_md_from_result(file_result)
    meta: Dict[str, Any] = {
        "engine": "mineru",
        "parser": "mineru-self-hosted",
        "char_count": len(md_text),
        "used_ocr": False,
        "mineru_backend": data["backend"],
        "pages_requested": end_page_id + 1,
    }
    return md_text, meta

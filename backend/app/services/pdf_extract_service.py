"""Extract readable text from course PDFs (text layer first, per-page OCR fallback)."""

from __future__ import annotations

import logging
import re
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

logger = logging.getLogger(__name__)

MAX_TEXT_CHARS = 180_000
MAX_PAGES_TEXT = 120
MAX_PAGES_OCR = 80
# Align with downstream thin-source gate (~400) but accept shorter clean extracts.
MIN_ACCEPTABLE_CHARS = 200
MIN_PAGE_USABLE_CHARS = 28
# ~2.2 * 72dpi ≈ 158dpi — better for Chinese textbooks than 1.6x.
OCR_RENDER_SCALE = 2.2
OCR_MIN_CONFIDENCE = 0.45
TEXT_QUALITY_FLOOR = 0.32

_CID_TOKEN = re.compile(r"\(cid:\d+\)", re.IGNORECASE)
_CJK = re.compile(r"[\u4e00-\u9fff]")
_LATIN_NUM = re.compile(r"[A-Za-z0-9]")
_CONTROLISH = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")

_ocr_engine = None


def _clean_text(text: str) -> str:
    text = text.replace("\x00", " ")
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    text = re.sub(r"[^\S\n]{2,}", " ", text)
    text = text.strip()
    if not text:
        return ""
    # 进一步合并 PDF/OCR 碎行，提升后续切块与引用可读性
    try:
        from app.services.course_rag_service import make_textbook_readable

        return make_textbook_readable(text, max_chars=None)
    except Exception:
        return text


def textbook_text_quality(text: str) -> float:
    """
    Heuristic 0..1 score for whether extracted text looks like a real textbook.
    Low scores usually mean empty/garbled text layers or broken encodings.
    """
    raw = (text or "").strip()
    if not raw:
        return 0.0

    sample = raw[:12_000]
    length = len(sample)
    cjk = len(_CJK.findall(sample))
    latin = len(_LATIN_NUM.findall(sample))
    cid_hits = len(_CID_TOKEN.findall(sample))
    control_hits = len(_CONTROLISH.findall(sample))
    replacement = sample.count("\ufffd")
    # Very repetitive single-char dumps (common with broken extractors)
    unique_ratio = len(set(sample)) / max(1, length)

    score = 0.15
    cjk_ratio = cjk / max(1, length)
    script_ratio = (cjk + latin) / max(1, length)

    if cjk_ratio >= 0.12:
        score += 0.45
    elif cjk_ratio >= 0.04:
        score += 0.25
    elif script_ratio >= 0.45:
        # English / formula-heavy pages can still be usable
        score += 0.28
    else:
        score -= 0.15

    if unique_ratio >= 0.08:
        score += 0.15
    elif unique_ratio < 0.03:
        score -= 0.25

    if cid_hits:
        score -= min(0.45, 0.08 * cid_hits)
    if replacement:
        score -= min(0.35, 0.05 * replacement)
    if control_hits:
        score -= min(0.25, 0.02 * control_hits)

    # Long-ish extracts with almost no CJK and little latin are usually junk for StuAI
    if length >= 120 and cjk < 8 and latin < 40:
        score -= 0.35

    return max(0.0, min(1.0, score))


def is_usable_textbook_text(text: str, *, min_chars: int = MIN_ACCEPTABLE_CHARS) -> bool:
    cleaned = (text or "").strip()
    if len(cleaned) < min_chars:
        return False
    return textbook_text_quality(cleaned) >= TEXT_QUALITY_FLOOR


def _get_rapid_ocr():
    global _ocr_engine
    if _ocr_engine is not None:
        return _ocr_engine
    from rapidocr_onnxruntime import RapidOCR

    _ocr_engine = RapidOCR()
    return _ocr_engine


def _ocr_lines_sorted(result: Sequence[Any]) -> List[str]:
    """Order RapidOCR boxes roughly top-to-bottom, then left-to-right."""
    rows: List[Tuple[float, float, str]] = []
    for item in result or []:
        if not item or len(item) < 2:
            continue
        box, text = item[0], item[1]
        conf = float(item[2]) if len(item) > 2 and item[2] is not None else 1.0
        if conf < OCR_MIN_CONFIDENCE:
            continue
        line = str(text or "").strip()
        if not line:
            continue
        try:
            ys = [float(p[1]) for p in box]
            xs = [float(p[0]) for p in box]
            y_mid = sum(ys) / max(1, len(ys))
            x_mid = sum(xs) / max(1, len(xs))
        except Exception:
            y_mid, x_mid = float(len(rows)), 0.0
        rows.append((y_mid, x_mid, line))

    if not rows:
        return []

    # Band lines into rows (~12px at render scale) before sorting by x.
    rows.sort(key=lambda t: (round(t[0] / 12.0), t[1]))
    return [line for _, __, line in rows]


def extract_pdf_with_pypdf(path: Path, *, max_pages: int = MAX_PAGES_TEXT) -> str:
    try:
        from pypdf import PdfReader

        reader = PdfReader(str(path))
        chunks: list[str] = []
        for page in reader.pages[: min(len(reader.pages), max_pages)]:
            page_text = page.extract_text() or ""
            if page_text.strip():
                chunks.append(page_text.strip())
            if sum(len(c) for c in chunks) >= MAX_TEXT_CHARS:
                break
        return _clean_text("\n\n".join(chunks))
    except Exception as exc:
        logger.warning("[PDF] pypdf failed for %s: %s", path.name, exc)
        return ""


def extract_pdf_with_pymupdf(path: Path, *, max_pages: int = MAX_PAGES_TEXT) -> str:
    try:
        import fitz  # PyMuPDF
    except ImportError:
        return ""

    try:
        doc = fitz.open(str(path))
        chunks: list[str] = []
        for index, page in enumerate(doc):
            if index >= max_pages:
                break
            page_text = page.get_text("text") or ""
            if page_text.strip():
                chunks.append(page_text.strip())
            if sum(len(c) for c in chunks) >= MAX_TEXT_CHARS:
                break
        doc.close()
        return _clean_text("\n\n".join(chunks))
    except Exception as exc:
        logger.warning("[PDF] pymupdf failed for %s: %s", path.name, exc)
        return ""


def _ocr_pixmap_png(png_bytes: bytes) -> str:
    ocr = _get_rapid_ocr()
    result, _ = ocr(png_bytes)
    lines = _ocr_lines_sorted(result)
    return "\n".join(lines).strip()


def extract_pdf_with_ocr(path: Path, *, max_pages: int = MAX_PAGES_OCR) -> str:
    """OCR scanned pages via RapidOCR when text layer is empty/unusable."""
    try:
        import fitz  # PyMuPDF
        from rapidocr_onnxruntime import RapidOCR  # noqa: F401 — availability check
    except ImportError:
        logger.info("[PDF] OCR deps unavailable (pymupdf/rapidocr); skip OCR for %s", path.name)
        return ""

    try:
        doc = fitz.open(str(path))
        chunks: list[str] = []
        page_count = min(len(doc), max_pages)
        for index in range(page_count):
            page = doc[index]
            pix = page.get_pixmap(matrix=fitz.Matrix(OCR_RENDER_SCALE, OCR_RENDER_SCALE), alpha=False)
            page_text = _ocr_pixmap_png(pix.tobytes("png"))
            if page_text:
                chunks.append(page_text)
            if sum(len(c) for c in chunks) >= MAX_TEXT_CHARS:
                break
        doc.close()
        return _clean_text("\n\n".join(chunks))
    except Exception as exc:
        logger.warning("[PDF] OCR failed for %s: %s", path.name, exc)
        return ""


def extract_pdf_hybrid_pymupdf(path: Path) -> Tuple[str, Dict[str, Any]]:
    """
    Per-page hybrid: keep usable text-layer pages; OCR only thin/garbled pages.
    This fixes mixed PDFs and 'fake' text layers that previously skipped OCR entirely.
    """
    meta: Dict[str, Any] = {
        "engine": "hybrid",
        "used_ocr": False,
        "pages_total": 0,
        "pages_text": 0,
        "pages_ocr": 0,
        "pages_empty": 0,
        "ocr_available": True,
        "char_count": 0,
    }
    try:
        import fitz  # PyMuPDF
    except ImportError:
        meta["ocr_available"] = False
        meta["engine"] = "unavailable"
        return "", meta

    try:
        from rapidocr_onnxruntime import RapidOCR  # noqa: F401

        ocr_available = True
    except ImportError:
        ocr_available = False
        meta["ocr_available"] = False

    try:
        doc = fitz.open(str(path))
    except Exception as exc:
        logger.warning("[PDF] hybrid open failed for %s: %s", path.name, exc)
        meta["engine"] = "open_failed"
        return "", meta

    chunks: List[str] = []
    page_limit = min(len(doc), MAX_PAGES_TEXT)
    meta["pages_total"] = len(doc)

    try:
        for index in range(page_limit):
            page = doc[index]
            raw = (page.get_text("text") or "").strip()
            page_text = ""
            source = "empty"

            if is_usable_textbook_text(raw, min_chars=MIN_PAGE_USABLE_CHARS):
                page_text = raw
                source = "text"
                meta["pages_text"] += 1
            elif ocr_available and index < MAX_PAGES_OCR:
                try:
                    pix = page.get_pixmap(
                        matrix=fitz.Matrix(OCR_RENDER_SCALE, OCR_RENDER_SCALE),
                        alpha=False,
                    )
                    ocr_text = _ocr_pixmap_png(pix.tobytes("png"))
                    if is_usable_textbook_text(ocr_text, min_chars=MIN_PAGE_USABLE_CHARS) or (
                        ocr_text and len(ocr_text) >= MIN_PAGE_USABLE_CHARS * 2
                    ):
                        page_text = ocr_text
                        source = "ocr"
                        meta["pages_ocr"] += 1
                        meta["used_ocr"] = True
                    elif raw and textbook_text_quality(raw) >= textbook_text_quality(ocr_text or ""):
                        # Both weak — keep the less-bad text layer so we don't discard numbers/headers
                        page_text = raw
                        source = "text_weak"
                        meta["pages_text"] += 1
                    elif ocr_text:
                        page_text = ocr_text
                        source = "ocr_weak"
                        meta["pages_ocr"] += 1
                        meta["used_ocr"] = True
                except Exception as page_exc:
                    logger.warning("[PDF] page OCR failed %s p%s: %s", path.name, index + 1, page_exc)
                    if raw:
                        page_text = raw
                        source = "text_fallback"
                        meta["pages_text"] += 1
            elif raw:
                page_text = raw
                source = "text_no_ocr"
                meta["pages_text"] += 1

            if page_text.strip():
                chunks.append(page_text.strip())
            else:
                meta["pages_empty"] += 1

            if sum(len(c) for c in chunks) >= MAX_TEXT_CHARS:
                break
    finally:
        doc.close()

    text = _clean_text("\n\n".join(chunks))
    meta["char_count"] = len(text)
    if meta["pages_ocr"] and meta["pages_text"]:
        meta["engine"] = "hybrid"
    elif meta["pages_ocr"]:
        meta["engine"] = "rapidocr"
    elif meta["pages_text"]:
        meta["engine"] = "pymupdf"
    else:
        meta["engine"] = "empty"
    return text[:MAX_TEXT_CHARS], meta


def _try_mineru_extract(path: Path) -> Tuple[str, Dict[str, Any]]:
    from app.services.mineru_extract_service import extract_pdf_with_mineru, mineru_configured

    if not mineru_configured():
        return "", {"engine": "mineru_skipped", "reason": "not_configured"}

    try:
        text, mineru_meta = extract_pdf_with_mineru(path)
        cleaned = _clean_text(text)
        mineru_meta["file_name"] = path.name
        mineru_meta["char_count"] = len(cleaned)
        mineru_meta["quality"] = round(textbook_text_quality(cleaned), 3)
        return cleaned[:MAX_TEXT_CHARS], mineru_meta
    except Exception as exc:
        logger.warning("[PDF] MinerU failed for %s: %s", path.name, exc)
        return "", {"engine": "mineru_failed", "error": str(exc)[:200]}


def extract_pdf_text(path: Path) -> Tuple[str, Dict[str, Any]]:
    """
    Return (text, meta).
    Prefer MinerU when configured (provider auto/mineru); else per-page hybrid extraction.
    """
    from app.core.config import settings

    meta: Dict[str, Any] = {
        "file_name": path.name,
        "engine": None,
        "char_count": 0,
        "used_ocr": False,
    }

    provider = (settings.pdf_provider or "auto").strip().lower()
    if provider in {"auto", "mineru"}:
        mineru_text, mineru_meta = _try_mineru_extract(path)
        if is_usable_textbook_text(mineru_text):
            meta.update(mineru_meta)
            return mineru_text[:MAX_TEXT_CHARS], meta
        if provider == "mineru":
            merged = _clean_text(mineru_text or "")
            meta.update(mineru_meta)
            meta["char_count"] = len(merged)
            meta["engine"] = meta.get("engine") or "mineru_empty"
            return merged[:MAX_TEXT_CHARS], meta
        if mineru_meta.get("engine") == "mineru_failed":
            meta["mineru_fallback"] = mineru_meta.get("error")

    hybrid_text, hybrid_meta = extract_pdf_hybrid_pymupdf(path)
    if is_usable_textbook_text(hybrid_text):
        meta.update(hybrid_meta)
        meta["file_name"] = path.name
        return hybrid_text[:MAX_TEXT_CHARS], meta

    # Hybrid produced little/junk — try legacy whole-doc engines as a second pass.
    text = extract_pdf_with_pymupdf(path)
    if is_usable_textbook_text(text):
        meta.update({"engine": "pymupdf", "char_count": len(text), "used_ocr": False})
        return text[:MAX_TEXT_CHARS], meta

    text = extract_pdf_with_pypdf(path)
    if is_usable_textbook_text(text):
        meta.update({"engine": "pypdf", "char_count": len(text), "used_ocr": False})
        return text[:MAX_TEXT_CHARS], meta

    ocr_text = extract_pdf_with_ocr(path)
    if is_usable_textbook_text(ocr_text) or len(ocr_text.strip()) >= MIN_ACCEPTABLE_CHARS:
        meta.update({"engine": "rapidocr", "char_count": len(ocr_text), "used_ocr": True})
        return ocr_text[:MAX_TEXT_CHARS], meta

    # Return the best available fragment (hybrid preferred) rather than silently empty.
    candidates = [
        (textbook_text_quality(hybrid_text), len(hybrid_text or ""), hybrid_text, hybrid_meta),
        (textbook_text_quality(text), len(text or ""), text, {"engine": "pypdf", "used_ocr": False}),
        (textbook_text_quality(ocr_text), len(ocr_text or ""), ocr_text, {"engine": "rapidocr", "used_ocr": True}),
    ]
    candidates.sort(key=lambda item: (item[0], item[1]), reverse=True)
    best_score, _, best_text, best_meta = candidates[0]
    merged = _clean_text(best_text or "")
    meta.update(best_meta if isinstance(best_meta, dict) else {})
    meta.update(
        {
            "file_name": path.name,
            "char_count": len(merged),
            "quality": round(best_score, 3),
            "engine": meta.get("engine") or (best_meta.get("engine") if isinstance(best_meta, dict) else None) or "empty",
        }
    )
    if not merged:
        meta["engine"] = "empty"
    return merged[:MAX_TEXT_CHARS], meta

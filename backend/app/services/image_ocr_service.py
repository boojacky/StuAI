"""Lightweight image OCR for handwritten homework photos."""

from __future__ import annotations

import logging
from pathlib import Path
from typing import Optional

logger = logging.getLogger(__name__)


def ocr_image_file(path: Path) -> str:
    """Extract text from an image using RapidOCR when available."""
    try:
        from rapidocr_onnxruntime import RapidOCR
    except Exception:
        logger.info("[OCR] RapidOCR unavailable; skip image OCR for %s", path.name)
        return ""

    try:
        ocr = RapidOCR()
        result, _ = ocr(str(path))
        if not result:
            return ""
        lines = []
        for row in result:
            if not row or len(row) < 2:
                continue
            text = str(row[1] or "").strip()
            if text:
                lines.append(text)
        return "\n".join(lines).strip()
    except Exception as exc:
        logger.warning("[OCR] image OCR failed for %s: %s", path.name, exc)
        return ""


def ocr_image_bytes(data: bytes, *, suffix: str = ".png") -> str:
    import tempfile

    with tempfile.NamedTemporaryFile(suffix=suffix, delete=True) as tmp:
        tmp.write(data)
        tmp.flush()
        return ocr_image_file(Path(tmp.name))

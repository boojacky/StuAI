"""MinerU PDF extract (optional provider)."""
from unittest.mock import MagicMock, patch

import pytest

from app.services.mineru_extract_service import extract_pdf_with_mineru, mineru_configured
from app.services.pdf_extract_service import extract_pdf_text, is_usable_textbook_text


def test_mineru_configured_false_when_empty():
    with patch("app.services.mineru_extract_service.settings") as mock_settings:
        mock_settings.pdf_mineru_base_url = ""
        assert mineru_configured() is False


def test_extract_pdf_with_mineru_parses_md_content(tmp_path):
    pdf_path = tmp_path / "sample.pdf"
    pdf_path.write_bytes(b"%PDF-1.4 fake")

    fake_response = MagicMock()
    fake_response.status_code = 200
    fake_response.json.return_value = {
        "results": {
            "sample.pdf": {
                "md_content": "第一章 函数与方程\n\n这是教材正文，包含足够的中文内容用于质量检测。",
            }
        }
    }

    mock_client = MagicMock()
    mock_client.__enter__.return_value = mock_client
    mock_client.post.return_value = fake_response

    with patch("app.services.mineru_extract_service.settings") as mock_settings:
        mock_settings.pdf_mineru_base_url = "http://127.0.0.1:9000"
        mock_settings.pdf_mineru_api_key = ""
        mock_settings.pdf_mineru_backend = "pipeline"
        with patch("app.services.mineru_extract_service.httpx.Client", return_value=mock_client):
            text, meta = extract_pdf_with_mineru(pdf_path)

    assert "函数与方程" in text
    assert meta["engine"] == "mineru"


def test_extract_pdf_text_prefers_mineru_when_usable(tmp_path):
    pdf_path = tmp_path / "book.pdf"
    pdf_path.write_bytes(b"%PDF fake")

    good_text = "高中数学教材节选。" * 30
    with patch("app.services.pdf_extract_service._try_mineru_extract") as mock_mineru:
        mock_mineru.return_value = (good_text, {"engine": "mineru", "char_count": len(good_text)})
        with patch("app.core.config.settings") as mock_settings:
            mock_settings.pdf_provider = "auto"
            text, meta = extract_pdf_text(pdf_path)

    assert is_usable_textbook_text(text)
    assert meta["engine"] == "mineru"
    mock_mineru.assert_called_once()

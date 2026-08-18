"""Unit tests for textbook PDF text-quality heuristics (no real PDF/OCR required)."""

from __future__ import annotations

from app.services.pdf_extract_service import (
    is_usable_textbook_text,
    textbook_text_quality,
)


def test_quality_high_for_chinese_textbook_snippet():
    text = (
        "第一章 小数乘法\n"
        "做一做\n"
        "例1 买3支钢笔，每支8.5元，一共需要多少元？\n"
        "列式：8.5×3=25.5（元）\n"
        "练一练\n"
        "1. 计算：2.4×5  3.6×4  0.75×8\n"
        "整理和复习\n"
        "小数乘整数时，先按照整数乘法计算，再点上小数点。\n"
    ) * 3
    assert textbook_text_quality(text) >= 0.5
    assert is_usable_textbook_text(text)


def test_quality_low_for_cid_garbage():
    text = " ".join(f"(cid:{i})" for i in range(80))
    assert textbook_text_quality(text) < 0.32
    assert not is_usable_textbook_text(text)


def test_quality_low_for_short_or_empty():
    assert textbook_text_quality("") == 0.0
    assert not is_usable_textbook_text("短")
    assert not is_usable_textbook_text("abc " * 10)


def test_quality_accepts_formula_heavy_english():
    text = (
        "Chapter 2 Random Variables\n"
        "Let X be a discrete random variable with pmf p(x). "
        "The expectation is E[X] = sum x p(x). "
        "Variance Var(X) = E[X^2] - (E[X])^2. "
        "Common distributions include Bernoulli, Binomial, and Poisson.\n"
    ) * 4
    assert textbook_text_quality(text) >= 0.32
    assert is_usable_textbook_text(text)


def test_ocr_line_sort_order():
    from app.services.pdf_extract_service import _ocr_lines_sorted

    # Two rows: top row "例1", bottom row "答案"
    result = [
        [[[100, 80], [140, 80], [140, 100], [100, 100]], "右", 0.9],
        [[[10, 80], [50, 80], [50, 100], [10, 100]], "左", 0.95],
        [[[10, 200], [80, 200], [80, 220], [10, 220]], "下一行", 0.92],
    ]
    assert _ocr_lines_sorted(result) == ["左", "右", "下一行"]


def test_low_confidence_ocr_filtered():
    from app.services.pdf_extract_service import _ocr_lines_sorted

    result = [
        [[[10, 10], [40, 10], [40, 30], [10, 30]], "保留", 0.9],
        [[[10, 50], [40, 50], [40, 70], [10, 70]], "丢弃", 0.1],
    ]
    assert _ocr_lines_sorted(result) == ["保留"]

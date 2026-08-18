"""Thin chapter content detector — import inside tests that run in container/venv."""


def test_boilerplate_fallback_is_thin():
    from app.services.course_generation_service import is_thin_chapter_content

    content = (
        "## 学习导入\n"
        "本章对应教材「随机变量及其分布」。重点不是背目录，而是把定义、条件与计算打通。\n\n"
        "## 核心知识点\n"
        "- **随机变量与分布函数**：明确概念、符号、适用条件与常见变形。\n"
    )
    assert is_thin_chapter_content(content) is True


def test_rich_fallback_is_not_thin():
    from app.services.course_generation_service import (
        build_rich_chapter_fallback,
        is_thin_chapter_content,
    )

    content = build_rich_chapter_fallback("第二章 随机变量及其分布")
    assert "明确概念、符号、适用条件与常见变形" not in content
    assert "$$" in content
    assert is_thin_chapter_content(content) is False

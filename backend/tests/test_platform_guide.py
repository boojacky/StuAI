"""platform_guide 平台自述与页面目录测试"""
from app.core.platform_guide import PAGE_CATALOG, PLATFORM_GUIDE, build_platform_context


def test_platform_guide_is_subject_agnostic():
    """平台介绍不应绑定具体学科（课程内容会随上线主题变化）。"""
    assert "数学" not in PLATFORM_GUIDE
    assert "StuAI" in PLATFORM_GUIDE


def test_build_platform_context_without_page():
    block = build_platform_context(None)
    assert "平台介绍" in block
    assert "- 页面：" not in block


def test_build_platform_context_with_known_page():
    block = build_platform_context("dashboard")
    assert "平台介绍" in block
    assert "- 页面：" in block
    assert "学习主页" in block


def test_build_platform_context_with_unknown_page():
    block = build_platform_context("does_not_exist")
    assert "平台介绍" in block
    assert "- 页面：" not in block


def test_page_catalog_covers_main_pages():
    for key in ("dashboard", "courses", "course_detail", "chapter", "classroom", "practice"):
        assert key in PAGE_CATALOG
        assert PAGE_CATALOG[key]["label"]
        assert PAGE_CATALOG[key]["description"]

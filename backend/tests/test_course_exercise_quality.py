"""章节练习质量规则单测（不调用真实 LLM）。"""

from app.services.course_generation_service import (
    _exercise_passes_quality,
    _infer_audience_band,
    _normalize_exercise,
    normalize_exercises,
)


def test_infer_audience_primary_from_textbook_title():
    assert _infer_audience_band("义务教育教科书·数学五年级上册") == "primary"


def test_mcq_requires_explanation():
    item = {
        "item_type": "mcq",
        "stem": "关于小数乘法，下列说法正确的是？",
        "options": [
            {"label": "A", "text": "先算整数再点小数点", "is_correct": True},
            {"label": "B", "text": "小数点可以随便点", "is_correct": False},
            {"label": "C", "text": "不用看因数位数", "is_correct": False},
            {"label": "D", "text": "结果一定是整数", "is_correct": False},
        ],
        "answer_key": "A",
        "explanation": "",
    }
    assert _exercise_passes_quality(item) is False


def test_fill_blank_requires_blank_token_or_normalize_adds_it():
    raw = {
        "item_type": "fill_blank",
        "stem": "2.5×4 的积是",
        "answer_key": "10",
        "rubric": "计算正确",
        "explanation": "先把 2.5 看成 25，乘 4 得 100，再点一位小数得 10。",
    }
    normalized = _normalize_exercise(raw)
    assert normalized is not None
    assert "______" in normalized["stem"]


def test_short_answer_requires_rubric():
    item = {
        "item_type": "short_answer",
        "stem": "简述小数乘法的积的小数位数如何确定。",
        "answer_key": "看因数小数位数之和",
        "rubric": "",
        "explanation": "积的小数位数等于各因数小数位数之和。",
    }
    # normalize 会用 explanation 兜底 rubric
    normalized = _normalize_exercise(item)
    assert normalized is not None
    assert normalized["rubric"]


def test_normalize_exercises_dedupes_similar_stems():
    exercises = [
        {
            "item_type": "mcq",
            "stem": "关于小数乘法，下列说法正确的是？",
            "options": [
                {"label": "A", "text": "先按整数乘", "is_correct": True},
                {"label": "B", "text": "随便点小数点", "is_correct": False},
                {"label": "C", "text": "不用算", "is_correct": False},
                {"label": "D", "text": "结果总是更大", "is_correct": False},
            ],
            "answer_key": "A",
            "explanation": "先按整数乘法计算，再根据因数小数位数确定积的小数点位置。",
        },
        {
            "item_type": "mcq",
            "stem": "关于小数乘法，下列说法正确的是？",
            "options": [
                {"label": "A", "text": "先按整数乘", "is_correct": True},
                {"label": "B", "text": "随便点小数点", "is_correct": False},
                {"label": "C", "text": "不用算", "is_correct": False},
                {"label": "D", "text": "结果总是更大", "is_correct": False},
            ],
            "answer_key": "A",
            "explanation": "重复题应被去重。先按整数乘法计算再定点。",
        },
        {
            "item_type": "fill_blank",
            "stem": "0.8×0.5=______。",
            "answer_key": "0.4",
            "rubric": "积正确",
            "explanation": "两位小数相乘，积有两位小数：0.40，写作 0.4。",
        },
        {
            "item_type": "fill_blank",
            "stem": "1.2×3=______。",
            "answer_key": "3.6",
            "rubric": "积正确",
            "explanation": "先算 12×3=36，再点一位小数得 3.6。",
        },
        {
            "item_type": "short_answer",
            "stem": "举例说明积比因数小的情况。",
            "answer_key": "例如 0.2×0.3=0.06，积小于每个因数。",
            "rubric": "举例正确并说明原因",
            "explanation": "当一个因数小于 1 时，积可能比另一个因数小。",
        },
        {
            "item_type": "short_answer",
            "stem": "怎样检验小数乘法计算是否正确？",
            "answer_key": "可用估算或改写成分数乘法验算。",
            "rubric": "方法合理",
            "explanation": "估算数量级或用分数乘法对照，可发现小数点错位。",
        },
    ]
    result = normalize_exercises(exercises, chapter_title="小数乘法", snippet="小数乘法")
    stems = [item["stem"] for item in result]
    assert stems.count("关于小数乘法，下列说法正确的是？") == 1
    assert len(result) >= 5


def test_normalize_rejects_placeholder_and_reports_missing():
    from app.services.course_generation_service import normalize_exercises_with_quota

    raw = [
        {
            "item_type": "mcq",
            "stem": "【进阶补4】结合「小数乘法」完成本题练习。",
            "options": [
                {"label": "A", "text": "占位", "is_correct": True},
                {"label": "B", "text": "x", "is_correct": False},
                {"label": "C", "text": "y", "is_correct": False},
                {"label": "D", "text": "z", "is_correct": False},
            ],
            "answer_key": "A",
            "explanation": "这是占位假题，应被丢弃。",
        },
        {
            "item_type": "fill_blank",
            "stem": "2.5×4=______。",
            "answer_key": "10",
            "rubric": "积正确",
            "explanation": "先算整数再定点得 10。",
            "difficulty": 1,
        },
    ]
    report = normalize_exercises_with_quota(
        raw,
        chapter_title="小数乘法",
        snippet="小数乘法",
        allowed_types=["mcq", "fill_blank"],
        enforce_min_types=False,
    )
    assert all("补" not in str(x.get("stem") or "") for x in report.exercises)
    assert report.is_valid is False
    assert any(m.item_type == "mcq" for m in report.missing)
    assert any(m.difficulty_label == "进阶" for m in report.missing)


def test_classic_templates_block_for_decimal_mul():
    from app.services.course_generation_service import _classic_templates_block

    block = _classic_templates_block(
        "小数乘法",
        ["小数乘整数", "积的小数位数"],
        item_type="fill_blank",
        difficulty=1,
    )
    assert "经典题型参考" in block
    assert "积的小数位数" in block or "竖式" in block
    assert "苹果" in block  # 明确禁止提示仍可出现在参考里
    assert "直接计算" in block


def test_adapt_types_shrinks_when_grounding_thin():
    from app.services.course_generation_service import adapt_exercise_types_for_grounding

    types = ["mcq", "essay", "coding", "drawing", "fill_blank"]
    adapted = adapt_exercise_types_for_grounding(
        types,
        grounding_text="短",
        key_points=["小数乘法"],
        chapter_title="小数乘法",
    )
    assert "essay" not in adapted
    assert "coding" not in adapted
    assert len(adapted) <= 2


def test_adapt_types_drops_heavy_on_medium_grounding():
    from app.services.course_generation_service import adapt_exercise_types_for_grounding

    blob = "小数乘法。" * 40  # ~280+ chars but < 900
    adapted = adapt_exercise_types_for_grounding(
        ["mcq", "essay", "fill_blank", "short_answer"],
        grounding_text=blob,
        key_points=["小数乘整数", "小数乘小数"],
        chapter_title="小数乘法",
    )
    assert "essay" not in adapted
    assert "mcq" in adapted
    assert "fill_blank" in adapted


def test_scenario_fingerprint_collapses_fill_and_short_same_story():
    from app.services.course_generation_service import (
        _dedupe_by_scenario,
        _scenario_fingerprint,
    )

    fill = "人的嗅觉细胞约有0.049亿个，狗的嗅觉细胞个数是人的45倍，狗约有______亿个嗅觉细胞。(得数保留一位小数)"
    short = (
        "人的嗅觉细胞约有0.049亿个，狗的嗅觉细胞个数是人的45倍。"
        "狗约有多少亿个嗅觉细胞？（得数保留一位小数）请写出计算过程。"
    )
    assert _scenario_fingerprint(fill) == _scenario_fingerprint(short)
    kept = _dedupe_by_scenario(
        [
            {"item_type": "fill_blank", "stem": fill, "difficulty": 1},
            {"item_type": "short_answer", "stem": short, "difficulty": 2},
        ],
        max_per_scenario=1,
    )
    assert len(kept) == 1
    assert kept[0]["item_type"] == "short_answer"


def test_reject_textbook_example_copy_and_shallow_intermediate():
    from app.services.course_generation_service import (
        _is_shallow_single_multiply_story,
        _stem_overlaps_textbook_example,
    )

    stem = "人的嗅觉细胞约有0.049亿个，狗的嗅觉细胞个数是人的45倍，狗约有______亿个嗅觉细胞。"
    snip = "例2 人的嗅觉细胞约有0.049亿个，狗的嗅觉细胞个数是人的45倍。狗约有多少亿个嗅觉细胞？"
    assert _stem_overlaps_textbook_example(stem, [snip]) is True
    assert _is_shallow_single_multiply_story(stem) is True
    assert (
        _is_shallow_single_multiply_story(
            "先算出 0.8×3.5，再把结果保留一位小数，并说明四舍五入的理由。"
        )
        is False
    )


def test_apple_shopping_trope_deduped_to_one():
    from app.services.course_generation_service import _dedupe_by_story_trope, _story_trope_key

    a = "每千克苹果4.5元，买3千克需要多少元？"
    b = "妈妈在超市买了2.5千克苹果，每千克苹果的售价是8.4元。妈妈一共要付多少元？请列竖式计算。"
    assert _story_trope_key(a) == "trope:apple_shopping"
    assert _story_trope_key(b) == "trope:apple_shopping"
    kept = _dedupe_by_story_trope(
        [
            {"item_type": "mcq", "stem": a, "difficulty": 1},
            {"item_type": "short_answer", "stem": b, "difficulty": 2},
        ]
    )
    assert len(kept) == 1
    assert "苹果" in kept[0]["stem"]

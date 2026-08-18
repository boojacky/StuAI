"""interactive classroom normalize helpers"""
from app.services.interactive_classroom_service import (
    build_source_scope_key,
    normalize_outline,
    normalize_scenes,
)


def test_build_source_scope_key_concept_and_course():
    assert (
        build_source_scope_key(
            source_type="concept_task",
            concept_scope_key="concept_learning:p1:v1:c1:t1",
        )
        == "classroom:concept:concept_learning:p1:v1:c1:t1"
    )
    assert (
        build_source_scope_key(source_type="course_concept", course_id="c1", node_id="n1")
        == "classroom:course:c1:node:n1"
    )


def test_parse_json_object_tolerates_trailing_extra_data():
    from app.services.interactive_classroom_service import parse_json_object

    payload = parse_json_object(
        '{\n  "course_title": "三视图的概念",\n  "scenes": []\n}\n'
        "以上是完整大纲，可直接使用。\n再附一段说明。"
    )
    assert payload["course_title"] == "三视图的概念"
    assert payload["scenes"] == []


def test_parse_json_object_from_fenced_block_with_trailing_text():
    from app.services.interactive_classroom_service import parse_json_object

    payload = parse_json_object(
        "```json\n{\"a\": 1}\n```\nExtra commentary that used to break json.loads"
    )
    assert payload == {"a": 1}


def test_parse_json_object_repairs_truncated_json():
    from app.services.interactive_classroom_service import parse_json_object

    # max_tokens 截断：字符串未收尾 + 括号未闭合
    truncated = '{"scenes": [{"id": "s1", "type": "slide", "bullets": ["毫米用于很短的'
    payload = parse_json_object(truncated)
    assert payload["scenes"][0]["id"] == "s1"
    assert payload["scenes"][0]["bullets"][0] == "毫米用于很短的"


def test_parse_json_object_escapes_bare_newlines_in_strings():
    from app.services.interactive_classroom_service import parse_json_object

    # 字符串里裸写换行（JSON 非法控制字符）
    raw = '{"title": "第一行\n第二行", "n": 1}'
    payload = parse_json_object(raw)
    assert payload["title"] == "第一行\n第二行"
    assert payload["n"] == 1


def test_parse_json_object_empty_output_raises():
    import pytest

    from app.services.interactive_classroom_service import parse_json_object

    with pytest.raises(ValueError):
        parse_json_object("")


def test_normalize_outline_adds_quiz_when_missing():
    outline = normalize_outline(
        {
            "course_title": "递归入门",
            "scenes": [
                {"id": "s1", "type": "slide", "title": "什么是递归", "goal": "建立直觉"},
            ],
        },
        fallback_title="fallback",
    )
    assert outline["course_title"] == "递归入门"
    assert any(s["type"] == "quiz" for s in outline["scenes"])
    assert outline["scenes"][0]["type"] != "quiz"


def test_apply_outline_fallbacks_caps_interactive_and_quiz_not_first():
    from app.services.interactive_classroom_service import apply_outline_fallbacks

    scenes = apply_outline_fallbacks(
        [
            {"id": "q", "type": "quiz", "title": "测", "goal": "g", "estimated_minutes": 2},
            {"id": "d1", "type": "diagram", "title": "图1", "goal": "g", "estimated_minutes": 2},
            {"id": "d2", "type": "diagram", "title": "图2", "goal": "g", "estimated_minutes": 2},
            {"id": "d3", "type": "simulation", "title": "模", "goal": "g", "estimated_minutes": 2},
        ]
    )
    assert scenes[0]["type"] == "slide"
    assert sum(1 for s in scenes if s["type"] == "quiz") == 1
    assert sum(1 for s in scenes if s["type"] in {"diagram", "simulation"}) <= 2


def test_validate_scenes_quality_rejects_weak_quiz():
    from app.services.interactive_classroom_service import validate_scenes_quality

    issues = validate_scenes_quality(
        [
            {
                "id": "s1",
                "type": "slide",
                "title": "A",
                "bullets": ["点1", "点2"],
            },
            {
                "id": "s2",
                "type": "quiz",
                "title": "B",
                "questions": [
                    {
                        "id": "q1",
                        "type": "single",
                        "question": "请回顾：本课",
                        "options": [
                            {"label": "A", "text": "我已掌握核心概念"},
                            {"label": "B", "text": "仍需再看一遍讲解"},
                        ],
                        "answer": ["A"],
                        "analysis": "x",
                    }
                ],
            },
        ]
    )
    assert any("有效题目" in x for x in issues)


def test_offtopic_simulation_is_demoted_for_cube_lesson():
    from app.services.interactive_classroom_service import (
        demote_ungrounded_simulations,
        simulation_is_grounded,
        validate_scenes_quality,
    )

    seed = {
        "title": "正方体的面、棱、顶点特征",
        "chapter_title": "长方体和正方体",
        "key_points": ["正方体有6个完全相同的正方形面", "12条棱长度相等", "8个顶点"],
    }
    offtopic = {
        "id": "s2",
        "type": "simulation",
        "title": "抛体运动",
        "concept": "研究物体斜抛轨迹",
        "description": "调节初速度与角度",
        "grounded_key_point": "抛体射程公式",
        "variables": [{"name": "v", "label": "初速度", "min": 1, "max": 10, "default": 5, "unit": ""}],
        "derived_outputs": [{"name": "r", "label": "射程", "expression": "v*v", "unit": ""}],
        "observation_prompt": "观察射程变化",
    }
    assert simulation_is_grounded(offtopic, seed) is False
    issues = validate_scenes_quality(
        [
            {"id": "s1", "type": "slide", "title": "引入", "bullets": ["面", "棱"]},
            offtopic,
            {
                "id": "s3",
                "type": "quiz",
                "title": "测",
                "questions": [
                    {
                        "id": "q1",
                        "type": "single",
                        "question": "正方体有几个面？",
                        "options": [{"label": "A", "text": "6"}, {"label": "B", "text": "8"}],
                        "answer": ["A"],
                        "analysis": "六个面",
                    },
                    {
                        "id": "q2",
                        "type": "single",
                        "question": "正方体有几条棱？",
                        "options": [{"label": "A", "text": "12"}, {"label": "B", "text": "6"}],
                        "answer": ["A"],
                        "analysis": "十二条棱",
                    },
                ],
            },
        ],
        seed=seed,
    )
    assert any("不匹配" in x for x in issues)

    demoted = demote_ungrounded_simulations([offtopic], seed)
    assert demoted[0]["type"] == "slide"
    assert demoted[0]["bullets"]


def test_grounded_simulation_for_expectation_is_kept():
    from app.services.interactive_classroom_service import simulation_is_grounded

    seed = {
        "title": "二项分布的期望",
        "key_points": ["二项分布期望 E=np", "n 为试验次数", "p 为成功概率"],
    }
    sim = {
        "type": "simulation",
        "title": "调节 n 与 p 看期望",
        "concept": "验证二项分布期望 E=np",
        "grounded_key_point": "二项分布期望 E=np",
        "description": "固定 p 增大 n",
        "variables": [
            {"name": "n", "label": "试验次数", "min": 1, "max": 20, "default": 10},
            {"name": "p", "label": "成功概率", "min": 0, "max": 1, "default": 0.5},
        ],
        "observation_prompt": "期望是否约等于 n*p",
    }
    assert simulation_is_grounded(sim, seed) is True


def test_validate_scenes_quality_rejects_single_var_echo():
    from app.services.interactive_classroom_service import (
        _is_single_var_echo,
        validate_scenes_quality,
    )

    # 恒等变形都应判为单变量原样回显
    for expr in ("x", "(x)", "x*1", "1*x", "x/1", "x+0", "0+x", "x-0", "x^1", "x * 1"):
        assert _is_single_var_echo(expr, {"x"}) is True, expr
    # 真实换算 / 多变量运算不应误判
    for expr in ("x*10", "x/10", "x+x", "x*x", "p*n", "n*p*(1-p)", "42"):
        assert _is_single_var_echo(expr, {"x", "p", "n"}) is False, expr

    def _sim(expression):
        return {
            "id": "s2",
            "type": "simulation",
            "title": "长度单位匹配模拟",
            "concept": "换算",
            "grounded_key_point": "长度单位换算",
            "variables": [{"name": "cm", "label": "厘米", "min": 1, "max": 100, "default": 10, "unit": "cm"}],
            "derived_outputs": [{"name": "y", "label": "结果", "expression": expression, "unit": ""}],
        }

    seed = {"title": "长度单位换算", "key_points": ["1分米=10厘米", "1米=100厘米"]}
    base = [
        {"id": "s1", "type": "slide", "title": "引入", "bullets": ["厘米", "分米"]},
        {
            "id": "s3",
            "type": "quiz",
            "title": "测",
            "questions": [
                {
                    "id": "q1",
                    "type": "single",
                    "question": "1 分米等于多少厘米？",
                    "options": [{"label": "A", "text": "10"}, {"label": "B", "text": "100"}],
                    "answer": ["A"],
                    "analysis": "1 分米 = 10 厘米",
                },
                {
                    "id": "q2",
                    "type": "single",
                    "question": "1 米等于多少厘米？",
                    "options": [{"label": "A", "text": "100"}, {"label": "B", "text": "10"}],
                    "answer": ["A"],
                    "analysis": "1 米 = 100 厘米",
                },
            ],
        },
    ]

    echo_issues = validate_scenes_quality([base[0], _sim("cm"), base[1]], seed=seed)
    assert any("单变量原样回显" in x for x in echo_issues)

    real_issues = validate_scenes_quality([base[0], _sim("cm/10"), base[1]], seed=seed)
    assert not any("单变量原样回显" in x for x in real_issues)


def test_normalize_scenes_keeps_outline_order():
    outline = {
        "course_title": "demo",
        "scenes": [
            {"id": "s1", "type": "slide", "title": "A", "goal": "", "estimated_minutes": 2},
            {"id": "s2", "type": "quiz", "title": "B", "goal": "", "estimated_minutes": 2},
        ],
    }
    scenes = normalize_scenes(
        {
            "scenes": [
                {
                    "id": "s2",
                    "type": "quiz",
                    "title": "B",
                    "questions": [
                        {
                            "id": "q1",
                            "type": "single",
                            "question": "1+1=?",
                            "options": [
                                {"label": "A", "text": "2"},
                                {"label": "B", "text": "3"},
                            ],
                            "answer": ["A"],
                            "analysis": "基础算术",
                        }
                    ],
                },
                {
                    "id": "s1",
                    "type": "slide",
                    "title": "A",
                    "bullets": ["点1"],
                    "speaker_notes": "讲解",
                    "key_formula": None,
                },
            ]
        },
        outline,
    )
    assert [s["id"] for s in scenes] == ["s1", "s2"]
    assert scenes[0]["type"] == "slide"
    assert scenes[1]["type"] == "quiz"


def test_normalize_scenes_diagram_and_simulation():
    outline = {
        "course_title": "demo",
        "scenes": [
            {"id": "s1", "type": "diagram", "title": "关系图", "goal": "理清概念", "estimated_minutes": 2},
            {"id": "s2", "type": "simulation", "title": "模拟", "goal": "观察变化", "estimated_minutes": 2},
        ],
    }
    scenes = normalize_scenes(
        {
            "scenes": [
                {
                    "id": "s1",
                    "type": "diagram",
                    "title": "关系图",
                    "description": "概念之间的联系",
                    "layout": "flowchart",
                    "nodes": [
                        {"id": "n1", "label": "输入", "details": "起始量"},
                        {"id": "n2", "label": "输出"},
                    ],
                    "edges": [
                        {"from": "n1", "to": "n2", "label": "映射"},
                        {"from": "n1", "to": "missing", "label": "坏边"},
                    ],
                    "reveal_order": ["n2", "n1"],
                },
                {
                    "id": "s2",
                    "type": "simulation",
                    "title": "模拟",
                    "concept": "速度",
                    "description": "调节速度观察位移",
                    "variables": [
                        {"name": "v", "label": "速度", "min": 0, "max": 10, "default": 5, "unit": "m/s"},
                        {"name": "t", "label": "时间", "min": 0, "max": 10, "default": 2, "unit": "s"},
                    ],
                    "formula_hint": "$s=vt$",
                    "derived_outputs": [
                        {"name": "s", "label": "位移", "expression": "v*t", "unit": "m"}
                    ],
                    "presets": [{"name": "匀速", "values": {"v": 3, "t": 4}}],
                    "observation_prompt": "记录速度与位移关系",
                },
            ]
        },
        outline,
    )
    assert scenes[0]["type"] == "diagram"
    assert len(scenes[0]["nodes"]) == 2
    assert len(scenes[0]["edges"]) == 1
    assert scenes[0]["reveal_order"] == ["n2", "n1"]
    assert scenes[0]["nodes"][0]["details"] == "起始量"
    assert scenes[1]["type"] == "simulation"
    assert scenes[1]["variables"][0]["name"] == "v"
    assert scenes[1]["derived_outputs"][0]["expression"] == "v*t"
    assert scenes[1]["presets"][0]["name"] == "匀速"
    assert scenes[1]["chart"]["type"] in {"curve", "histogram"}
    assert scenes[1]["chart"]["x_variable"] == "t"
    assert scenes[1]["chart"]["y_output"] == "s"


def test_normalize_simulation_does_not_inject_single_var_echo():
    outline = {
        "course_title": "demo",
        "scenes": [
            {"id": "s1", "type": "simulation", "title": "模拟", "goal": "", "estimated_minutes": 2},
        ],
    }
    scenes = normalize_scenes(
        {
            "scenes": [
                {
                    "id": "s1",
                    "type": "simulation",
                    "title": "模拟",
                    "concept": "x",
                    "variables": [
                        {"name": "x", "label": "x", "min": 0, "max": 1, "default": 0.5, "unit": ""}
                    ],
                }
            ]
        },
        outline,
    )
    # 缺失 derived_outputs 时不再注入单变量回显，交给质量门报「缺少可计算输出」
    assert scenes[0]["derived_outputs"] == []
    assert scenes[0]["observation_prompt"]
    assert scenes[0]["chart"]["x_variable"] == "x"
    assert scenes[0]["chart"]["type"] == "curve"


def test_normalize_simulation_chart_histogram_for_discrete_axis():
    outline = {
        "course_title": "demo",
        "scenes": [
            {"id": "s1", "type": "simulation", "title": "二项", "goal": "", "estimated_minutes": 2},
        ],
    }
    scenes = normalize_scenes(
        {
            "scenes": [
                {
                    "id": "s1",
                    "type": "simulation",
                    "title": "二项",
                    "concept": "质量函数示意",
                    "variables": [
                        {"name": "k", "label": "取值", "min": 0, "max": 10, "default": 3, "unit": ""},
                        {"name": "p", "label": "概率", "min": 0.1, "max": 0.9, "default": 0.5, "unit": ""},
                    ],
                    "derived_outputs": [
                        {"name": "y", "label": "示意值", "expression": "p*k", "unit": ""}
                    ],
                }
            ]
        },
        outline,
    )
    assert scenes[0]["chart"]["type"] == "histogram"
    assert scenes[0]["chart"]["x_variable"] == "k"


def test_normalize_outline_caps_interactive_scenes():
    outline = normalize_outline(
        {
            "course_title": "过多互动",
            "scenes": [
                {"id": "s1", "type": "slide", "title": "引入"},
                {"id": "s2", "type": "diagram", "title": "图1", "diagram_type": "flowchart"},
                {"id": "s3", "type": "simulation", "title": "模拟1", "key_variables": ["p"]},
                {"id": "s4", "type": "diagram", "title": "图2"},
                {"id": "s5", "type": "quiz", "title": "测", "quiz_config": {"question_count": 2, "difficulty": "easy"}},
            ],
        },
        fallback_title="fallback",
    )
    interactive = [s for s in outline["scenes"] if s["type"] in {"diagram", "simulation"}]
    assert len(interactive) <= 2
    assert outline["scenes"][-1]["type"] == "quiz" or any(s["type"] == "quiz" for s in outline["scenes"])

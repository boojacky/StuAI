"""classroom PPTX export unit checks"""
from app.services.classroom_pptx_export import build_classroom_pptx_bytes, _strip_math_delimiters


def test_strip_math_delimiters():
    assert _strip_math_delimiters("分布律 $P\\{X=k\\}$ 成立") == "分布律 P\\{X=k\\} 成立"
    assert "sum" in _strip_math_delimiters("$$\\sum_{k=1}^{n} p_k=1$$")


def test_build_classroom_pptx_bytes_contains_pptx_zip():
    data, filename = build_classroom_pptx_bytes(
        title="第二章 随机变量",
        subject="概率论",
        scenes=[
            {
                "id": "s1",
                "type": "slide",
                "title": "分布函数",
                "bullets": ["定义 $F(x)=P\\{X\\leqslant x\\}$", "右连续"],
                "speaker_notes": "强调定义域",
                "key_formula": "$F(x)=P\\{X\\leqslant x\\}$",
            },
            {
                "id": "s2",
                "type": "quiz",
                "title": "检测",
                "questions": [
                    {
                        "id": "q1",
                        "type": "single",
                        "question": "分布函数取值范围？",
                        "options": [
                            {"label": "A", "text": "$[0,1]$"},
                            {"label": "B", "text": "$(-\\infty,+\\infty)$"},
                        ],
                        "answer": ["A"],
                        "analysis": "由概率公理",
                    }
                ],
            },
        ],
    )
    assert filename.endswith(".pptx")
    assert data[:2] == b"PK"  # zip/pptx
    assert len(data) > 2000

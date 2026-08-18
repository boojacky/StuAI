from __future__ import annotations

import ast
import math
import re
from typing import Any


_MATH_NAMES = {
    "abs": abs,
    "e": math.e,
    "ln": math.log,
    "log": math.log,
    "pi": math.pi,
    "sqrt": math.sqrt,
    "sin": math.sin,
    "cos": math.cos,
    "tan": math.tan,
}

_ALLOWED_AST_NODES = (
    ast.Expression,
    ast.BinOp,
    ast.UnaryOp,
    ast.Constant,
    ast.Name,
    ast.Load,
    ast.Call,
    ast.Add,
    ast.Sub,
    ast.Mult,
    ast.Div,
    ast.Pow,
    ast.Mod,
    ast.USub,
    ast.UAdd,
)


def _strip_math_wrappers(value: str) -> str:
    text = value.strip()
    text = re.sub(r"^```(?:\w+)?\s*|\s*```$", "", text, flags=re.DOTALL)
    text = text.replace("$$", "").replace("$", "")
    text = text.replace("\\(", "").replace("\\)", "").replace("\\[", "").replace("\\]", "")
    return text.strip()


def _replace_latex_fractions(text: str) -> str:
    pattern = re.compile(r"\\(?:d|t)?frac\s*\{([^{}]+)\}\s*\{([^{}]+)\}")
    previous = None
    while previous != text:
        previous = text
        text = pattern.sub(r"((\1)/(\2))", text)
    return text


def _replace_latex_roots(text: str) -> str:
    text = re.sub(r"\\sqrt\s*\[([^{}\[\]]+)\]\s*\{([^{}]+)\}", r"((\2)**(1/(\1)))", text)
    return re.sub(r"\\sqrt\s*\{([^{}]+)\}", r"sqrt(\1)", text)


def normalize_math_expression(value: Any) -> str:
    text = _strip_math_wrappers(str(value if value is not None else ""))
    text = text.lower()
    text = text.replace("，", ",").replace("－", "-").replace("−", "-")
    text = text.replace("×", "*").replace("÷", "/")
    text = re.sub(r"\\left|\\right", "", text)
    text = _replace_latex_fractions(text)
    text = _replace_latex_roots(text)
    replacements = {
        "\\cdot": "*",
        "\\times": "*",
        "\\div": "/",
        "\\pi": "pi",
        "\\infty": "inf",
        "\\sin": "sin",
        "\\cos": "cos",
        "\\tan": "tan",
        "\\ln": "ln",
        "\\log": "log",
    }
    for source, target in replacements.items():
        text = text.replace(source, target)
    text = text.replace("{", "(").replace("}", ")")
    text = text.replace("^", "**")
    text = re.sub(r"(?<=\d)%", "/100", text)
    text = re.sub(r"(?<=\d)(?=pi\b)", "*", text)
    text = re.sub(r"(?<=\))(?=\()", "*", text)
    text = re.sub(r"\s+", "", text)
    return text


def _looks_like_math(text: str) -> bool:
    if not text:
        return False
    if re.fullmatch(r"[a-d]", text, flags=re.IGNORECASE):
        return False
    return bool(re.search(r"\d|[+\-*/^=()]|\\frac|\\sqrt|\\pi|sqrt|sin|cos|tan|log|ln", text))


def _safe_numeric_eval(expr: str) -> float | None:
    if not expr or "=" in expr:
        return None
    try:
        tree = ast.parse(expr, mode="eval")
    except SyntaxError:
        return None

    for node in ast.walk(tree):
        if not isinstance(node, _ALLOWED_AST_NODES):
            return None
        if isinstance(node, ast.Name) and node.id not in _MATH_NAMES:
            return None
        if isinstance(node, ast.Call):
            if not isinstance(node.func, ast.Name) or node.func.id not in _MATH_NAMES:
                return None
            if node.keywords:
                return None

    try:
        result = eval(compile(tree, "<math-answer>", "eval"), {"__builtins__": {}}, _MATH_NAMES)
    except Exception:
        return None
    if isinstance(result, (int, float)) and math.isfinite(float(result)):
        return float(result)
    return None


def math_expressions_equivalent(response: Any, answer_key: Any, *, rel_tol: float = 1e-9, abs_tol: float = 1e-9) -> bool:
    raw_response = str(response if response is not None else "")
    raw_answer = str(answer_key if answer_key is not None else "")
    if not (_looks_like_math(raw_response) and _looks_like_math(raw_answer)):
        return False

    response_expr = normalize_math_expression(raw_response)
    answer_expr = normalize_math_expression(raw_answer)
    if not response_expr or not answer_expr:
        return False
    if response_expr == answer_expr:
        return True

    response_value = _safe_numeric_eval(response_expr)
    answer_value = _safe_numeric_eval(answer_expr)
    if response_value is not None and answer_value is not None:
        return math.isclose(response_value, answer_value, rel_tol=rel_tol, abs_tol=abs_tol)

    return False


def split_multipart_answer(value: Any) -> list[str]:
    """把「0.65×3.9 / 0.65;3.9 / 0.65, 3.9」拆成多空答案。"""
    text = str(value if value is not None else "").strip()
    if not text:
        return []
    parts = re.split(r"\s*[×*xX;；,，/|]\s*|和|与", text)
    return [part.strip() for part in parts if part.strip()]


def math_answer_matches(response: Any, answer_key: Any) -> bool:
    if answer_key is None or response is None:
        return False

    if isinstance(answer_key, list):
        if isinstance(response, list) and len(response) == len(answer_key):
            return all(math_answer_matches(resp, key) for resp, key in zip(response, answer_key))
        # 学生用单个字符串填多空：按分隔符拆开后与标准答案数组比对
        response_parts = split_multipart_answer(response) if not isinstance(response, list) else response
        if len(response_parts) == len(answer_key):
            return all(math_answer_matches(resp, key) for resp, key in zip(response_parts, answer_key))
        return any(math_answer_matches(response, candidate) for candidate in answer_key)

    if isinstance(response, list):
        return any(math_answer_matches(candidate, answer_key) for candidate in response)

    # 多空字符串：0.65;3.9 对上 0.65×3.9
    response_parts = split_multipart_answer(response)
    answer_parts = split_multipart_answer(answer_key)
    if len(response_parts) >= 2 and len(response_parts) == len(answer_parts):
        return all(math_expressions_equivalent(resp, key) for resp, key in zip(response_parts, answer_parts))

    return math_expressions_equivalent(response, answer_key)

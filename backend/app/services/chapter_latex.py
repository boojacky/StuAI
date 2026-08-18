"""Normalize chapter lecture markdown for textbook-like MathLive LaTeX."""

from __future__ import annotations

import re

_UNICODE_TO_LATEX = (
    ("≤", r"\leqslant "),
    ("≥", r"\geqslant "),
    ("⩽", r"\leqslant "),
    ("⩾", r"\geqslant "),
    ("≠", r"\ne "),
    ("≈", r"\approx "),
    ("≡", r"\equiv "),
    ("∞", r"\infty "),
    ("∈", r"\in "),
    ("∉", r"\notin "),
    ("⊂", r"\subset "),
    ("⊆", r"\subseteq "),
    ("∪", r"\cup "),
    ("∩", r"\cap "),
    ("∅", r"\emptyset "),
    ("∀", r"\forall "),
    ("∃", r"\exists "),
    ("→", r"\to "),
    ("⇒", r"\Rightarrow "),
    ("⇔", r"\Leftrightarrow "),
    ("±", r"\pm "),
    ("×", r"\times "),
    ("÷", r"\div "),
    ("·", r"\cdot "),
    ("√", r"\sqrt "),
    ("∑", r"\sum "),
    ("∏", r"\prod "),
    ("∫", r"\int "),
    ("α", r"\alpha "),
    ("β", r"\beta "),
    ("γ", r"\gamma "),
    ("δ", r"\delta "),
    ("ε", r"\varepsilon "),
    ("θ", r"\theta "),
    ("λ", r"\lambda "),
    ("μ", r"\mu "),
    ("ξ", r"\xi "),
    ("π", r"\pi "),
    ("ρ", r"\rho "),
    ("σ", r"\sigma "),
    ("τ", r"\tau "),
    ("φ", r"\varphi "),
    ("ω", r"\omega "),
    ("Δ", r"\Delta "),
    ("Ω", r"\Omega "),
    ("Π", r"\Pi "),
    ("∼", r"\sim "),
)

_SUP_MAP = str.maketrans("⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻ⁿⁱ", "0123456789+-ni")
_SUB_MAP = str.maketrans("₀₁₂₃₄₅₆₇₈₉₊₋ₐₑᵢₒᵤₙₘⱼₓ", "0123456789+-aeiounmjx")

# C_n^k / C_{n}^{k} → \binom{n}{k}
_BINOM_RE = re.compile(
    r"(?<![A-Za-z\\])C_(?:\{([A-Za-z0-9]+)\}|([A-Za-z0-9]+))"
    r"\^(?:\{([A-Za-z0-9]+)\}|([A-Za-z0-9]))"
    r"(?=(?:[pqe(,]|[^A-Za-z0-9]|$))"
)
_SUM_EQ_RE = re.compile(
    r"[Σ∑]\s*([a-zA-Z](?:_[a-zA-Z0-9]+)?)\s*=\s*([0-9]+)"
)
_SUM_VAR_RE = re.compile(r"[Σ∑]\s*([a-zA-Z](?:_[a-zA-Z0-9]+)?)")
_STMT_RE = re.compile(
    r"(?:"
    r"P(?:\\\{[^{}\\]+\\\}|\{[^}]+\}|\([^)]+\))=[^，。；\n$]{2,200}"
    r"|[fF]\(x\)\s*=\s*[^，。；\n$]{2,200}"
    r"|Z\s*=\s*\([^)]+\)/[^，。；\n$]{1,80}"
    r")"
)
_BARE_BRACE_RE = re.compile(
    r"(?<![\\$])([A-Za-z0-9()+\-/=\\]{0,40})(\^\{[^}]+\}|_\{[^}]+\})([A-Za-z0-9()+\-/=]{0,20})"
)


def _binom_repl(m: re.Match[str]) -> str:
    n = m.group(1) or m.group(2) or ""
    k = m.group(3) or m.group(4) or ""
    return rf"\binom{{{n}}}{{{k}}}"


def _norm_ineq(op: str) -> str:
    """教材斜体不等号：\\geqslant / \\leqslant。"""
    op = (op or "").strip()
    if op in (r"\leqslant", r"\leq", r"\le", "≤", "⩽"):
        return r"\leqslant"
    if op in (r"\geqslant", r"\geq", r"\ge", "≥", "⩾"):
        return r"\geqslant"
    if op in (r"\neq", "≠"):
        return r"\ne"
    return op


def _norm_ineq_in_text(inner: str) -> str:
    out = inner
    out = re.sub(r"\\geq(?!slant)\b", r"\\geqslant", out)
    out = re.sub(r"\\leq(?!slant)\b", r"\\leqslant", out)
    out = re.sub(r"\\ge\b", r"\\geqslant", out)
    out = re.sub(r"\\le\b", r"\\leqslant", out)
    out = out.replace("≥", r"\geqslant").replace("≤", r"\leqslant")
    out = out.replace("⩾", r"\geqslant").replace("⩽", r"\leqslant")
    return out


def _protect_math(text: str) -> tuple[str, list[str]]:
    pockets: list[str] = []

    def _keep(m: re.Match[str]) -> str:
        pockets.append(m.group(0))
        return f"\0MATH{len(pockets) - 1}\0"

    protected = re.sub(r"\$\$[\s\S]+?\$\$|\$[^$\n]+?\$", _keep, text)
    return protected, pockets


def _restore_math(text: str, pockets: list[str]) -> str:
    return re.sub(r"\0MATH(\d+)\0", lambda m: pockets[int(m.group(1))], text)


def _textbook_latex_body(body: str) -> str:
    """教材风格 + MathLive 可渲染；顺带修常见破损转义。"""
    out = body
    out = re.sub(r"%[^\n}]*", "", out)
    # 破损转义：\$ 在比较符前常是坏 \}；其余去掉
    out = out.replace(r"\=", "=")
    out = re.sub(r"P(\{[^$}]*?)\\?\$(?=\s*[>≥<≤=!])", r"P\1\\}", out)
    out = re.sub(r"\\\$(?=[A-Za-z\\])", "", out)
    out = out.replace(r"\$", "")
    out = re.sub(r"\\text\s*\{\s*dots\s*\}", r"\\ldots", out, flags=re.I)
    out = re.sub(r"\\dots[a-z]*", r"\\ldots", out, flags=re.I)
    out = re.sub(r"\\(?=[\s。；]|$)", "", out)
    out = re.sub(r"([A-Za-z])_([A-Za-z0-9])(?![A-Za-z0-9{])", r"\1_{\2}", out)
    # PY \leq y → P\{Y \leqslant y\}
    out = re.sub(
        r"\bP\s*([XY])\s*(\\leqslant|\\geqslant|\\leq|\\geq|\\neq|\\le|\\ge|≤|≥|⩽|⩾|≠|<|>|=)\s*([A-Za-z0-9]+)",
        lambda m: "P\\{"
        + m.group(1)
        + " "
        + _norm_ineq(m.group(2))
        + " "
        + m.group(3)
        + "\\}",
        out,
    )
    out = re.sub(r"\+\s*\\infty", r"+\\infty", out)
    # 条件概率错写
    out = re.sub(
        r"\\frac\{P\\\{(X\s*=\s*[^}]+),\s*(Y\s*=\s*[^}]+)\\\}\s*P\\\{Y\s*=\s*([^}]+)\\\}\}(?:\{\s*\}|\\square|□)?",
        r"\\frac{P\{\1, \2\}}{P\{Y=\3\}}",
        out,
    )
    out = re.sub(r"\\frac\{([^{}]+)\}\{\s*\}", r"\1", out)
    out = _SUM_VAR_RE.sub(r"\\sum \1", out)
    for src, dst in _UNICODE_TO_LATEX:
        out = out.replace(src, dst)
    out = out.replace("~", r"\sim ")
    # 教材：斜体不等号 \geqslant / \leqslant（不用 \ge / \le）
    out = re.sub(r"\\geq(?!slant)\b", r"\\geqslant ", out)
    out = re.sub(r"\\leq(?!slant)\b", r"\\leqslant ", out)
    out = re.sub(r"\\ge\b", r"\\geqslant ", out)
    out = re.sub(r"\\le\b", r"\\leqslant ", out)
    # 连乘省略号用 \cdots；数列省略号保持 \ldots
    out = re.sub(r"\)\s*\\ldots\s*\(", r")\\cdots(", out)
    out = re.sub(r"(\\cdot)\s*\\ldots\s*(\\cdot)", r"\1\\cdots\2", out)
    out = re.sub(
        r"[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻ⁿⁱ]+",
        lambda m: "^{" + m.group(0).translate(_SUP_MAP) + "}",
        out,
    )
    out = re.sub(
        r"[₀₁₂₃₄₅₆₇₈₉₊₋ₐₑᵢₒᵤₙₘⱼₓ]+",
        lambda m: "_{" + m.group(0).translate(_SUB_MAP) + "}",
        out,
    )
    out = _BINOM_RE.sub(_binom_repl, out)
    # 教材：离散取值用 P\{X=k\} / P\{X\geqslant 2\}；事件仍用 P(A)
    out = re.sub(r"(?<!\\)P\{([^{}]+)\}", r"P\\{\1\\}", out)
    out = re.sub(
        r"P\(\s*(X\s*(?:=|\\leqslant|\\geqslant|\\leq|\\geq|\\le|\\ge|≤|≥|<|>)\s*[^)]+)\s*\)",
        lambda m: "P\\{" + _norm_ineq_in_text(re.sub(r"\s+", " ", m.group(1).strip())) + "\\}",
        out,
    )
    # 花括号内的 \ge/\le 也统一成教材斜体号
    out = re.sub(r"P\\\{([^{}]+)\\\}", lambda m: "P\\{" + _norm_ineq_in_text(m.group(1)) + "\\}", out)
    out = re.sub(r"(?<!\\)(?<![{])\*(?=N\()", r"\\sim ", out)
    out = out.replace(r"\dfrac", r"\frac").replace(r"\tfrac", r"\frac")
    # MathLive 支持 aligned；整章 equation/align 环境拆掉外壳
    out = re.sub(r"\\begin\{equation\*?\}|\\end\{equation\*?\}", "", out)
    out = re.sub(r"\\begin\{align\*?\}", r"\\begin{aligned}", out)
    out = re.sub(r"\\end\{align\*?\}", r"\\end{aligned}", out)
    # 去掉「整式」多余外层大括号（不是 P\{...\}）
    stripped = out.strip()
    if (
        stripped.startswith("{")
        and stripped.endswith("}")
        and not stripped.startswith(r"P\{")
        and stripped.count("{") == stripped.count("}")
    ):
        inner = stripped[1:-1].strip()
        if "=" in inner or r"\binom" in inner or r"\frac" in inner:
            out = inner
    out = re.sub(r"[ \t]{2,}", " ", out).strip()
    out = re.sub(r"\\+$", "", out).strip()
    return out


def _dollar(inner: str, display: bool = False) -> str:
    body = _textbook_latex_body(inner.strip()).strip()
    body = body.strip("$").strip()
    if display:
        return f"$${body}$$"
    return f"${body}$"


def normalize_chapter_content_latex(content: str) -> str:
    """Ensure chapter lecture uses textbook-like $...$ / $$...$$ for MathLive."""
    if not (content or "").strip():
        return content or ""

    text = content.replace("\r\n", "\n")

    text = re.sub(
        r"记为\s*\*\s*N\(([^)]*)\)",
        lambda m: _dollar(f"X\\sim N({m.group(1)})"),
        text,
    )
    text = re.sub(
        r"\b([A-Za-z])\s*\*\s*N\(([^)]*)\)",
        lambda m: _dollar(f"{m.group(1)}\\sim N({m.group(2)})"),
        text,
    )
    text = re.sub(
        r"(?<![\w$\\])\*N\(([^)]*)\)",
        lambda m: _dollar(f"X\\sim N({m.group(1)})"),
        text,
    )
    text = re.sub(
        r"\b([A-Za-z])\s+N\(([^)]*)\)",
        lambda m: _dollar(f"{m.group(1)}\\sim N({m.group(2)})"),
        text,
    )
    text = re.sub(
        r"\b([A-Za-z])\s*[~∼]\s*N\(([^)]*)\)",
        lambda m: _dollar(f"{m.group(1)}\\sim N({m.group(2)})"),
        text,
    )

    text = _SUM_EQ_RE.sub(
        lambda m: _dollar(f"\\sum {m.group(1)} = {m.group(2)}"),
        text,
    )
    text = _SUM_VAR_RE.sub(
        lambda m: _dollar(f"\\sum {m.group(1)}"),
        text,
    )

    protected, pockets = _protect_math(text)
    protected = _BINOM_RE.sub(_binom_repl, protected)
    protected = _STMT_RE.sub(lambda m: _dollar(m.group(0)), protected)

    protected, more = _protect_math(protected)
    pockets.extend(more)

    def _wrap_bare(m: re.Match[str]) -> str:
        a, mid, b = m.group(1), m.group(2), m.group(3)
        if not a and not b:
            return m.group(0)
        return _dollar(f"{a}{mid}{b}")

    protected = _BARE_BRACE_RE.sub(_wrap_bare, protected)

    text = _restore_math(protected, pockets)

    # 独立成行的公式升级为 $$...$$（更接近教材居中公式）
    def _promote_display(m: re.Match[str]) -> str:
        body = m.group(1).strip()
        if len(body) < 12:
            return m.group(0)
        if any(
            tok in body
            for tok in (
                r"\binom",
                r"\sum",
                r"\frac",
                r"\underbrace",
                r"\lim",
                r"P\{",
                r"\begin{aligned}",
            )
        ):
            return f"\n\n$${body}$$\n\n"
        return m.group(0)

    text = re.sub(r"(?m)^[ \t]*\$([^$\n]{12,})\$[ \t]*$", _promote_display, text)

    text = re.sub(
        r"\$([^$\n]+?)\$",
        lambda m: _dollar(m.group(1)),
        text,
    )
    text = re.sub(
        r"\$\$([\s\S]+?)\$\$",
        lambda m: _dollar(m.group(1), display=True),
        text,
    )
    text = re.sub(r"\${3,}", "$$", text)
    # 只清掉空的 $ $，绝不能匹配 $$ 定界符
    text = re.sub(r"\$\s+\$", "", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()

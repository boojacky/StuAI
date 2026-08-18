"""chapter latex — textbook MathLive style"""
from app.services.chapter_latex import normalize_chapter_content_latex


def test_normalize_binomial_textbook_style():
    raw = "分布律为 P{X=k}=C_n^kp^kq^{n-k}, k=0,1,...,n"
    out = normalize_chapter_content_latex(raw)
    assert r"\binom{n}{k}" in out
    assert "C_n" not in out
    assert r"P\{X=k\}" in out
    assert "p^$" not in out


def test_normalize_keeps_event_paren():
    raw = r"性质：$P(A)\leqslant 1$，且 $P(\bar{A})=1-P(A)$。"
    out = normalize_chapter_content_latex(raw)
    assert r"P(A)" in out
    assert r"P(\bar{A})" in out
    assert r"P\{A\}" not in out


def test_normalize_pmf_paren_to_brace():
    raw = r"即有 $P(X=k)=\binom{n}{k} p^k q^{n-k}$"
    out = normalize_chapter_content_latex(raw)
    assert r"P\{X=k\}" in out


def test_normalize_fixes_star_normal():
    raw = "特别地，μ=0, σ=1时称为标准正态分布，记为 *N(0,1)。"
    out = normalize_chapter_content_latex(raw)
    assert "*N" not in out
    assert r"\sim" in out
    assert "$X\\sim N(0,1)$" in out


def test_normalize_sum_sigma():
    raw = "2. Σ p_k = 1。"
    out = normalize_chapter_content_latex(raw)
    assert r"\sum" in out


def test_normalize_dots_to_ldots():
    raw = r"当 $i, j = 1, 2, \dots$ 时，$Y$ 在 $1, 2, \dots, i$ 中取值"
    out = normalize_chapter_content_latex(raw)
    assert r"\dots" not in out.replace(r"\ldots", "")
    assert r"\ldots" in out


def test_normalize_textbook_geqslant():
    raw = r"求 $P(X\ge 2)$ 与 $P\{Y\ge 4\}$，且 $a\ge b$。"
    out = normalize_chapter_content_latex(raw)
    assert r"\geqslant" in out
    assert r"P\{X\geqslant 2\}" in out or r"P\{X \geqslant 2\}" in out
    assert r"\ge " not in out.replace(r"\geqslant", "")

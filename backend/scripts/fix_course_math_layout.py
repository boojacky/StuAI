"""Restore flattened markdown + convert remaining LaTeX to Unicode for a course."""

from __future__ import annotations

import asyncio
import re
from uuid import UUID

from sqlalchemy import select

from app.core.db import get_session_factory
from app.models.course import CourseChapter, CourseExercise

COURSE_ID = UUID("d4907d29-624a-4214-b847-b11e5b15f06e")

CMD = {
    "Omega": "Ω",
    "omega": "ω",
    "alpha": "α",
    "beta": "β",
    "gamma": "γ",
    "Gamma": "Γ",
    "delta": "δ",
    "Delta": "Δ",
    "epsilon": "ε",
    "varepsilon": "ε",
    "theta": "θ",
    "Theta": "Θ",
    "lambda": "λ",
    "Lambda": "Λ",
    "mu": "μ",
    "xi": "ξ",
    "pi": "π",
    "Pi": "Π",
    "sigma": "σ",
    "Sigma": "Σ",
    "tau": "τ",
    "phi": "φ",
    "Phi": "Φ",
    "psi": "ψ",
    "chi": "χ",
    "rho": "ρ",
    "subset": "⊂",
    "subseteq": "⊆",
    "supset": "⊃",
    "supseteq": "⊇",
    "cup": "∪",
    "bigcup": "∪",
    "cap": "∩",
    "bigcap": "∩",
    "emptyset": "∅",
    "varnothing": "∅",
    "infty": "∞",
    "cdot": "·",
    "times": "×",
    "div": "÷",
    "pm": "±",
    "leq": "≤",
    "geq": "≥",
    "le": "≤",
    "ge": "≥",
    "neq": "≠",
    "approx": "≈",
    "equiv": "≡",
    "in": "∈",
    "notin": "∉",
    "to": "→",
    "rightarrow": "→",
    "leftarrow": "←",
    "Rightarrow": "⇒",
    "Leftrightarrow": "⇔",
    "cdots": "⋯",
    "ldots": "…",
    "dots": "…",
    "sum": "Σ",
    "prod": "Π",
    "int": "∫",
    "partial": "∂",
    "quad": " ",
    "qquad": "  ",
}

SUP = {"0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "+": "⁺", "-": "⁻", "n": "ⁿ"}
SUB = {"0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄", "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉", "n": "ₙ", "i": "ᵢ", "j": "ⱼ", "x": "ₓ"}


def mapc(s: str, table: dict) -> str:
    return "".join(table.get(c, c) for c in s)


def body(raw: str) -> str:
    expr = raw.strip()
    for _ in range(3):
        expr = re.sub(
            r"\\frac\{([^{}]+)\}\{([^{}]+)\}",
            lambda m: f"({body(m.group(1))})/({body(m.group(2))})",
            expr,
        )
        expr = re.sub(
            r"\\frac([A-Za-z0-9()_|]+?)([A-Za-z0-9()_|]+)",
            lambda m: f"({body(m.group(1))})/({body(m.group(2))})",
            expr,
        )
        expr = re.sub(r"\\sqrt\{([^{}]+)\}", lambda m: f"√({body(m.group(1))})", expr)
        expr = re.sub(r"\\overline\{([^{}]+)\}", lambda m: body(m.group(1)) + "̄", expr)
        expr = re.sub(r"\\bar\{([^{}]+)\}", lambda m: body(m.group(1)) + "̄", expr)
    expr = re.sub(r"\\(?:text|mathrm|mathbf|mathit)\{([^{}]*)\}", r"\1", expr)
    expr = re.sub(r"\\left\s*", "", expr)
    expr = re.sub(r"\\right\s*", "", expr)
    for key in sorted(CMD.keys(), key=len, reverse=True):
        expr = re.sub(rf"\\{key}(?![a-zA-Z])", CMD[key], expr)
    expr = re.sub(r"\^\{([^{}]+)\}", lambda m: mapc(body(m.group(1)), SUP), expr)
    expr = re.sub(r"_\{([^{}]+)\}", lambda m: mapc(body(m.group(1)), SUB), expr)
    expr = re.sub(r"\^([0-9a-zA-Z])", lambda m: mapc(m.group(1), SUP), expr)
    expr = re.sub(r"_([0-9a-zA-Z])", lambda m: mapc(m.group(1), SUB), expr)
    expr = re.sub(r"[{}]", "", expr)
    expr = re.sub(r"[^\S\n]+", " ", expr).strip()
    return expr


def polish_headings(out: str) -> str:
    """Always run: keep title on its own line, body below."""
    out = re.sub(
        r"^(#{2,3})\s+(学习导入|核心讲解|核心知识点|例题思路|易错点|易错提醒|小结)(\s+)",
        r"\1 \2\n\n",
        out,
        flags=re.M,
    )
    out = re.sub(
        r"^(#{2,3}\s+\d+\.\s+[^\n]{2,40}?)([。；]?)\s+(设|令|若|当|已知|性质|定义|定理|公式)",
        r"\1\2\n\n\3",
        out,
        flags=re.M,
    )
    # "性质： - P" -> break list
    out = re.sub(r"([：:])\s+(-\s+)", r"\1\n\2", out)
    out = re.sub(r"([。；])\s+(-\s+)", r"\1\n\2", out)
    out = re.sub(r"\n{3,}", "\n\n", out).strip()
    return out


def restore_markdown(text: str) -> str:
    if not text:
        return text
    out = text.replace("\r\n", "\n").strip()

    # Fix previously broken "##\n\n学习导入" -> "## 学习导入"
    out = re.sub(r"(#{2,3})\n+\s*", r"\1 ", out)

    if out.count("\n") >= 8 and re.search(r"^#{2,3}\s+\S", out, re.M):
        return polish_headings(out)

    out = re.sub(r"\s+(#{2,3}\s+)", r"\n\n\1", out)
    out = re.sub(r"\s+(-\s+\*\*)", r"\n\1", out)
    # Don't split "### 1." into "###\n1."
    out = re.sub(r"(?<![#\d])\s+(\d+\.\s+)", r"\n\1", out)
    # Only split standalone section labels, not heading titles after ##
    out = re.sub(
        r"(?<!#)\s+(例题思路|易错点|易错提醒|小结|运算律)(?=\s|：|:|，|,|$)",
        r"\n\n\1",
        out,
    )
    out = re.sub(r"(#{2,3}[^\n]+)\n(?!\n)", r"\1\n\n", out)
    return polish_headings(out)


def convert(text: str) -> str:
    if not text:
        return text
    out = restore_markdown(text)
    out = re.sub(r"\$\$([\s\S]+?)\$\$", lambda m: body(m.group(1)), out)
    out = re.sub(r"\$([^$\n]+?)\$", lambda m: body(m.group(1)), out)
    lines = []
    for line in out.split("\n"):
        if re.search(r"\\[a-zA-Z]", line):
            lines.append(body(line))
        else:
            lines.append(line)
    return "\n".join(lines)


def conv_json(obj):
    if isinstance(obj, str):
        return convert(obj)
    if isinstance(obj, list):
        return [conv_json(x) for x in obj]
    if isinstance(obj, dict):
        return {k: conv_json(v) for k, v in obj.items()}
    return obj


async def main() -> None:
    factory = await get_session_factory()
    async with factory() as db:
        chapters = (
            await db.execute(select(CourseChapter).where(CourseChapter.course_id == COURSE_ID))
        ).scalars().all()
        for chapter in chapters:
            chapter.content = convert(chapter.content or "")
            if chapter.summary:
                chapter.summary = convert(chapter.summary)

        exercises = (
            await db.execute(select(CourseExercise).where(CourseExercise.course_id == COURSE_ID))
        ).scalars().all()
        for exercise in exercises:
            exercise.stem = convert(exercise.stem or "")
            if exercise.options is not None:
                exercise.options = conv_json(exercise.options)
            if exercise.answer_key is not None:
                exercise.answer_key = conv_json(exercise.answer_key)
            if exercise.rubric is not None:
                exercise.rubric = conv_json(exercise.rubric)
            if exercise.hints is not None:
                exercise.hints = conv_json(exercise.hints)

        await db.commit()
        sample = (
            await db.execute(
                select(CourseChapter).where(
                    CourseChapter.course_id == COURSE_ID,
                    CourseChapter.order_index == 1,
                )
            )
        ).scalar_one()
        print("---- sample ----")
        print(sample.content[:700])
        leftover = len(re.findall(r"\\[a-zA-Z]+", sample.content or ""))
        print("leftover_commands", leftover)
        print("newlines", (sample.content or "").count("\n"))


if __name__ == "__main__":
    asyncio.run(main())

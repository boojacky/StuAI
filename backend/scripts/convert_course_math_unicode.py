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
    "delta": "δ",
    "epsilon": "ε",
    "varepsilon": "ε",
    "theta": "θ",
    "lambda": "λ",
    "mu": "μ",
    "xi": "ξ",
    "pi": "π",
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
    "cap": "∩",
    "emptyset": "∅",
    "varnothing": "∅",
    "infty": "∞",
    "cdot": "·",
    "times": "×",
    "div": "÷",
    "pm": "±",
    "leq": "≤",
    "geq": "≥",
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
    "quad": " ",
    "qquad": "  ",
}

SUP = {"0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "+": "⁺", "-": "⁻", "n": "ⁿ"}
SUB = {"0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄", "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉", "n": "ₙ", "i": "ᵢ", "x": "ₓ"}


def mapc(s: str, table: dict) -> str:
    return "".join(table.get(c, c) for c in s)


def body(raw: str) -> str:
    expr = raw.strip()
    expr = re.sub(r"\\frac\{([^{}]+)\}\{([^{}]+)\}", lambda m: f"({body(m.group(1))})/({body(m.group(2))})", expr)
    expr = re.sub(r"\\sqrt\{([^{}]+)\}", lambda m: f"√({body(m.group(1))})", expr)
    expr = re.sub(r"\\overline\{([^{}]+)\}", lambda m: body(m.group(1)) + "̄", expr)
    expr = re.sub(r"\\bar\{([^{}]+)\}", lambda m: body(m.group(1)) + "̄", expr)
    expr = re.sub(r"\\(?:text|mathrm|mathbf|mathit)\{([^{}]*)\}", r"\1", expr)
    expr = re.sub(r"\\left\s*", "", expr)
    expr = re.sub(r"\\right\s*", "", expr)
    for key, value in CMD.items():
        expr = re.sub(rf"\\{key}(?![a-zA-Z])", value, expr)
    expr = re.sub(r"\^\{([^{}]+)\}", lambda m: mapc(body(m.group(1)), SUP), expr)
    expr = re.sub(r"_\{([^{}]+)\}", lambda m: mapc(body(m.group(1)), SUB), expr)
    expr = re.sub(r"\^([0-9a-zA-Z])", lambda m: mapc(m.group(1), SUP), expr)
    expr = re.sub(r"_([0-9a-zA-Z])", lambda m: mapc(m.group(1), SUB), expr)
    expr = re.sub(r"[{}]", "", expr)
    expr = re.sub(r"\s+", " ", expr).strip()
    return expr


def convert(text: str) -> str:
    if not text:
        return text
    out = re.sub(r"\$\$([\s\S]+?)\$\$", lambda m: body(m.group(1)), text)
    out = re.sub(r"\$([^$\n]+?)\$", lambda m: body(m.group(1)), out)
    if re.search(r"\\[a-zA-Z]", out):
        out = body(out)
    return out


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
        chapter_updates = 0
        for chapter in chapters:
            before = chapter.content or ""
            after = convert(before)
            if after != before:
                chapter.content = after
                chapter_updates += 1
            if chapter.summary:
                chapter.summary = convert(chapter.summary)

        exercises = (
            await db.execute(select(CourseExercise).where(CourseExercise.course_id == COURSE_ID))
        ).scalars().all()
        stem_updates = 0
        for exercise in exercises:
            stem2 = convert(exercise.stem or "")
            if stem2 != exercise.stem:
                exercise.stem = stem2
                stem_updates += 1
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
        print("chapters_updated", chapter_updates)
        print("exercise_stems_updated", stem_updates)
        print("exercises_total", len(exercises))
        print(sample.content[:320])


if __name__ == "__main__":
    asyncio.run(main())

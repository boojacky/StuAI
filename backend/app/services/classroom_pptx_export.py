"""互动课堂 → PPTX 导出（教师专属；不调 LLM）。

策略对齐 OpenMAIC：优先导出 slide；quiz/diagram/simulation 做附录页。
公式：优先 matplotlib mathtext 渲染为图（与章节 MathLive 同源 LaTeX），失败则回退纯文本。
"""
from __future__ import annotations

import io
import logging
import re
import tempfile
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

logger = logging.getLogger(__name__)

_DOLLAR_RE = re.compile(r"\$\$([\s\S]+?)\$\$|\$([^$\n]+?)\$")


def _strip_math_delimiters(text: str) -> str:
    def repl(m: re.Match[str]) -> str:
        return (m.group(1) or m.group(2) or "").strip()

    return _DOLLAR_RE.sub(repl, text or "").strip()


def _latex_for_mathtext(raw: str) -> str:
    """把教材风 LaTeX 尽量映射到 matplotlib mathtext。"""
    s = _strip_math_delimiters(raw)
    if not s:
        return ""
    # 常见教材命令 → mathtext 更熟的别名
    replacements = [
        (r"\geqslant", r"\geq"),
        (r"\leqslant", r"\leq"),
        (r"\ldots", r"\ldots"),
        (r"\cdots", r"\cdots"),
        (r"\dfrac", r"\frac"),
        (r"\tfrac", r"\frac"),
        (r"\left", ""),
        (r"\right", ""),
        (r"\,", " "),
        (r"\;", " "),
        (r"\quad", r"\ "),
        (r"\qquad", r"\ \ "),
    ]
    for a, b in replacements:
        s = s.replace(a, b)
    # 去掉 aligned/cases 环境外壳，保留内容
    s = re.sub(r"\\begin\{(?:aligned|cases)\}", "", s)
    s = re.sub(r"\\end\{(?:aligned|cases)\}", "", s)
    s = s.replace(r"\\", r"\\")
    return s.strip()


def _render_formula_png(latex: str, *, fontsize: int = 22) -> Optional[bytes]:
    body = _latex_for_mathtext(latex)
    if not body:
        return None
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception as exc:
        logger.warning("matplotlib unavailable for formula render: %s", exc)
        return None

    # mathtext 需要包在 $...$
    expr = body if body.startswith("$") else f"${body}$"
    try:
        fig = plt.figure(figsize=(8, 1.6), dpi=160)
        fig.patch.set_facecolor("white")
        fig.text(0.5, 0.5, expr, fontsize=fontsize, ha="center", va="center", color="#0f172a")
        buf = io.BytesIO()
        fig.savefig(buf, format="png", bbox_inches="tight", pad_inches=0.15, facecolor="white")
        plt.close(fig)
        return buf.getvalue()
    except Exception as exc:
        logger.info("formula render fallback to text (%s): %s", body[:40], exc)
        try:
            plt.close("all")
        except Exception:
            pass
        return None


def _safe_filename(title: str) -> str:
    name = re.sub(r'[\\/:*?"<>|]+', "_", (title or "互动课堂").strip()) or "互动课堂"
    return name[:60]


def build_classroom_pptx_bytes(
    *,
    title: str,
    subject: Optional[str],
    scenes: List[Dict[str, Any]],
) -> Tuple[bytes, str]:
    """返回 (pptx_bytes, download_filename)。"""
    try:
        from pptx import Presentation
        from pptx.dml.color import RGBColor
        from pptx.util import Inches, Pt
    except ImportError as exc:
        raise RuntimeError("缺少 python-pptx，请安装后重启后端") from exc

    prs = Presentation()
    # 16:9
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)

    blank = prs.slide_layouts[6]  # blank

    def add_title_box(slide, text: str, top: float = 0.35, height: float = 0.9, size: int = 28):
        box = slide.shapes.add_textbox(Inches(0.6), Inches(top), Inches(12.1), Inches(height))
        tf = box.text_frame
        tf.word_wrap = True
        p = tf.paragraphs[0]
        p.text = text
        p.font.size = Pt(size)
        p.font.bold = True
        p.font.color.rgb = RGBColor(15, 23, 42)
        return box

    def add_body_lines(slide, lines: List[str], top: float = 1.4, size: int = 18):
        box = slide.shapes.add_textbox(Inches(0.7), Inches(top), Inches(12.0), Inches(5.5))
        tf = box.text_frame
        tf.word_wrap = True
        first = True
        for line in lines:
            text = (line or "").strip()
            if not text:
                continue
            p = tf.paragraphs[0] if first else tf.add_paragraph()
            first = False
            p.text = text
            p.level = 0
            p.font.size = Pt(size)
            p.font.color.rgb = RGBColor(30, 41, 59)
            p.space_after = Pt(10)
        return box

    # 封面
    cover = prs.slides.add_slide(blank)
    add_title_box(cover, title or "互动课堂", top=2.4, height=1.2, size=36)
    subtitle = " · ".join(x for x in [subject or "", "StuAI 互动课堂导出（教师）"] if x)
    add_body_lines(cover, [subtitle, "本文件仅含讲解页与附录；请在平台内完成测验与模拟。"], top=3.8, size=16)

    slides = [s for s in scenes if isinstance(s, dict) and s.get("type") == "slide"]
    others = [s for s in scenes if isinstance(s, dict) and s.get("type") != "slide"]

    for idx, scene in enumerate(slides, start=1):
        slide = prs.slides.add_slide(blank)
        scene_title = str(scene.get("title") or f"讲解 {idx}").strip()
        add_title_box(slide, f"{idx}. {scene_title}", top=0.3, size=26)

        bullets_raw = scene.get("bullets") or []
        lines: List[str] = []
        if isinstance(bullets_raw, list):
            for b in bullets_raw:
                plain = _strip_math_delimiters(str(b))
                # 行内公式用可读文本；完整公式另出图
                if plain:
                    lines.append(f"• {plain}")
        notes = str(scene.get("speaker_notes") or "").strip()
        if notes:
            lines.append("")
            lines.append(f"讲解提示：{_strip_math_delimiters(notes)}")

        formula = scene.get("key_formula")
        formula_png = _render_formula_png(str(formula)) if formula else None
        body_top = 1.3
        if formula_png:
            with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tmp:
                tmp.write(formula_png)
                tmp_path = tmp.name
            try:
                slide.shapes.add_picture(tmp_path, Inches(1.2), Inches(1.25), height=Inches(1.15))
            finally:
                Path(tmp_path).unlink(missing_ok=True)
            body_top = 2.55
            lines.insert(0, "关键公式见上图（由课堂 LaTeX 渲染）。")
        elif formula:
            lines.insert(0, f"关键公式：{_strip_math_delimiters(str(formula))}")

        add_body_lines(slide, lines or ["（本页暂无要点）"], top=body_top, size=18)

    # 附录：diagram / simulation / quiz（便于教师备课，不给学生下载入口）
    for scene in others:
        st = scene.get("type")
        slide = prs.slides.add_slide(blank)
        title_s = str(scene.get("title") or st or "附录").strip()
        if st == "diagram":
            add_title_box(slide, f"附录 · 概念图：{title_s}", size=24)
            nodes = scene.get("nodes") or []
            edges = scene.get("edges") or []
            lines = [str(scene.get("description") or "").strip()]
            for n in nodes:
                if not isinstance(n, dict):
                    continue
                label = str(n.get("label") or n.get("id") or "").strip()
                details = str(n.get("details") or "").strip()
                lines.append(f"• {label}" + (f"：{details}" if details else ""))
            if edges:
                lines.append("")
                lines.append("关系：")
                for e in edges:
                    if not isinstance(e, dict):
                        continue
                    lines.append(
                        f"• {e.get('from')} → {e.get('to')}"
                        + (f"（{e.get('label')}）" if e.get("label") else "")
                    )
            add_body_lines(slide, [x for x in lines if x], top=1.3, size=16)
        elif st == "simulation":
            add_title_box(slide, f"附录 · 模拟：{title_s}", size=24)
            lines = [
                str(scene.get("concept") or ""),
                str(scene.get("description") or ""),
                str(scene.get("observation_prompt") or ""),
            ]
            hint = scene.get("formula_hint")
            if hint:
                lines.append(f"公式：{_strip_math_delimiters(str(hint))}")
            for v in scene.get("variables") or []:
                if isinstance(v, dict):
                    lines.append(
                        f"• 变量 {v.get('name')}（{v.get('label')}）"
                        f"范围 {v.get('min')}–{v.get('max')} 默认 {v.get('default')}"
                        + (f" {v.get('unit')}" if v.get("unit") else "")
                    )
            for d in scene.get("derived_outputs") or []:
                if isinstance(d, dict):
                    lines.append(f"• 输出 {d.get('label')}: {d.get('expression')}")
            add_body_lines(slide, [x for x in lines if str(x).strip()], top=1.3, size=16)
        elif st == "quiz":
            add_title_box(slide, f"附录 · 随堂测（含答案）：{title_s}", size=24)
            lines: List[str] = []
            for qi, q in enumerate(scene.get("questions") or [], start=1):
                if not isinstance(q, dict):
                    continue
                lines.append(f"{qi}. {_strip_math_delimiters(str(q.get('question') or ''))}")
                for opt in q.get("options") or []:
                    if isinstance(opt, dict):
                        lines.append(
                            f"   {opt.get('label')}. {_strip_math_delimiters(str(opt.get('text') or ''))}"
                        )
                ans = ",".join(str(a) for a in (q.get("answer") or []))
                lines.append(f"   答案：{ans}")
                analysis = str(q.get("analysis") or "").strip()
                if analysis:
                    lines.append(f"   解析：{_strip_math_delimiters(analysis)}")
                lines.append("")
            add_body_lines(slide, lines or ["（无题目）"], top=1.3, size=15)
        else:
            add_title_box(slide, f"附录：{title_s}", size=24)
            add_body_lines(slide, ["该场景请在 StuAI 互动课堂内体验。"], top=1.5, size=18)

    if not slides and not others:
        slide = prs.slides.add_slide(blank)
        add_title_box(slide, "暂无场景", size=28)
        add_body_lines(slide, ["课堂尚未生成可导出内容。"], top=1.5)

    out = io.BytesIO()
    prs.save(out)
    filename = f"{_safe_filename(title)}.pptx"
    return out.getvalue(), filename

"""教材切块与关键词检索（可引用教材 AI 的轻量 RAG，不依赖向量库）。"""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Any, Dict, List, Optional
from uuid import UUID

from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.course import Course
from app.models.course_chunk import CourseSourceChunk

CHUNK_SIZE = 700
CHUNK_OVERLAP = 80
MAX_CHUNKS_PER_COURSE = 400
DEFAULT_TOP_K = 4
# 片段过短时向上/下扩展相邻 chunk，直到接近目标长度
MIN_SNIPPET_CHARS = 280
EXPAND_TARGET_CHARS = 1100
EXPAND_MAX_RADIUS = 3

_HEADING_LINE = re.compile(
    r"^(第[一二三四五六七八九十百零〇0-9]+[章节讲]"
    r"|[一二三四五六七八九十]+[、．.]"
    r"|做一做|试一试|练一练|例\s*\d+|练习|思考题|小结|整理和复习)"
)
_MATHISH_LINE = re.compile(
    r"^[\d.\s×xX+\-÷/=≈＜＞<>≤≥()（）元角分%‰]+$"
)
_SECTION_INLINE = re.compile(
    r"(?<!\n)(整理和复习|做一做|试一试|练一练|思考题|小结"
    r"|小数乘整数|小数乘小数|小数乘法|整数乘法|整数乘小数)"
)
_ITEM_NO = re.compile(r"(?<!\n)([（(]\s*\d+\s*[）)])")
# 连续算式：数字后空格再跟「带运算符的算式」或「(数字…」才换行；避免拆开「(2) 100元」
_PACKED_MATH = re.compile(
    r"([\d%‰])[ \t]+(?="
    r"[\d.]+\s*[×xX+\-÷/=]"
    r"|\(\s*[\d.]+"
    r")"
)
_PACKED_MATH_AFTER_PAREN = re.compile(
    r"(\))[ \t]+(?="
    r"[\d.]+\s*[×xX+\-÷/=]"
    r"|\(\s*[\d.]+\s*[+×xX\-÷/=]"
    r")"
)
# 注意：不要擅自补「=」，OCR 后的数字可能不是该算式的得数
# 算式结果后接下一条算式 / 换算
_AFTER_EQ_RESULT = re.compile(
    r"(=\s*[\d.]+(?:\s*(?:元|角|分))?)\s+(?="
    r"[\d.]+(?:\s*(?:元|角|分))?\s*[×xX÷+\-=]"
    r")"
)
# 单位后接下一条带运算符的算式：27元 5角 × 3
_UNIT_THEN_EQ = re.compile(
    r"((?:元|角|分))\s+(?=[\d.]+\s*(?:元|角|分)?\s*[×xX÷+\-=])"
)
# 裸结果后接「数字+单位+运算」：28.5 9元 × 3
_BARE_THEN_EQ = re.compile(
    r"(?<![×xX÷+\-=]\s)(?<!=\s)([\d.]+)\s+(?=[\d.]+\s*(?:元|角|分)\s*[×xX÷+\-=])"
)
# 算式/单位后接中文题干：…5角 买3个…
_EQ_THEN_ZH = re.compile(
    r"((?:元|角|分)|[\d.]+)\s+(?="
    r"[\u4e00-\u9fff]{0,6}(?:买|求|一共|怎样|需要|多少|还剩|已知|可以)"
    r")"
)
_SECTION_TITLES = frozenset(
    {
        "整理和复习",
        "做一做",
        "试一试",
        "练一练",
        "思考题",
        "小结",
        "小数乘整数",
        "小数乘小数",
        "小数乘法",
        "整数乘法",
        "整数乘小数",
    }
)
# 无等号的「运算 + 又一个裸数字」：关系不明，整段不展示
_AMBIG_MATH_CLUSTER = re.compile(
    r"[\d.]+\s*[+\-×xX÷]\s*[\d.]+\s+[\d.]"
)


def _is_displayable_line(line: str) -> bool:
    """只保留读者能独立读懂的行；标题碎片、无等号的残式一律不展示。"""
    s = line.strip()
    if not s:
        return False
    # 小节/栏目名是教材版式，不是可读内容（章名已在卡片标签里）
    if s in _SECTION_TITLES or _HEADING_LINE.match(s):
        return False
    # 带题干的题号行
    if re.match(r"^[（(]\s*\d+\s*[）)]\s*\S", s):
        return True
    # 明确等式 / 换算（但若仍夹着关系不明的糊块则丢掉整行）
    if "=" in s:
        if _AMBIG_MATH_CLUSTER.search(s):
            return False
        return True
    # 完整中文句或问句
    if re.search(r"[。！？；?!…]", s):
        return True
    zh_count = len(re.findall(r"[\u4e00-\u9fff]", s))
    if zh_count >= 6:
        return True
    # 关系不明的数字糊块 / 无等号残式：不展示
    if _AMBIG_MATH_CLUSTER.search(s):
        return False
    if re.fullmatch(r"[\d.\s×xX+\-÷/=()（）·•元角分]+", s):
        return False
    if re.search(r"[×xX÷+\-]", s) and "=" not in s:
        return False
    return zh_count >= 4


def _line_is_complete(line: str) -> bool:
    s = line.strip()
    if not s:
        return False
    if s.endswith(("。", "！", "？", "；", "!", "?", "…", "）", ")")):
        return True
    if "=" in s and re.search(r"=\s*\S", s):
        return True
    return False


def _pack_readable_lines(lines: List[str]) -> List[str]:
    """默认连成完整句；只在题号、完整句末、完整等式之间换行。"""
    if not lines:
        return []
    out: List[str] = [lines[0]]
    for line in lines[1:]:
        prev = out[-1]
        new_item = bool(re.match(r"^[（(]\s*\d+\s*[）)]", line))
        note_line = bool(re.match(r"^[（(]得数", line))
        if new_item:
            out.append(line)
            continue
        # 「(得数保留…)」贴到上一问后面
        if note_line and prev.endswith(("？", "?", "。", "!")):
            out[-1] = f"{prev} {line}"
            continue
        if prev in _SECTION_TITLES or _HEADING_LINE.match(prev) or line in _SECTION_TITLES:
            out.append(line)
            continue
        # 上一行已是完整句，下一行另起
        if prev.endswith(("。", "！", "？", "；", "!", "?", "…")) and not note_line:
            out.append(line)
            continue
        # 完整等式后不要粘中文题干 / 下一条等式
        prev_eq = "=" in prev and bool(re.search(r"[元角分\d.]\s*$", prev))
        if prev_eq and (
            "=" in line or re.match(r"[\u4e00-\u9fff]", line) or re.match(r"^[\d(（]", line)
        ):
            out.append(line)
            continue
        # 其余一律粘回，修「相当于｜人民币」「日｜本」这类误断
        if re.search(r"[\d.]$", prev) and re.match(r"[\d.]", line):
            out[-1] = f"{prev} {line}"
        elif re.search(r"[A-Za-z]$", prev) and re.match(r"[A-Za-z]", line):
            out[-1] = f"{prev} {line}"
        elif prev.endswith((")", "）")) and re.match(r"^[\d(（]", line):
            out.append(line)
        else:
            out[-1] = prev + line
    return out


def _drop_incomplete_tail(lines: List[str]) -> List[str]:
    """去掉末尾半截句，避免「1美元兑换人民」这种读不通的收尾。"""
    while lines and not _line_is_complete(lines[-1]):
        if len(lines) == 1 and len(re.findall(r"[\u4e00-\u9fff]", lines[-1])) >= 8:
            break
        lines.pop()
    return lines


def _scrub_ambig_math(text: str) -> str:
    """删掉贴在真等式前面的「a op b 裸数字」糊块。"""
    return re.sub(
        r"[\d.]+\s*[+\-×xX÷]\s*[\d.]+\s+[\d.]+\s+(?=[\d.]+\s*(?:元|角|分)\s*[×xX÷+\-=])",
        "",
        text,
    )


def _layout_textbook_excerpt(text: str) -> str:
    """整理为可读段落：完整句 + 完整等式；版式碎片与半截句丢掉。"""
    if not text:
        return ""
    out = text
    out = _SECTION_INLINE.sub(r"\n\1\n", out)
    out = _ITEM_NO.sub(r"\n\1", out)
    out = _scrub_ambig_math(out)
    # 句末换行，但不拆「。」后紧跟的右括号
    out = re.sub(r"([。！？；!?;])\s*(?![）)])", r"\1\n", out)
    out = re.sub(r"；\s*", "\n", out)
    out = _AFTER_EQ_RESULT.sub(r"\1\n", out)
    out = _UNIT_THEN_EQ.sub(r"\1\n", out)
    out = _BARE_THEN_EQ.sub(r"\1\n", out)
    out = _EQ_THEN_ZH.sub(r"\1\n", out)
    out = _PACKED_MATH.sub(r"\1\n", out)
    out = _PACKED_MATH_AFTER_PAREN.sub(r"\1\n", out)
    out = re.sub(r"[ \t]+", " ", out)
    out = re.sub(r" *\n *", "\n", out)
    out = re.sub(r"\n{3,}", "\n\n", out)
    lines = [ln.strip() for ln in out.split("\n") if ln.strip()]
    lines = _pack_readable_lines(lines)
    lines = [ln for ln in lines if _is_displayable_line(ln)]
    lines = _drop_incomplete_tail(lines)
    return "\n".join(lines)


def make_textbook_readable(text: str, *, max_chars: Optional[int] = 720) -> str:
    """把 PDF/OCR 碎行拼成可读短文，供教材依据展示与检索片段使用。"""
    if not text:
        return ""

    normalized = (
        text.replace("\r\n", "\n")
        .replace("\u00a0", " ")
        .replace("\u3000", " ")
    )
    raw_lines = [re.sub(r"[ \t]+", " ", line).strip() for line in normalized.split("\n")]
    lines = [line for line in raw_lines if line]
    # 去掉孤立页码/项目符号
    lines = [
        line
        for line in lines
        if not re.fullmatch(r"\d{1,3}", line)
        and not re.fullmatch(r"[·•\-—_…]{1,6}", line)
    ]
    if not lines:
        return ""

    parts: List[str] = []

    def _append_joined(prev: str, nxt: str) -> str:
        if not prev:
            return nxt
        if prev.endswith(("\n", " ")):
            return prev + nxt
        # 两段都像算式：空格粘上，后面统一按算式换行
        if ("=" in prev or _MATHISH_LINE.match(prev)) and (
            "=" in nxt or _MATHISH_LINE.match(nxt) or re.match(r"^[\d.]", nxt)
        ):
            return f"{prev} {nxt}"
        if re.search(r"[元角分]$", prev) and re.match(r"[\d\u4e00-\u9fff]", nxt):
            return f"{prev} {nxt}"
        if re.search(r"[A-Za-z0-9.]$", prev) and re.match(r"[A-Za-z0-9.]", nxt):
            return f"{prev} {nxt}"
        if re.match(r"^[×xX+\-÷/=]", nxt):
            return f"{prev} {nxt}"
        if re.search(r"[\u4e00-\u9fff]$", prev) and re.match(r"[\u4e00-\u9fff]", nxt):
            return prev + nxt
        return f"{prev} {nxt}"

    for line in lines:
        is_heading = bool(_HEADING_LINE.match(line)) and len(line) <= 36
        if is_heading:
            if parts and parts[-1] != "\n":
                parts.append("\n")
            parts.append(line)
            parts.append("\n")
            continue

        if not parts:
            parts.append(line)
            continue

        prev = parts[-1]
        if prev == "\n":
            parts.append(line)
            continue

        ended_sentence = prev.endswith(("。", "！", "？", "；", "!", "?", ";", "…"))
        if ended_sentence:
            # 句号后的「(得数…)」说明贴回上一句
            if re.match(r"^[（(]得数", line):
                parts[-1] = f"{prev} {line}"
                continue
            parts.append("\n")
            parts.append(line)
            continue

        if re.match(r"^[（(]\s*\d+\s*[）)]", line):
            parts.append("\n")
            parts.append(line)
            continue

        # 中文未收尾：强制粘连，禁止因行宽把「日本」拆开
        if re.search(r"[\u4e00-\u9fff，、,]$", prev) and re.match(
            r"[\u4e00-\u9fff0-9（(]", line
        ):
            parts[-1] = _append_joined(prev, line)
            continue

        short_or_broken = (
            len(line) <= 16
            or len(prev) <= 16
            or bool(_MATHISH_LINE.match(line))
            or bool(_MATHISH_LINE.match(prev))
        )

        if short_or_broken or len(prev) < 48:
            parts[-1] = _append_joined(prev, line)
        else:
            parts.append("\n")
            parts.append(line)

    out = _layout_textbook_excerpt("".join(parts))

    if max_chars is not None and len(out) > max_chars:
        cut = out[:max_chars]
        for sep in ("\n", "。", "！", "？", "；"):
            pos = cut.rfind(sep)
            if pos >= int(max_chars * 0.55):
                cut = cut[: pos + (0 if sep == "\n" else 1)]
                break
        # 截断后丢掉半截尾行，宁可短一点也不留「兑换人民」
        kept = [ln.strip() for ln in cut.split("\n") if ln.strip()]
        kept = _drop_incomplete_tail(kept)
        out = "\n".join(kept)
    return out


@dataclass
class TextbookSnippet:
    text: str
    score: float
    chunk_index: int
    source_file: Optional[str] = None
    chapter_title: Optional[str] = None

    def to_dict(self) -> Dict[str, Any]:
        payload: Dict[str, Any] = {
            "text": make_textbook_readable(self.text),
            "score": round(self.score, 4),
            "chunk_index": self.chunk_index,
            "source_file": self.source_file,
        }
        if self.chapter_title:
            payload["chapter_title"] = self.chapter_title
        return payload


def expand_short_snippet_with_neighbors(
    snippet: TextbookSnippet,
    chunks_by_index: Dict[int, CourseSourceChunk],
    *,
    min_chars: int = MIN_SNIPPET_CHARS,
    target_chars: int = EXPAND_TARGET_CHARS,
    max_radius: int = EXPAND_MAX_RADIUS,
) -> TextbookSnippet:
    """教材片段过短时，按 chunk_index 向上/下拼接相邻上下文。"""
    base = (snippet.text or "").strip()
    if len(base) >= min_chars:
        return snippet

    before: List[str] = []
    after: List[str] = []
    total = len(base)
    center = int(snippet.chunk_index)

    for radius in range(1, max_radius + 1):
        if total >= target_chars:
            break
        for neighbor_idx, bucket in (
            (center - radius, before),
            (center + radius, after),
        ):
            neighbor = chunks_by_index.get(neighbor_idx)
            if not neighbor:
                continue
            piece = make_textbook_readable(neighbor.content or "", max_chars=700).strip()
            if not piece:
                continue
            # 避免与已有文本完全重复
            haystack = "\n".join([*before, base, *after])
            if piece in haystack:
                continue
            if neighbor_idx < center:
                bucket.insert(0, piece)
            else:
                bucket.append(piece)
            total += len(piece)
            if total >= target_chars:
                break

    merged = "\n\n".join([*before, base, *after]).strip()
    if not merged:
        return snippet
    return TextbookSnippet(
        text=merged[: target_chars + 200],
        score=snippet.score,
        chunk_index=snippet.chunk_index,
        source_file=snippet.source_file,
        chapter_title=snippet.chapter_title,
    )


def expand_short_snippets(
    snippets: List[TextbookSnippet],
    chunks: List[CourseSourceChunk],
    *,
    min_chars: int = MIN_SNIPPET_CHARS,
    target_chars: int = EXPAND_TARGET_CHARS,
) -> List[TextbookSnippet]:
    if not snippets or not chunks:
        return snippets
    by_index = {int(c.chunk_index): c for c in chunks if c is not None}
    return [
        expand_short_snippet_with_neighbors(
            s,
            by_index,
            min_chars=min_chars,
            target_chars=target_chars,
        )
        for s in snippets
    ]


def _split_source_text(text: str) -> List[str]:
    cleaned = make_textbook_readable(text or "", max_chars=None)
    if not cleaned:
        return []

    # 先按空行/标题切，再按长度滑窗
    rough = re.split(r"\n{2,}", cleaned)
    pieces: List[str] = []
    for block in rough:
        block = block.strip()
        if not block:
            continue
        if len(block) <= CHUNK_SIZE:
            pieces.append(block)
            continue
        start = 0
        while start < len(block):
            end = min(len(block), start + CHUNK_SIZE)
            pieces.append(block[start:end].strip())
            if end >= len(block):
                break
            start = max(end - CHUNK_OVERLAP, start + 1)
    return [p for p in pieces if len(p) >= 40][:MAX_CHUNKS_PER_COURSE]


def _tokenize(text: str) -> set[str]:
    lowered = (text or "").lower()
    # 中文按连续字串 + 英文词
    zh = re.findall(r"[\u4e00-\u9fff]{2,}", lowered)
    en = re.findall(r"[a-zA-Z][a-zA-Z0-9_\-]{1,}", lowered)
    nums = re.findall(r"\d+(?:\.\d+)?", lowered)
    tokens = set(zh + en + nums)
    # 额外：中文 2-gram 提升召回
    for span in zh:
        if len(span) >= 4:
            for i in range(len(span) - 1):
                tokens.add(span[i : i + 2])
    return tokens


def _score_chunk(query_tokens: set[str], content: str, chapter_title: Optional[str] = None) -> float:
    if not query_tokens:
        return 0.0
    content_tokens = _tokenize(content)
    if not content_tokens:
        return 0.0
    hit = len(query_tokens & content_tokens)
    if hit <= 0:
        return 0.0
    score = hit / (len(query_tokens) ** 0.5)
    if chapter_title:
        title = chapter_title.strip()
        title_tokens = _tokenize(title)
        if title_tokens & content_tokens:
            score *= 2.0
        # 标题子串命中：更强偏向当前章
        needle = title[:8] if len(title) >= 4 else title
        if needle and needle in content:
            score *= 1.6
    # 短块略加权，避免超长段霸榜
    score *= min(1.2, 400 / max(len(content), 1))
    return score


def _chunk_matches_chapter(content: str, chapter_title: Optional[str]) -> bool:
    if not chapter_title:
        return False
    title = chapter_title.strip()
    if not title:
        return False
    if title in content:
        return True
    needle = title[:8] if len(title) >= 4 else title
    if needle and needle in content:
        return True
    title_tokens = _tokenize(title)
    content_tokens = _tokenize(content)
    if not title_tokens:
        return False
    overlap = len(title_tokens & content_tokens)
    return overlap >= max(1, min(3, len(title_tokens)))


def _infer_chapter_label(content: str, chapter_title: Optional[str]) -> Optional[str]:
    if chapter_title and _chunk_matches_chapter(content, chapter_title):
        return chapter_title.strip()
    match = re.search(r"第[一二三四五六七八九十百零〇0-9]+[章节讲]\s*[^\n]{0,40}", content or "")
    if match:
        return match.group(0).strip()[:48]
    return chapter_title.strip() if chapter_title else None


async def index_course_source_text(
    db: AsyncSession,
    course_id: UUID,
    source_text: str,
    *,
    source_file: Optional[str] = None,
) -> int:
    pieces = _split_source_text(source_text)
    await db.execute(delete(CourseSourceChunk).where(CourseSourceChunk.course_id == course_id))
    if not pieces:
        await db.flush()
        return 0

    offset = 0
    for index, piece in enumerate(pieces):
        start = offset
        end = start + len(piece)
        db.add(
            CourseSourceChunk(
                course_id=course_id,
                chunk_index=index,
                content=piece,
                source_file=source_file,
                char_start=start,
                char_end=end,
            )
        )
        offset = end + 2
    await db.flush()
    return len(pieces)


async def ensure_course_chunks(db: AsyncSession, course: Course) -> int:
    count_result = await db.execute(
        select(func.count(CourseSourceChunk.id)).where(CourseSourceChunk.course_id == course.id)
    )
    existing = int(count_result.scalar() or 0)
    if existing > 0:
        return existing

    layout = course.ai_layout if isinstance(course.ai_layout, dict) else {}
    source_text = str(layout.get("source_text") or "").strip()
    if not source_text:
        return 0
    source_file = course.source_file_name
    return await index_course_source_text(
        db,
        course.id,
        source_text,
        source_file=source_file,
    )


async def retrieve_textbook_snippets(
    db: AsyncSession,
    course_id: UUID,
    query: str,
    *,
    chapter_title: Optional[str] = None,
    top_k: int = DEFAULT_TOP_K,
) -> List[TextbookSnippet]:
    course = await db.get(Course, course_id)
    if not course:
        return []

    await ensure_course_chunks(db, course)

    result = await db.execute(
        select(CourseSourceChunk)
        .where(CourseSourceChunk.course_id == course_id)
        .order_by(CourseSourceChunk.chunk_index.asc())
        .limit(MAX_CHUNKS_PER_COURSE)
    )
    chunks = list(result.scalars().all())
    if not chunks:
        return []

    query_tokens = _tokenize(query)
    if chapter_title:
        query_tokens |= _tokenize(chapter_title)
    if not query_tokens:
        # 无有效 query 时返回前几段作兜底
        picked = [
            TextbookSnippet(
                text=make_textbook_readable(c.content, max_chars=900),
                score=0.01,
                chunk_index=c.chunk_index,
                source_file=c.source_file,
                chapter_title=_infer_chapter_label(c.content, chapter_title),
            )
            for c in chunks[:top_k]
        ]
        return expand_short_snippets(picked, chunks)

    scored: List[TextbookSnippet] = []
    for chunk in chunks:
        score = _score_chunk(query_tokens, chunk.content, chapter_title=chapter_title)
        if score <= 0:
            continue
        scored.append(
            TextbookSnippet(
                text=make_textbook_readable(chunk.content, max_chars=900),
                score=score,
                chunk_index=chunk.chunk_index,
                source_file=chunk.source_file,
                chapter_title=_infer_chapter_label(chunk.content, chapter_title),
            )
        )

    scored.sort(key=lambda item: item.score, reverse=True)
    limit = max(1, min(top_k, 8))

    # 当前章优先：先填章内命中，再补全书高分片段
    if chapter_title:
        chapter_hits = [s for s in scored if _chunk_matches_chapter(s.text, chapter_title)]
        others = [s for s in scored if s not in chapter_hits]
        ordered = chapter_hits + others
        picked = ordered[:limit]
    else:
        picked = scored[:limit]

    # 片段过短 → 拼接相邻 chunk，提升命题可用上下文
    expanded = expand_short_snippets(picked, chunks)
    total_chars = sum(len((s.text or "").strip()) for s in expanded)
    # 总 grounding 仍偏短：再扩一轮（更大目标长度）
    if expanded and total_chars < 1200:
        expanded = expand_short_snippets(
            expanded,
            chunks,
            min_chars=max(MIN_SNIPPET_CHARS, 400),
            target_chars=EXPAND_TARGET_CHARS + 500,
        )
    return expanded

import asyncio
import json
import logging
import re
from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional, Sequence, Tuple

from app.core.config import settings
from app.services.chapter_latex import normalize_chapter_content_latex
from app.services.llm_json_utils import parse_llm_json
from app.services.llm_service import LLMServiceFactory

logger = logging.getLogger(__name__)

MAX_SOURCE_CHARS = 28000
MAX_CHAPTER_SOURCE_CHARS = 6000
# 章节练习：题型随章节内容自适应；每种题型难度 基础+进阶+挑战 = 3+4+3
ALL_EXERCISE_ITEM_TYPES = (
    "mcq",
    "mcq_multi",
    "true_false",
    "fill_blank",
    "short_answer",
    "essay",
    "drawing",
    "coding",
)
# 客观题（规则判分）
OBJECTIVE_EXERCISE_TYPES = {"mcq", "mcq_multi", "true_false", "fill_blank"}
# 开放题（AI 等价判分）
AI_GRADED_EXERCISE_TYPES = {"short_answer", "essay", "drawing", "coding"}
DIFFICULTY_BASIC = 1  # 基础
DIFFICULTY_INTERMEDIATE = 2  # 进阶
DIFFICULTY_CHALLENGE = 3  # 挑战
DIFFICULTY_LEVELS = (DIFFICULTY_BASIC, DIFFICULTY_INTERMEDIATE, DIFFICULTY_CHALLENGE)
DIFFICULTY_LABELS_ZH = {
    DIFFICULTY_BASIC: "基础",
    DIFFICULTY_INTERMEDIATE: "进阶",
    DIFFICULTY_CHALLENGE: "挑战",
}
# 每个题型独立：基础3 + 进阶4 + 挑战3
EXERCISES_BY_DIFFICULTY = {
    DIFFICULTY_BASIC: 3,
    DIFFICULTY_INTERMEDIATE: 4,
    DIFFICULTY_CHALLENGE: 3,
}
EXERCISES_PER_TYPE = sum(EXERCISES_BY_DIFFICULTY.values())  # 10
# 兼容旧名：表示「单档默认题量」时取基础档；分档请用 exercises_for_difficulty()
EXERCISES_PER_DIFFICULTY = EXERCISES_BY_DIFFICULTY[DIFFICULTY_BASIC]
ITEM_TYPE_LABELS_ZH = {
    "mcq": "单选题",
    "mcq_multi": "多选题",
    "true_false": "判断题",
    "fill_blank": "填空题",
    "short_answer": "简答题/计算题",
    "essay": "论述题",
    "drawing": "画图题/填图题",
    "coding": "编程题",
}
MIN_TYPES_PER_CHAPTER = 2
MAX_TYPES_PER_CHAPTER = 4
MIN_EXERCISES_PER_CHAPTER = MIN_TYPES_PER_CHAPTER * EXERCISES_PER_TYPE  # 20
MAX_EXERCISES_PER_CHAPTER = MAX_TYPES_PER_CHAPTER * EXERCISES_PER_TYPE  # 40
EXERCISE_ENRICH_CONCURRENCY = 3
# 上层生成：首次 + 最多 2 次重试
EXERCISE_GENERATION_MAX_RETRIES = 2
EXERCISE_QUOTA_FAIL_MESSAGE = "部分题型题目生成数量不足，建议调整章节范围后重新生成"
_PLACEHOLDER_FILLER_STEM_RE = re.compile(r"^【[^】]{0,24}补\d+】")
_PLACEHOLDER_SHELL_STEM_RE = re.compile(
    r"(结合[「『《].{0,40}[」』》].{0,12}完成本题练习)|(请完成一道与.{0,40}相关的练习)"
)


@dataclass
class ExerciseQuotaMissing:
    item_type: str
    difficulty: int
    difficulty_label: str
    have: int
    need: int

    def to_dict(self) -> Dict[str, Any]:
        return {
            "item_type": self.item_type,
            "item_type_label": ITEM_TYPE_LABELS_ZH.get(self.item_type, self.item_type),
            "difficulty": self.difficulty,
            "difficulty_label": self.difficulty_label,
            "have": self.have,
            "need": self.need,
            "missing": max(0, self.need - self.have),
        }


@dataclass
class ExerciseNormalizeResult:
    exercises: List[Dict[str, Any]] = field(default_factory=list)
    is_valid: bool = True
    missing: List[ExerciseQuotaMissing] = field(default_factory=list)
    counts: Dict[str, Dict[str, int]] = field(default_factory=dict)
    allowed_types: List[str] = field(default_factory=list)

    def to_report(self) -> Dict[str, Any]:
        return {
            "is_valid": self.is_valid,
            "missing": [m.to_dict() for m in self.missing],
            "counts": self.counts,
            "allowed_types": list(self.allowed_types),
            "total": len(self.exercises),
        }


class ExerciseQuotaInsufficientError(Exception):
    """严格模式下题型×难度配额未达标（重试耗尽后抛出）。"""

    def __init__(
        self,
        message: str = EXERCISE_QUOTA_FAIL_MESSAGE,
        *,
        missing: Optional[List[Dict[str, Any]]] = None,
        report: Optional[Dict[str, Any]] = None,
        exercises: Optional[List[Dict[str, Any]]] = None,
        chapter_draft: Optional[Dict[str, Any]] = None,
    ) -> None:
        super().__init__(message)
        self.message = message
        self.missing = missing or []
        self.report = report or {}
        self.exercises = exercises or []
        # 活书块「精讲+练习」同一次生成时：精讲已成功但练习未达标，供路由先落库正文
        self.chapter_draft = chapter_draft or None


def exercises_for_difficulty(difficulty: int) -> int:
    return int(EXERCISES_BY_DIFFICULTY.get(int(difficulty), EXERCISES_BY_DIFFICULTY[DIFFICULTY_BASIC]))


def resolve_exercise_quota_mode(override: Optional[str] = None) -> str:
    """返回 strict | loose。"""
    raw = (override or getattr(settings, "exercise_quota_mode", None) or "strict").strip().lower()
    return "loose" if raw in {"loose", "relaxed", "lenient"} else "strict"


def _is_placeholder_filler_stem(stem: str) -> bool:
    text = (stem or "").strip()
    if not text:
        return True
    if _PLACEHOLDER_FILLER_STEM_RE.search(text):
        return True
    if _PLACEHOLDER_SHELL_STEM_RE.search(text):
        return True
    return False


# 教材 grounding 偏短时优先剔除的「重」题型（不易稳定产出）
_GROUNDING_HEAVY_TYPES = ("essay", "coding", "drawing", "mcq_multi")
_GROUNDING_LIGHT_TYPES = ("mcq", "fill_blank", "short_answer", "true_false")


def grounding_text_stats(snippets: Optional[Sequence[str]], extra: str = "") -> Dict[str, int]:
    parts = [str(s).strip() for s in (snippets or []) if str(s).strip()]
    if (extra or "").strip():
        parts.append(extra.strip())
    joined = "\n\n".join(parts)
    return {
        "snippet_count": len([s for s in (snippets or []) if str(s).strip()]),
        "total_chars": len(joined),
        "max_snippet_chars": max((len(s) for s in parts), default=0),
    }


def adapt_exercise_types_for_grounding(
    types: Sequence[str],
    *,
    grounding_text: str = "",
    key_points: Optional[List[str]] = None,
    chapter_title: str = "",
) -> List[str]:
    """依据教材片段长度与知识点数，动态收缩不易产出的题型。"""
    selected = [t for t in types if t in ALL_EXERCISE_ITEM_TYPES]
    if not selected:
        selected = list(DEFAULT_EXERCISE_ITEM_TYPES)

    chars = len((grounding_text or "").strip())
    points_n = len([str(p).strip() for p in (key_points or []) if str(p).strip()])
    original = list(selected)

    if chars < 360 or points_n <= 1:
        light = [t for t in selected if t in _GROUNDING_LIGHT_TYPES]
        if not light:
            light = [t for t in DEFAULT_EXERCISE_ITEM_TYPES if t in _GROUNDING_LIGHT_TYPES]
        selected = light[:2] or list(DEFAULT_EXERCISE_ITEM_TYPES)[:2]
    elif chars < 900:
        selected = [t for t in selected if t not in _GROUNDING_HEAVY_TYPES]
        if len(selected) < MIN_TYPES_PER_CHAPTER:
            for fallback in DEFAULT_EXERCISE_ITEM_TYPES:
                if fallback not in selected:
                    selected.append(fallback)
                if len(selected) >= MIN_TYPES_PER_CHAPTER:
                    break

    selected = selected[:MAX_TYPES_PER_CHAPTER]
    if selected != original:
        logger.info(
            "[Course Exercises] adapt types for thin grounding (%s chars, %s KPs) %s -> %s [%s]",
            chars,
            points_n,
            original,
            selected,
            chapter_title or "-",
        )
    return selected


def filter_valid_exercises_for_accept(exercises: Any) -> List[Dict[str, Any]]:
    """宽松落库：只保留非占位、通过基础规范化的有效题。"""
    if not isinstance(exercises, list):
        return []
    out: List[Dict[str, Any]] = []
    seen: set[str] = set()
    for raw in exercises:
        item = _normalize_exercise(raw) if isinstance(raw, dict) else None
        if not item or _is_meta_exercise(item) or _is_placeholder_filler_stem(str(item.get("stem") or "")):
            continue
        if not _exercise_passes_quality(item):
            # 接受端略宽松：至少要有题干与题型
            if len(str(item.get("stem") or "").strip()) < 8:
                continue
        key = _stem_dedupe_key(str(item.get("stem") or ""))
        if key and key in seen:
            continue
        if key:
            seen.add(key)
        out.append(item)
    return sort_exercises_by_type(out)

# 默认/兜底题型（当章节特征不明显时）
DEFAULT_EXERCISE_ITEM_TYPES = ("mcq", "fill_blank", "short_answer")
EXERCISE_ITEM_TYPES = DEFAULT_EXERCISE_ITEM_TYPES  # 向后兼容
MIN_EXERCISES_BY_TYPE = {item_type: EXERCISES_PER_TYPE for item_type in DEFAULT_EXERCISE_ITEM_TYPES}

# 小学常见章节 → 知识点锚点（错题归因用，避免把整道题干当「知识点」）
PRIMARY_MATH_CHAPTER_FOCI = {
    "小数乘法": [
        "小数乘整数",
        "小数乘小数",
        "积的近似数",
        "积的小数位数",
        "整数乘法运算律推广到小数",
    ],
    "小数除法": ["除数是整数的除法", "除数是小数的除法", "商的小数点", "商的近似数", "循环小数"],
    "位置": ["数对表示位置", "根据数对找位置", "方向与路线"],
    "可能性": ["可能与一定", "不可能事件", "可能性大小比较", "简单统计与预测"],
    "简易方程": ["用字母表示数", "方程的意义", "解方程", "列方程解决实际问题"],
    "多边形的面积": ["平行四边形面积", "三角形面积", "梯形面积", "组合图形面积"],
    "植树问题": ["两端都栽", "两端不栽", "环形栽树", "方阵问题"],
    "数学广角": ["植树问题", "两端都栽", "两端不栽", "间隔与棵数"],
    "总复习": ["数与运算综合", "图形与几何综合", "统计与可能性综合"],
}

# 知识点卡片：摘要/法则/建议（避免把教材 OCR 碎片直接塞进详情）
PRIMARY_MATH_CONCEPT_CARDS: Dict[str, Dict[str, Any]] = {
    "小数乘整数": {
        "summary": (
            "「小数乘整数」属于「小数乘法」。可先把小数扩大成整数再乘，"
            "或按整数乘法算出积后，按小数的位数确定积的小数点位置。"
        ),
        "key_points": [
            "小数乘整数，积的小数位数与因数中小数的位数相同",
            "可先按整数相乘，再从积的右边起数出相应位数点上小数点",
            "积的末尾 0 要去掉；位数不够时在左边补 0",
        ],
        "study_suggestion": (
            "① 先明确因数中小数有几位，积就应有几位小数；"
            "② 点小数点后检查末尾 0 是否去掉、位数不够是否补 0；"
            "③ 用「扩大 10/100 倍再缩小」验算 2–3 题后进入练习。"
        ),
    },
    "小数乘小数": {
        "summary": (
            "「小数乘小数」属于「小数乘法」。计算时先把两个因数都看作整数相乘，"
            "再根据两个因数小数位数的和确定积的小数位数，并点上小数点。"
        ),
        "key_points": [
            "先按整数乘法算出积（暂时不看小数点）",
            "积的小数位数 = 两个因数小数位数之和",
            "从积的右边起数出相应位数，点上小数点",
            "积的末尾 0 要去掉（如 2.50 → 2.5）",
            "位数不够时，在积的左边补 0 再点小数点",
        ],
        "study_suggestion": (
            "① 竖式前先数清两个因数各有几位小数，相加得到积应有的小数位数；"
            "② 点完小数点后专查三处易错：小数点位置、末尾 0 是否去掉、位数不够是否补 0；"
            "③ 用「先扩大再缩小」验算 2–3 题，再进入本章练习。"
        ),
    },
    "积的近似数": {
        "summary": (
            "「积的近似数」属于「小数乘法」。当实际问题只需保留一定精确度时，"
            "用四舍五入等方法求出积的近似数。"
        ),
        "key_points": [
            "先按小数乘法算出积（或足够位数的积）",
            "按题目要求保留整数或小数位数",
            "用四舍五入（或题目指定方法）取近似数",
            "写结果时注明近似意义（约等于）",
        ],
        "study_suggestion": (
            "① 先看清题目要保留到哪一位；"
            "② 看保留位的下一位决定舍还是入；"
            "③ 对照教材例题检查「先算精确积再取近似」的顺序，完成 2–3 题。"
        ),
    },
    "积的小数位数": {
        "summary": (
            "「积的小数位数」是小数乘法的核心规则：积的小数位数等于两个因数小数位数的和，"
            "并据此确定小数点位置。"
        ),
        "key_points": [
            "积的小数位数 = 各因数小数位数之和",
            "与因数是否含 0、是否先约分无关，先按规则定位再化简",
            "末尾 0 去掉后，书写位数变少，但计算时仍按位数之和定位",
        ],
        "study_suggestion": (
            "① 每做一题先口头报出「几位小数 × 几位小数 → 积应有几位」；"
            "② 刻意练「末尾有 0」「需要补 0」两类题；"
            "③ 错题只订正小数点位置，直到连续做对 3 题。"
        ),
    },
    "整数乘法运算律推广到小数": {
        "summary": (
            "整数乘法的交换律、结合律和分配律对小数乘法同样适用，"
            "可用来使小数乘法计算更简便。"
        ),
        "key_points": [
            "交换律：a×b = b×a（小数同样成立）",
            "结合律：(a×b)×c = a×(b×c)",
            "分配律：(a+b)×c = a×c + b×c",
            "先观察能否凑整或提取公因数，再动笔计算",
        ],
        "study_suggestion": (
            "① 先判断用哪一条运算律能简便；"
            "② 在草稿上写出简算过程，再与直接计算对照验算；"
            "③ 每天练 2 道「小数 + 运算律」题巩固。"
        ),
    },
    "除数是整数的除法": {
        "summary": "除数是整数时，按整数除法算出商，并按被除数的小数点位置对齐点上商的小数点。",
        "key_points": [
            "商的小数点与被除数的小数点对齐",
            "除到哪一位不够除就补 0 继续除",
            "整数部分不够除时，商的整数部分写 0",
        ],
        "study_suggestion": (
            "① 先对齐小数点再写竖式；"
            "② 重点练「不够除补 0」；"
            "③ 用乘法验算商×除数是否等于被除数。"
        ),
    },
    "除数是小数的除法": {
        "summary": "除数是小数时，先把除数转化为整数（被除数同步扩大相同倍数），再按除数是整数的除法计算。",
        "key_points": [
            "除数扩大成整数，被除数扩大相同倍数",
            "再按「除数是整数」的方法计算",
            "商的大小不变，注意小数点移动次数一致",
        ],
        "study_suggestion": (
            "① 先数除数小数位数，被除数小数点移动同样位数；"
            "② 转化后再除，避免边除边移点；"
            "③ 用乘法验算并检查易错的小数点移动。"
        ),
    },
    "用字母表示数": {
        "summary": (
            "「用字母表示数」属于「简易方程」。用字母可以简明地表示数量关系、运算定律和计算公式，"
            "为列方程做准备。"
        ),
        "key_points": [
            "字母可以表示数，也可表示数量关系",
            "含字母的式子要写清运算顺序与单位（如需）",
            "同一题中同一字母表示同一个数",
            "把文字关系翻译成含字母的式子",
        ],
        "study_suggestion": (
            "① 先把题中「多多少、少多少、几倍」翻译成加减乘；"
            "② 练习用字母写运算定律与简单公式；"
            "③ 检查同一字母前后是否表示同一数量。"
        ),
    },
    "方程的意义": {
        "summary": (
            "「方程的意义」属于「简易方程」。方程是含有未知数的等式；"
            "使等式成立的未知数的值叫做方程的解。"
        ),
        "key_points": [
            "方程必须同时具备：含有未知数、是等式",
            "方程的解：能使方程左右两边相等的未知数取值",
            "解方程：求方程的解的过程",
            "检验：把求得的值代入原方程，看两边是否相等",
        ],
        "study_suggestion": (
            "① 先会判断「是不是方程」（有未知数 + 是等式）；"
            "② 分清「方程的解」与「解方程」两个概念；"
            "③ 每次求解后都代入检验。"
        ),
    },
    "解方程": {
        "summary": (
            "「解方程」属于「简易方程」。依据等式性质，通过移项、合并同类项等步骤"
            "求出未知数的值，并检验。"
        ),
        "key_points": [
            "等式两边同时加/减同一个数，等式仍成立",
            "等式两边同时乘/除同一个不为 0 的数，等式仍成立",
            "常见步骤：去括号 → 移项 → 合并 → 系数化为 1",
            "最后把结果代入原方程检验",
        ],
        "study_suggestion": (
            "① 每一步都写明依据的等式性质；"
            "② 移项时注意变号，系数化为 1 时两边同除；"
            "③ 养成代入检验的习惯，专攻易错的符号错误。"
        ),
    },
    "列方程解决实际问题": {
        "summary": (
            "「列方程解决实际问题」属于「简易方程」。先设未知数，再根据数量关系列出方程，"
            "解方程并检验、作答。"
        ),
        "key_points": [
            "审题：找出已知量、未知量和等量关系",
            "设未知数（带单位），常用 x 表示",
            "按等量关系列方程，再求解",
            "检验是否符合题意，并写完整答句",
        ],
        "study_suggestion": (
            "① 先用一句话写出「什么等于什么」的等量关系；"
            "② 再设未知数并翻译成方程；"
            "③ 解完后检查是否满足题中全部条件，再写答。"
        ),
    },
}


def lookup_primary_math_concept_card(title: str) -> Optional[Dict[str, Any]]:
    name = (title or "").strip()
    if not name:
        return None
    if name in PRIMARY_MATH_CONCEPT_CARDS:
        return PRIMARY_MATH_CONCEPT_CARDS[name]
    for key, card in PRIMARY_MATH_CONCEPT_CARDS.items():
        if key in name or name in key:
            return card
    return None


# 浙大盛骤《概率论与数理统计》第五版常见目录 → 命题锚点（PDF 无法抽文本时仍可出真题）
TEXTBOOK_CHAPTER_FOCI = {
    "随机事件与概率": [
        "样本空间与随机事件",
        "事件的并交差与互斥",
        "概率公理与性质",
        "古典概型与几何概型",
        "条件概率",
        "全概率公式与贝叶斯公式",
        "事件独立性",
    ],
    "随机变量及其分布": [
        "随机变量与分布函数",
        "离散型分布（0-1、二项、泊松等）",
        "连续型分布（均匀、指数、正态）",
        "概率密度与分布函数关系",
        "随机变量函数的分布",
    ],
    "多维随机变量": [
        "联合分布与边缘分布",
        "条件分布",
        "随机变量独立性",
        "二维正态分布",
        "随机变量函数的联合分布",
    ],
    "数字特征": [
        "数学期望及其性质",
        "方差与标准差",
        "协方差与相关系数",
        "矩与协方差矩阵",
        "切比雪夫不等式",
    ],
    "大数定律与中心极限定理": [
        "依概率收敛",
        "切比雪夫大数定律",
        "伯努利大数定律",
        "辛钦大数定律",
        "中心极限定理与近似计算",
    ],
    "样本与抽样分布": [
        "总体与样本",
        "统计量",
        "样本均值与样本方差",
        "卡方分布、t 分布、F 分布",
        "正态总体抽样分布",
    ],
    "参数估计": [
        "点估计",
        "矩估计",
        "最大似然估计",
        "估计量的无偏性与有效性",
        "区间估计与置信区间",
    ],
    "假设检验": [
        "原假设与备择假设",
        "显著性水平与拒绝域",
        "两类错误",
        "正态总体均值/方差检验",
        "拟合优度检验思想",
    ],
}

_META_STEM_MARKERS = (
    "最应该优先确认",
    "学习重点",
    "请用 2-3 句话概括",
    "材料中所有例子的页码",
    "跳过基础直接做综合题",
    "只记住标题不看内容",
    "下列说法最准确的是",
    "只需记住名称",
    "与本章其他知识点无关",
    "可独立跳过",
    "关键定义或公式：",
    "写出解题思路或说明易错点",
    "请完成一道与",
    "相关的练习：写出关键步骤",
    "下列哪一步最关键",
)

_GROUNDING_SNIPPET_SIZE = 700
_GROUNDING_TOP_K = 6
_MIN_GROUNDING_SNIPPET_CHARS = 280
_EXPAND_GROUNDING_TARGET_CHARS = 1100
_MIN_EXPLANATION_CHARS = 12
_BLANK_TOKEN_RE = re.compile(r"_{3,}|（\s*）|\(\s*\)|【\s*】|［\s*］|\[\s*\]|＿{2,}|□+")


def grounding_text_char_count(snippets: Sequence[str], *extra: str) -> int:
    total = sum(len(str(s).strip()) for s in snippets if str(s).strip())
    for part in extra:
        total += len(str(part or "").strip())
    return total


def filter_exercise_types_by_grounding_length(
    types: Sequence[str],
    grounding_chars: int,
) -> List[str]:
    """教材可用文本过短时，动态剔除不易凑满配额的题型，从源头降低生成失败。"""
    selected = [t for t in types if t in ALL_EXERCISE_ITEM_TYPES]
    drop: set[str] = set()
    if grounding_chars < 400:
        drop |= {"essay", "coding", "mcq_multi", "drawing"}
    elif grounding_chars < 800:
        drop |= {"essay", "coding", "mcq_multi"}
    elif grounding_chars < 1200:
        drop |= {"essay", "coding"}

    filtered = [t for t in selected if t not in drop]
    if len(filtered) < MIN_TYPES_PER_CHAPTER:
        for fallback_type in DEFAULT_EXERCISE_ITEM_TYPES:
            if fallback_type not in filtered and fallback_type not in drop:
                filtered.append(fallback_type)
            if len(filtered) >= MIN_TYPES_PER_CHAPTER:
                break
    # 极端短文仍保证至少默认客观+开放组合
    if not filtered:
        filtered = list(DEFAULT_EXERCISE_ITEM_TYPES)
    return filtered[:MAX_TYPES_PER_CHAPTER]


def _infer_audience_band(
    course_title: str = "",
    target_audience: str = "",
    chapter_title: str = "",
) -> str:
    """从课名/受众/章名推断学段，用于出题语气（不改 API schema）。"""
    text = f"{course_title or ''} {target_audience or ''} {chapter_title or ''}"
    if any(
        k in text
        for k in (
            "小学",
            "一年级",
            "二年级",
            "三年级",
            "四年级",
            "五年级",
            "六年级",
            "义务教育",
            "小数乘",
            "小数除",
            "植树问题",
            "简易方程",
            "多边形的面积",
            "数学广角",
            "用字母表示数",
        )
    ):
        return "primary"
    if any(k in text for k in ("初中", "七年级", "八年级", "九年级", "中考")):
        return "junior"
    if any(k in text for k in ("高中", "高考", "必修一", "必修二", "选择性必修")):
        return "senior"
    if any(k in text for k in ("大学", "高校", "本科", "概率论", "微积分", "线性代数")):
        return "college"
    return "general"


def _audience_system_role(band: str) -> str:
    if band == "primary":
        return "你是小学数学/科学资深教师兼命题专家，擅长按教材课后题风格出题。"
    if band == "junior":
        return "你是初中学科资深教师兼命题专家，擅长按课标与教材课后题风格出题。"
    if band == "senior":
        return "你是高中学科资深教师兼命题专家，擅长按高考与教材课后题风格出题。"
    if band == "college":
        return "你是高校课程授课教师兼命题专家，擅长按教材正式习题风格出题。"
    return "你是资深学科教师兼命题专家，擅长根据教材材料命制正式课后习题。"


def _audience_prompt_rules(band: str) -> List[str]:
    shared = [
        "含金量：题干必须有具体条件/数字/情境，能独立作答；禁止空泛布置题",
        "含金量：同批题目解题思路不得高度重复（禁止只换数字出多道同构题）",
        "含金量：挑战题必须比基础题多至少一步思维（综合、逆向、易错陷阱或组合条件）",
    ]
    if band == "primary":
        return [
            "学段：小学。题干用短句、多样生活情境（文具、路程、布料、水费、操场等），少用抽象术语",
            "情境轮换：禁止一章里反复出现「买苹果/妈妈超市买水果」；同类购物题最多 1 道，且商品要换",
            "题解步骤写清楚「先算什么、再算什么」，小学生能跟着做",
            "必须出可计算/可填写的具体题，禁止「下列说法最准确」「学习重点」「只需记住名称」等空泛题",
            "选择题选项应是具体数值或短结论，不要长篇学习方法描述",
            *shared,
        ]
    if band == "junior":
        return [
            "学段：初中。用语规范，可含适度抽象，但仍须有具体数字或图形条件",
            "干扰项要像常见错解，不要一眼假",
            *shared,
        ]
    if band == "senior":
        return [
            "学段：高中。可考查公式变形与综合应用，难度递进到中档综合题",
            "选择题干扰项应对应典型错因（漏条件、符号错、公式套错）",
            *shared,
        ]
    if band == "college":
        return [
            "学段：大学。题干贴近教材课后题，含具体参数、条件与可判分答案",
            *shared,
        ]
    return [
        "题目风格贴近教材课后题：有具体条件与可判分答案",
        *shared,
    ]


def _gold_content_rules(key_points: Optional[List[str]] = None) -> List[str]:
    """全章节通用的含金量约束：经典题型优先，不依赖为每章手写题库。"""
    points = [str(p).strip() for p in (key_points or []) if str(p).strip()][:8]
    rules = [
        "命题目标：贴近教材课后题/单元检测的经典考法，有区分度；禁止知识点名称填空或学习方法选择题",
        "教材用法：知识点必须来自本章；题干优先套用经典题型并更换数字/条件，禁止超纲；少编原创故事",
        "覆盖：优先覆盖 knowledge_points 中尚未充分考查的点；章内重要知识点不能整批缺席",
        "去重：同骨架仅换数字的题，同难度档内可保留有区分度的 2 道；跨题型同一应用故事只留 1 道",
        "应用情境：整章购物/超市类故事宜少（最多 1～2 道），计算章以算式/竖式/概念辨析为主",
        "每个题型题量：基础3、进阶4、挑战3（本轮只出当前难度档）",
        "基础：识记/识别/单步套用，条件直白",
        "进阶：变形、整理条件，最多融合 2 个知识点",
        "挑战：多知识点耦合、干扰条件、多步推理；严禁一步套公式或机械默写",
    ]
    if points:
        rules.append(
            "本章必须覆盖的知识点（题干或考查点中应能对应到，勿整批只用其中一个）："
            + "；".join(points)
        )
    return rules


def _classic_templates_block(
    chapter_title: str,
    key_points: Optional[List[str]],
    *,
    item_type: str,
    difficulty: int,
) -> str:
    """给模型提供「经典题库」样例骨架，降低空原创导致的配额失败。"""
    blob = f"{chapter_title or ''} {' '.join(str(p) for p in (key_points or [])[:8])}"
    label = DIFFICULTY_LABELS_ZH.get(difficulty, str(difficulty))
    type_label = ITEM_TYPE_LABELS_ZH.get(item_type, item_type)
    lines: List[str] = [
        "## 经典题型参考（优先套用，请更换数字/条件；勿原样照搬教材例题）",
        f"本轮：{type_label} · {label}",
    ]

    if any(k in blob for k in ("小数乘法", "小数乘整数", "小数乘小数", "小数乘")):
        lines.extend(
            [
                "- 直接计算：计算 0.3×4；2.5×3；0.72×5（写出积）",
                "- 积的小数位数：0.6×0.4 的积有几位小数？1.25×0.4 呢？",
                "- 竖式：列竖式计算 1.25×0.4 / 0.35×1.2（简答可拍照）",
                "- 去末尾 0：2.5×0.4=______（得数小数末尾的 0 怎么处理）",
                "- 概念辨析：积一定比因数大吗？举例说明",
                "- 近似：把 2.46×3.8 的积保留一位小数",
                "- 逆向：已知一个因数是 0.5，积是 1.2，另一个因数是多少？",
                "- 应用（整章最多 1 道）：文具/路程/布料单价×数量，禁止反复买苹果",
            ]
        )
    elif any(k in blob for k in ("小数除法", "小数除")):
        lines.extend(
            [
                "- 直接除法：计算 3.6÷3；0.48÷0.6；7.2÷0.8",
                "- 商的小数位 / 移动小数点：除数是小数时先怎么办？",
                "- 竖式：列竖式计算 4.2÷0.6",
                "- 近似商：把商保留两位小数",
                "- 实际问题：总价÷单价求数量（整章少出）",
            ]
        )
    elif any(k in blob for k in ("面积", "三角形", "梯形", "平行四边形", "多边形", "组合图形")):
        lines.extend(
            [
                "- 直接套公式：已知底高求平行四边形/三角形/梯形面积",
                "- 公式变形：已知面积与底求高",
                "- 等底等高：三角形面积与平行四边形面积关系",
                "- 组合图形：分割相加或添补相减（挑战档优先）",
            ]
        )
    elif any(k in blob for k in ("可能性", "一定", "不可能")):
        lines.extend(
            [
                "- 判断事件：一定 / 可能 / 不可能",
                "- 比较可能性大小",
                "- 简单统计与预测（摸球、转盘类经典设问）",
            ]
        )
    else:
        lines.extend(
            [
                "- 概念判断 / 选择正确结论",
                "- 直接套用定义或公式的计算填空",
                "- 条件稍作变形的进阶计算",
                "- 多步或含干扰信息的综合题（挑战）",
            ]
        )

    lines.append("请从以上骨架中选不同考法完成本轮题量；优先保证可判分，不要编空洞故事凑数。")
    return "\n".join(lines)


def _subject_exercise_rules(chapter_title: str, key_points: Optional[List[str]] = None) -> List[str]:
    """按章节追加命题硬约束；专题规则是增强，不是每章必写题库。"""
    blob = f"{chapter_title or ''} {' '.join(str(p) for p in (key_points or [])[:8])}"
    rules: List[str] = [
        "严禁题干出现：下列说法最准确、学习重点、只需记住名称、可独立跳过、关键定义或公式（空写）",
        "严禁把教材目录、页码串、价格表原文整段塞进 hints",
        "hints 最多一句短提示，例如「先按整数乘再点小数点」",
        "difficulty 必须反映题目真实难度：同题型内 基础题明显更简单，挑战题明显更难，禁止六题难度雷同只改数字皮毛",
        *_gold_content_rules(key_points),
    ]
    if any(k in blob for k in ("小数乘法", "小数乘整数", "小数乘小数", "小数乘")):
        rules.extend(
            [
                "本章主题：小数乘法。优先经典考法：直接计算、竖式、积的小数位数、去末尾0、近似、逆向求因数",
                "少写生活故事；购物应用题整章最多 1 道，且不要用苹果",
                "难度阶梯（必须遵守）：",
                "  difficulty=1 基础：小数×整数或简单积，如 0.3×4、0.25×3",
                "  difficulty=2 进阶：小数×小数、积的小数位数、去末尾0，如 0.6×0.4、1.25×0.4",
                "  difficulty=3 挑战：补0、近似数、逆向求因数、多步（仍优先标准设问）",
                "好例子：计算 0.72×5；0.6×0.4 的积有几位小数；列竖式计算 1.25×0.4",
                "坏例子：学习方法选择题；反复「每千克苹果…买几千克」；【进阶补N】空壳",
            ]
        )
    elif any(k in blob for k in ("小数除法", "小数除")):
        rules.extend(
            [
                "本章主题：小数除法。出具体除法算式、商的小数位数、余数处理或实际问题",
                "难度阶梯：1=整数除小数/简单除；2=小数除小数、商的小数位；3=近似商、余数、多步应用",
            ]
        )
    elif any(k in blob for k in ("乘法", "除法", "竖式", "运算律")):
        rules.extend(
            [
                "以具体计算与竖式/运算律应用为主，题干含明确数字",
                "难度阶梯：1=直接套公式一步算；2=两步或需变形；3=综合应用/易错陷阱",
            ]
        )
    elif any(k in blob for k in ("面积", "三角形", "梯形", "平行四边形", "多边形", "组合图形")):
        rules.extend(
            [
                "本章主题：多边形面积（含组合图形）。必须给出具体数据，禁止空壳题",
                "覆盖面要全：平行四边形、三角形、梯形、组合图形（分割法/添补法）都要出现",
                "含金量：同批题目禁止「只改数字、解题思路完全一样」；每种解题套路全章最多 1～2 题",
                "坏例子：连续多题都是「梯形已知上底下底高求面积」或「已知面积求高」仅改数字",
                "难度阶梯（必须遵守）：",
                "  difficulty=1 基础：单一图形直接套公式（三角形或平行四边形即可）",
                "  difficulty=2 进阶：梯形计算、公式变形求底/高、等底等高关系",
                "  difficulty=3 挑战：必须含组合图形（分割相加或添补相减）或多步实际问题，不能再出单梯形套公式",
                "组合图形好例子：长方形挖去一个三角形；梯形旁拼一个长方形；先分割再求总面积",
            ]
        )
    else:
        rules.extend(
            [
                "难度阶梯：1=直接辨识或一步套用；2=多步推理/变式；3=综合、逆向或带干扰条件",
            ]
        )
    return rules


def _difficulty_ladder_rules() -> List[str]:
    """通用：标签必须对应真实认知负荷。"""
    return [
        "difficulty=1（基础）：一步完成，数字小、条件少，多数学生能直接算对",
        "difficulty=2（进阶）：需要两步或理解法则变式（如小数位数、去0），比基础明显更难",
        "difficulty=3（挑战）：补0/近似/逆向/多条件应用，或常见易错陷阱，比进阶再难一档",
        "禁止：把几乎同样难度的题分别标成 1/2/3；禁止挑战题比基础题还简单",
        "输出时先写完 2 道真正简单的，再写 2 道中等的，最后写 2 道真正难的",
    ]


def _estimate_stem_hardness(stem: str, *, chapter_title: str = "") -> float:
    """启发式估计题干真实难度，用于重标 difficulty，保证基础→进阶→挑战递增。"""
    text = re.sub(r"\s+", "", stem or "")
    if not text:
        return 0.0
    score = 0.0
    decimals = re.findall(r"\d+\.\d+", text)
    ints = re.findall(r"(?<!\d\.)\d+(?!\.\d)", text)
    score += len(decimals) * 1.6
    score += min(len(ints), 4) * 0.25
    # 小数位数越多越难
    for d in decimals:
        places = len(d.split(".", 1)[1])
        score += max(0, places - 1) * 0.7
    # 运算个数
    ops = len(re.findall(r"[×÷+\-*/]|乘|除以|除", text))
    score += max(0, ops - 1) * 1.2
    hard_markers = (
        "保留",
        "四舍五入",
        "大约",
        "近似",
        "补0",
        "补零",
        "原来",
        "这个数",
        "求这个",
        "至少",
        "最多",
        "为什么",
        "说明",
        "比较",
        "综合",
        "应用题",
        "组合图形",
        "组合",
        "分割",
        "添补",
        "拼成",
        "挖去",
        "阴影",
    )
    score += sum(2.4 for k in hard_markers if k in text)
    mid_markers = (
        "小数位数",
        "末尾",
        "去0",
        "去掉",
        "竖式",
        "列式",
        "千克",
        "元",
        "一共",
        "求高",
        "求底",
        "上底",
        "下底",
        "等底等高",
    )
    score += sum(0.9 for k in mid_markers if k in text)
    # 纯小数×整数且无难词 → 偏基础
    if len(decimals) <= 1 and ops <= 1 and not any(k in text for k in hard_markers):
        score *= 0.55
    if len(decimals) >= 2 and not any(k in text for k in hard_markers):
        score += 1.2
    # 两位以上小数相乘、无情境 → 进阶档，但低于补0/近似/逆向
    if len(decimals) >= 2 and any(len(d.split(".", 1)[1]) >= 2 for d in decimals):
        if not any(k in text for k in hard_markers):
            score += 0.8
    # 组合图形显著抬高难度
    if any(k in text for k in ("组合", "分割", "添补", "挖去", "拼成", "阴影")):
        score += 4.0
    # —— 面积章绝对档位 ——
    if any(k in text for k in ("面积", "梯形", "三角", "平行四边", "长方形", "正方形")):
        shape_hits = sum(
            1 for k in ("三角", "梯形", "平行四边", "长方形", "正方形") if k in text
        )
        is_composite = shape_hits >= 2 or any(
            k in text
            for k in (
                "组合",
                "分割",
                "添补",
                "挖去",
                "拼成",
                "阴影",
                "锯下",
                "剪下",
                "剪去",
                "剩下",
                "剩余",
                "最大的三角",
                "沿对角",
            )
        )
        is_inverse = (
            any(k in text for k in ("求高", "高是多少", "高______", "求底", "底是______", "底是多少"))
            or (
                ("面积" in text)
                and ("底是" in text or "高是" in text or "底______" in text or "高______" in text)
                and not any(k in text for k in ("面积是多少", "面积是______", "求面积"))
                and shape_hits <= 1
                and not is_composite
            )
        )
        is_relation = "等底等高" in text
        is_two_step = any(k in text for k in ("每平方米", "千克", "元", "一共", "产菜", "收割"))
        # 单一图形正向求面积：基础（禁止把「剪剩/组合」误判进来）
        if (
            not is_composite
            and not is_inverse
            and not is_relation
            and not is_two_step
            and shape_hits == 1
            and any(k in text for k in ("求面积", "面积是多少", "面积是______", "面积是"))
        ):
            return 1.2
        if not is_composite and (is_inverse or is_relation or is_two_step):
            return 4.5 if is_two_step else 4.2
        if is_composite:
            return 7.8
    if "梯形" in text and "面积" in text and not any(
        k in text
        for k in ("组合", "分割", "挖去", "拼", "求高", "高是多少", "高______", "剪", "剩", "千克", "元")
    ):
        return 1.5
    score += min(len(text), 120) / 80.0
    if any(k in (chapter_title or "") for k in ("小数乘", "小数除", "乘法", "除法", "面积")):
        score += 0.2
    return score


def _assign_difficulty_by_absolute_hardness(hardness: float) -> int:
    """按绝对难度分档，避免整批偏易时相对排序抬档。"""
    if hardness < 3.0:
        return DIFFICULTY_BASIC
    if hardness < 6.0:
        return DIFFICULTY_INTERMEDIATE
    return DIFFICULTY_CHALLENGE


def _solution_pattern_key(stem: str) -> str:
    """粗粒度解题套路指纹，用于抑制「只换数字」的重复题。"""
    text = re.sub(r"\s+", "", stem or "")
    text_num = re.sub(r"\d+(?:\.\d+)?", "N", text)
    if any(k in text for k in ("组合", "分割", "添补", "挖去", "拼成", "阴影", "剪下", "剪去", "锯下", "剩下")):
        if "挖去" in text or "添补" in text or "减去" in text or "剩下" in text or "剪" in text:
            return "area_composite_subtract"
        return "area_composite_add"
    if "梯形" in text:
        if any(k in text for k in ("求高", "高是多少", "高是______", "高______", "高多少")):
            return "trap_find_height"
        if any(k in text for k in ("产", "元", "千克", "铺")):
            return "trap_area_money"
        return "trap_area_direct"
    if "三角" in text:
        if any(k in text for k in ("求高", "高是多少", "高______", "求底", "底是______")):
            return "tri_inverse"
        if "等底等高" in text:
            return "tri_vs_parallelogram"
        return "tri_area_direct"
    if "平行四边" in text:
        if any(k in text for k in ("求高", "求底", "等底等高")):
            return "para_inverse_or_relation"
        return "para_area_direct"
    if "长方形" in text or "正方形" in text:
        return "rect_related"
    # 回退：去数字后的题干前缀
    return "generic:" + text_num[:36]


_SCENARIO_STOPWORDS = frozenset(
    {
        "多少",
        "下列",
        "正确",
        "结果",
        "计算",
        "约有",
        "亿个",
        "保留",
        "一位",
        "小数",
        "得数",
        "写出",
        "过程",
        "请写",
        "列式",
        "竖式",
        "完成",
        "下列",
        "哪个",
        "什么",
        "可以",
        "根据",
        "已知",
        "求出",
        "求积",
        "答案",
        "提示",
        "题目",
        "问题",
        "应用",
        "实际",
        "生活",
        "小学",
        "数学",
    }
)


def _scenario_fingerprint(stem: str) -> str:
    """
    跨题型情境指纹：同一应用题故事（只是填空/简答换皮）应撞车。
    例：嗅觉细胞 0.049×45 的填空与「写出过程」简答应同一指纹。
    """
    text = re.sub(r"\s+", "", stem or "")
    text = re.sub(r"_+", "", text)
    text = re.sub(
        r"(请写出计算过程|写出计算过程|得数保留[^。；;]*小数|列式计算|用竖式计算|竖式计算|"
        r"下列说法|正确的是|多少)",
        "",
        text,
    )
    nums = re.findall(r"\d+(?:\.\d+)?", text)
    # 只保留汉字序列，去掉题型套话后再截断——填空挖空与简答「多少」应对齐
    chars_only = "".join(re.findall(r"[\u4e00-\u9fff]", text))
    for noise in _SCENARIO_STOPWORDS:
        chars_only = chars_only.replace(noise, "")
    num_key = ",".join(nums[:4])
    if len(chars_only) < 4 and not num_key:
        return _solution_pattern_key(stem)
    return f"scene:{chars_only[:28]}#n:{num_key}"


def _stem_overlaps_textbook_example(stem: str, snippets: Sequence[str], *, min_ratio: float = 0.72) -> bool:
    """题干是否几乎照搬教材例题：汉字骨架高度重合且关键数字一致。"""
    stem_fp = _scenario_fingerprint(stem)
    if not stem_fp.startswith("scene:"):
        return False
    stem_body = stem_fp.split("#", 1)[0].removeprefix("scene:")
    stem_nums = set()
    if "#n:" in stem_fp:
        stem_nums = {n for n in stem_fp.split("#n:", 1)[1].split(",") if n}
    if len(stem_body) < 8:
        return False

    def _ratio(a: str, b: str) -> float:
        if not a or not b:
            return 0.0
        # 较短串在较长串中的覆盖率
        short, long = (a, b) if len(a) <= len(b) else (b, a)
        hits = sum(1 for i in range(0, len(short) - 1, 2) if short[i : i + 2] in long)
        total = max(1, (len(short) - 1) // 2)
        return hits / total

    for snip in snippets:
        snip_text = str(snip or "")
        snip_fp = _scenario_fingerprint(snip_text)
        snip_body = snip_fp.split("#", 1)[0].removeprefix("scene:")
        snip_nums = set()
        if "#n:" in snip_fp:
            snip_nums = {n for n in snip_fp.split("#n:", 1)[1].split(",") if n}
        num_hits = len(stem_nums & snip_nums)
        need_nums = 1 if ("例" in snip_text or "做一做" in snip_text or "试一试" in snip_text) else 2
        if num_hits < need_nums and not (len(stem_nums) >= 2 and num_hits >= 2):
            continue
        if _ratio(stem_body, snip_body) >= min_ratio:
            return True
    return False


def _dedupe_by_solution_pattern(
    exercises: Sequence[Dict[str, Any]],
    *,
    max_per_pattern: int = 2,
) -> List[Dict[str, Any]]:
    """同一解题套路最多保留 max_per_pattern 道，优先保留题干更长/信息更丰富的。"""
    buckets: Dict[str, List[Dict[str, Any]]] = {}
    order: List[str] = []
    for raw in exercises:
        if not isinstance(raw, dict):
            continue
        item = dict(raw)
        key = _solution_pattern_key(str(item.get("stem") or ""))
        if key not in buckets:
            buckets[key] = []
            order.append(key)
        buckets[key].append(item)
    out: List[Dict[str, Any]] = []
    for key in order:
        group = buckets[key]
        group.sort(key=lambda x: len(str(x.get("stem") or "")), reverse=True)
        out.extend(group[:max_per_pattern])
    return out


def _dedupe_by_scenario(
    exercises: Sequence[Dict[str, Any]],
    *,
    max_per_scenario: int = 1,
) -> List[Dict[str, Any]]:
    """同一应用情境跨题型只留一题（优先保留更高难度 / 更长题干）。"""
    buckets: Dict[str, List[Dict[str, Any]]] = {}
    order: List[str] = []
    for raw in exercises:
        if not isinstance(raw, dict):
            continue
        item = dict(raw)
        key = _scenario_fingerprint(str(item.get("stem") or ""))
        if key not in buckets:
            buckets[key] = []
            order.append(key)
        buckets[key].append(item)
    out: List[Dict[str, Any]] = []
    for key in order:
        group = buckets[key]
        group.sort(
            key=lambda x: (
                _clamp_exercise_difficulty(x.get("difficulty"), DIFFICULTY_BASIC),
                len(str(x.get("stem") or "")),
            ),
            reverse=True,
        )
        out.extend(group[:max_per_scenario])
    return out


def _is_shallow_single_multiply_story(stem: str) -> bool:
    """一步小数乘法应用题：可作基础，不可冒充进阶/挑战。"""
    text = stem or ""
    if not any(k in text for k in ("倍", "每", "一共", "约有", "买", "用了")):
        return False
    if any(
        k in text
        for k in ("先", "再", "然后", "还剩", "剩下", "一共要", "平均", "比较", "哪个", "多多少", "少多少")
    ):
        return False
    nums = re.findall(r"\d+(?:\.\d+)?", text)
    return len(nums) <= 3 and ("×" in text or "倍" in text or "乘" in text)


def _story_trope_key(stem: str) -> Optional[str]:
    """粗粒度「故事模板」：不同数字的买苹果题应归为同一 trope。"""
    text = stem or ""
    if "苹果" in text and any(k in text for k in ("元", "千克", "买", "售价", "超市", "每千克", "每斤")):
        return "trope:apple_shopping"
    if any(k in text for k in ("嗅觉",)) or ("细胞" in text and "倍" in text):
        return "trope:biology_cells_times"
    if any(k in text for k in ("元", "售价", "价钱")) and any(
        k in text for k in ("千克", "公斤", "斤", "买", "每千克", "每斤")
    ):
        return "trope:unit_price_shopping"
    if "妈妈" in text and "超市" in text:
        return "trope:mom_supermarket"
    return None


_TROPE_MAX = {
    "trope:apple_shopping": 1,
    "trope:mom_supermarket": 1,
    "trope:biology_cells_times": 1,
    "trope:unit_price_shopping": 2,
}


def _dedupe_by_story_trope(
    exercises: Sequence[Dict[str, Any]],
    *,
    limits: Optional[Dict[str, int]] = None,
) -> List[Dict[str, Any]]:
    """限制同一故事模板出现次数（如买苹果整章最多 1 道）。"""
    caps = limits or _TROPE_MAX
    counts: Dict[str, int] = {}
    out: List[Dict[str, Any]] = []
    # 先按难度降序，优先保留更难/更长的变体
    ranked = sorted(
        [dict(ex) for ex in exercises if isinstance(ex, dict)],
        key=lambda x: (
            _clamp_exercise_difficulty(x.get("difficulty"), DIFFICULTY_BASIC),
            len(str(x.get("stem") or "")),
        ),
        reverse=True,
    )
    deferred_no_trope: List[Dict[str, Any]] = []
    kept_with_order: List[Tuple[int, Dict[str, Any]]] = []
    for idx, item in enumerate(ranked):
        trope = _story_trope_key(str(item.get("stem") or ""))
        if not trope:
            deferred_no_trope.append(item)
            continue
        used = counts.get(trope, 0)
        if used >= caps.get(trope, 1):
            continue
        counts[trope] = used + 1
        kept_with_order.append((idx, item))
    # 无 trope 的题全部保留；有 trope 的按原相对顺序混回会打乱，这里按筛选后顺序输出再追加无 trope
    out.extend(item for _, item in sorted(kept_with_order, key=lambda row: row[0]))
    out.extend(deferred_no_trope)
    return out


def _batch_lacks_gold_content(
    exercises: Sequence[Dict[str, Any]],
    *,
    key_points: Optional[List[str]] = None,
) -> bool:
    """粗判一批题是否缺含金量：套路撞车过多，或挑战题过浅。"""
    items = [ex for ex in exercises if isinstance(ex, dict) and str(ex.get("stem") or "").strip()]
    if len(items) < 3:
        return True
    patterns = [_solution_pattern_key(str(ex.get("stem") or "")) for ex in items]
    if patterns:
        from collections import Counter

        top = Counter(patterns).most_common(1)[0][1]
        if top >= max(3, (len(items) + 1) // 2):
            return True
    challenge = [
        ex
        for ex in items
        if _clamp_exercise_difficulty(ex.get("difficulty"), DIFFICULTY_BASIC) >= DIFFICULTY_CHALLENGE
    ]
    shallow_challenge = 0
    for ex in challenge:
        stem = str(ex.get("stem") or "")
        hard = _estimate_stem_hardness(stem)
        if hard < 4.5 and not any(
            k in stem for k in ("组合", "为什么", "求", "若", "先", "再", "一共", "挖去", "分割")
        ):
            shallow_challenge += 1
    if challenge and shallow_challenge >= max(1, len(challenge) // 2 + 1):
        return True
    points = [str(p).strip() for p in (key_points or []) if str(p).strip()][:6]
    if len(points) >= 3:
        blob = " ".join(str(ex.get("stem") or "") for ex in items)
        hit = sum(1 for p in points if any(tok in blob for tok in re.findall(r"[\u4e00-\u9fff]{2,}", p)[:3]))
        if hit <= 1:
            return True
    return False


def _reassign_difficulties_by_hardness(
    exercises: Sequence[Dict[str, Any]],
    *,
    allowed_types: Sequence[str],
    chapter_title: str = "",
) -> List[Dict[str, Any]]:
    """按题干真实难度重标：每种题型内最易→中→难 对应 基础2 + 进阶2 + 挑战2。"""
    by_type: Dict[str, List[Dict[str, Any]]] = {t: [] for t in allowed_types}
    leftovers: List[Dict[str, Any]] = []
    for raw in exercises:
        if not isinstance(raw, dict):
            continue
        item = dict(raw)
        item_type = str(item.get("item_type") or "").strip().lower()
        if item_type in by_type:
            by_type[item_type].append(item)
        else:
            leftovers.append(item)

    out: List[Dict[str, Any]] = []
    for item_type in allowed_types:
        group = by_type.get(item_type) or []
        scored = [
            (
                _estimate_stem_hardness(str(ex.get("stem") or ""), chapter_title=chapter_title),
                idx,
                ex,
            )
            for idx, ex in enumerate(group)
        ]
        # 只用绝对难度分档，避免「全是套公式时相对排序把基础抬成进阶」
        scored.sort(key=lambda row: (row[0], row[1]))
        for hard, _i, ex in scored:
            ex["difficulty"] = _assign_difficulty_by_absolute_hardness(hard)
            out.append(ex)
    out.extend(leftovers)
    return out


def _stem_dedupe_key(stem: str) -> str:
    text = re.sub(r"\s+", "", (stem or "").strip().lower())
    text = re.sub(r"[，。！？、；：:.,!?;\"'“”‘’（）()【】\[\]—\-_/\\]", "", text)
    return text[:80]


def _mcq_correct_option_too_long(options: List[Dict[str, Any]]) -> bool:
    """正确项明显长于干扰项时视为低质量（DeepTutor 选项等长思路）。"""
    correct_lens: List[int] = []
    wrong_lens: List[int] = []
    for opt in options:
        if not isinstance(opt, dict):
            continue
        text = str(opt.get("text") or "").strip()
        if not text:
            continue
        if opt.get("is_correct"):
            correct_lens.append(len(text))
        else:
            wrong_lens.append(len(text))
    if not correct_lens or not wrong_lens:
        return False
    correct_len = correct_lens[0]
    avg_others = sum(wrong_lens) / len(wrong_lens)
    return correct_len > max(24, avg_others * 1.6)


def _tokenize_for_grounding(text: str) -> set[str]:
    tokens = set(re.findall(r"[\u4e00-\u9fff]{2,}|[A-Za-z][A-Za-z0-9_]{1,}|\d+(?:\.\d+)?", text or ""))
    return {t.lower() for t in tokens if t}


def pick_grounding_snippets(
    source_text: str,
    *,
    chapter_title: str = "",
    key_points: Optional[List[str]] = None,
    top_k: int = _GROUNDING_TOP_K,
) -> List[str]:
    """从全书原文按关键词挑出最贴本章的片段（建课 enrich 时无 DB 也能用）。"""
    cleaned = (source_text or "").replace("\r\n", "\n").strip()
    if not cleaned:
        return []

    query_parts = [chapter_title or ""] + [str(p) for p in (key_points or [])[:6]]
    query_tokens = _tokenize_for_grounding(" ".join(query_parts))
    if not query_tokens:
        return [cleaned[:900]] if cleaned else []

    # 粗切块后打分
    rough = re.split(r"\n{2,}", cleaned)
    chunks: List[str] = []
    for block in rough:
        block = block.strip()
        if not block:
            continue
        if len(block) <= _GROUNDING_SNIPPET_SIZE:
            chunks.append(block)
            continue
        start = 0
        while start < len(block):
            chunks.append(block[start : start + _GROUNDING_SNIPPET_SIZE])
            start += _GROUNDING_SNIPPET_SIZE - 80

    scored: List[tuple[float, int, str]] = []
    title_l = (chapter_title or "").lower()
    for index, chunk in enumerate(chunks):
        chunk_l = chunk.lower()
        chunk_tokens = _tokenize_for_grounding(chunk)
        overlap = len(query_tokens & chunk_tokens)
        if overlap <= 0:
            continue
        score = float(overlap)
        if title_l and title_l[:8] in chunk_l:
            score += 3.0
        scored.append((score, index, chunk[:900]))

    scored.sort(key=lambda item: item[0], reverse=True)
    picked = scored[: max(1, min(top_k, 6))]
    if not picked:
        excerpt = excerpt_for_chapter(cleaned, chapter_title) if chapter_title else cleaned[:900]
        return [excerpt[:900]] if excerpt else []

    # 过短片段：用相邻切块向上/下扩展
    expanded: List[str] = []
    for _score, index, text in picked:
        base = (text or "").strip()
        if len(base) >= _MIN_GROUNDING_SNIPPET_CHARS:
            expanded.append(base[:_EXPAND_GROUNDING_TARGET_CHARS])
            continue
        before: List[str] = []
        after: List[str] = []
        total = len(base)
        for radius in range(1, 4):
            if total >= _EXPAND_GROUNDING_TARGET_CHARS:
                break
            for neighbor_idx, bucket in ((index - radius, before), (index + radius, after)):
                if neighbor_idx < 0 or neighbor_idx >= len(chunks):
                    continue
                piece = (chunks[neighbor_idx] or "").strip()[:700]
                if not piece:
                    continue
                hay = "\n".join([*before, base, *after])
                if piece in hay:
                    continue
                if neighbor_idx < index:
                    bucket.insert(0, piece)
                else:
                    bucket.append(piece)
                total += len(piece)
                if total >= _EXPAND_GROUNDING_TARGET_CHARS:
                    break
        merged = "\n\n".join([*before, base, *after]).strip()
        expanded.append(merged[: _EXPAND_GROUNDING_TARGET_CHARS + 200])
    return expanded


def _exercise_passes_quality(item: Dict[str, Any]) -> bool:
    """轻量 checklist（借鉴 DeepTutor repair，本地规则、不再打一轮 LLM）。"""
    item_type = str(item.get("item_type") or "").strip().lower()
    stem = str(item.get("stem") or "").strip()
    if len(stem) < 8:
        return False

    explanation = str(item.get("explanation") or "").strip()
    if len(explanation) < _MIN_EXPLANATION_CHARS:
        return False

    if item_type == "mcq":
        options = item.get("options") if isinstance(item.get("options"), list) else []
        if len(options) < 4:
            return False
        correct = sum(1 for opt in options if isinstance(opt, dict) and opt.get("is_correct"))
        if correct != 1:
            return False
        if _mcq_correct_option_too_long(options):
            return False
        return True

    if item_type == "mcq_multi":
        options = item.get("options") if isinstance(item.get("options"), list) else []
        if len(options) < 3:
            return False
        correct = sum(1 for opt in options if isinstance(opt, dict) and opt.get("is_correct"))
        return correct >= 2

    if item_type == "true_false":
        options = item.get("options") if isinstance(item.get("options"), list) else []
        if len(options) < 2:
            return False
        correct = sum(1 for opt in options if isinstance(opt, dict) and opt.get("is_correct"))
        return correct == 1

    if item_type == "fill_blank":
        if not _BLANK_TOKEN_RE.search(stem):
            return False
        answer = item.get("answer_key")
        if answer is None:
            return False
        if isinstance(answer, list):
            return any(str(x).strip() for x in answer)
        return bool(str(answer).strip())

    if item_type in {"short_answer", "essay", "drawing", "coding"}:
        answer = item.get("answer_key")
        if answer is None:
            return False
        if isinstance(answer, list):
            has_answer = any(str(x).strip() for x in answer)
        else:
            has_answer = bool(str(answer).strip())
        if not has_answer:
            return False
        rubric = str(item.get("rubric") or "").strip()
        if len(rubric) < 4 and item_type != "coding":
            return False
        return True

    return True



def decode_course_bytes(data: bytes) -> str:
    """Decode uploaded text-like course material without exposing the source file."""
    for encoding in ("utf-8-sig", "utf-8", "gb18030", "gbk"):
        try:
            return data.decode(encoding)
        except UnicodeDecodeError:
            continue
    return data.decode("latin-1", errors="ignore")


def build_source_outline(text: str) -> Dict[str, Any]:
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    headings: List[str] = []
    heading_pattern = re.compile(
        r"^(#{1,6}\s+|\d+[\.\、]\s*|第[一二三四五六七八九十百0-9]+[章节讲]\s*|chapter\s+\d+)",
        re.IGNORECASE,
    )

    for line in lines:
        clean = re.sub(r"^#{1,6}\s*", "", line).strip()
        if len(clean) <= 80 and heading_pattern.search(line):
            headings.append(clean)

    if len(headings) < 2:
        headings = [line for line in lines if len(line) <= 48][:8]

    if not headings:
        headings = ["课程导论", "核心概念", "应用练习"]

    chapters = []
    for index, title in enumerate(headings[:10], start=1):
        chapters.append({"code": f"ch{index}", "title": title, "order_index": index})

    return {
        "headings": headings[:20],
        "chapters": chapters,
        "source_characters": len(text),
    }


def _split_source_snippets(text: str, count: int) -> List[str]:
    paragraphs = [p.strip() for p in re.split(r"\n\s*\n", text) if p.strip()]
    if not paragraphs:
        paragraphs = [text.strip()] if text.strip() else []
    snippets: List[str] = []
    for paragraph in paragraphs:
        compact = re.sub(r"\s+", " ", paragraph).strip()
        if compact:
            snippets.append(compact[:520])
        if len(snippets) >= count:
            break
    while len(snippets) < count:
        snippets.append("")
    return snippets


def excerpt_for_chapter(text: str, chapter_title: str, max_chars: int = MAX_CHAPTER_SOURCE_CHARS) -> str:
    """Pull the source segment most relevant to a chapter title.

    找不到可靠锚点时返回空串，避免把全书开头（常为另一章）误当成本章摘录。
    """
    if not text.strip():
        return ""

    clean_title = re.sub(r"^#{1,6}\s*", "", (chapter_title or "").strip())
    if not clean_title:
        return ""

    # Prefer exact/near title match, then take until the next similar heading.
    pattern = re.compile(re.escape(clean_title[:24]), re.IGNORECASE)
    match = pattern.search(text)
    if match:
        start = match.start()
    else:
        # Fallback: keyword overlap search（要求足够长的 token，且命中位置可信）
        tokens = [tok for tok in re.split(r"[\s，,、:：\-—]+", clean_title) if len(tok) >= 2]
        best_pos = -1
        best_score = 0
        for token in tokens[:4]:
            pos = text.find(token)
            if pos >= 0:
                score = len(token)
                if score > best_score:
                    best_score = score
                    best_pos = pos
        # 短词/弱匹配不可靠：宁可没有摘录，也不要错章内容
        if best_pos < 0 or best_score < 2:
            return ""
        start = best_pos

    tail = text[start:]
    heading_pattern = re.compile(
        r"\n(?=#{1,6}\s+|第[一二三四五六七八九十百0-9]+[章节讲]|chapter\s+\d+)",
        re.IGNORECASE,
    )
    next_heading = heading_pattern.search(tail, 1)
    segment = tail[: next_heading.start()] if next_heading else tail
    segment = segment.strip()
    if len(segment) < 200:
        # Too short — widen window around start
        segment = text[start : start + max_chars]
    return segment[:max_chars]


def _looks_like_toc_dump(text: str) -> bool:
    """目录页/乱码摘录检测（空串不算）。"""
    value = re.sub(r"\s+", " ", (text or "").strip())
    if len(value) < 24:
        return False
    toc_hits = sum(
        1
        for k in (
            "总复习",
            "数学广角",
            "可能性",
            "简易方程",
            "多边形的面积",
            "小数除法",
            "位置",
            "植树问题",
        )
        if k in value
    )
    if toc_hits >= 3:
        return True
    digits = sum(ch.isdigit() for ch in value)
    if digits / max(len(value), 1) > 0.28 and (
        "元" in value or re.search(r"\d\s+\d\s+\d", value)
    ):
        return True
    return False


def _is_meta_exercise(exercise: Dict[str, Any]) -> bool:
    stem = str(exercise.get("stem") or "")
    if _is_placeholder_filler_stem(stem):
        return True
    if any(marker in stem for marker in _META_STEM_MARKERS):
        return True
    options = exercise.get("options") if isinstance(exercise.get("options"), list) else []
    option_text = " ".join(
        str(opt.get("text") or "") for opt in options if isinstance(opt, dict)
    )
    if any(
        marker in option_text
        for marker in ("只需记住名称", "可独立跳过", "与本章其他知识点无关")
    ):
        return True
    hints = exercise.get("hints") if isinstance(exercise.get("hints"), list) else []
    hint_blob = " ".join(str(h) for h in hints).strip()
    explanation = str(exercise.get("explanation") or "")
    # 空提示不视为 meta；仅拦截目录乱码 / 错误材料片段
    if hint_blob and (
        "可参考材料片段" in hint_blob
        or "材料提示" in hint_blob
        or _looks_like_toc_dump(hint_blob)
    ):
        return True
    if ("材料提示：" in explanation or "材料：" in explanation) and _looks_like_toc_dump(
        explanation
    ):
        return True
    return False


def _clamp_exercise_difficulty(value: Any, default: int = DIFFICULTY_BASIC) -> int:
    """Map any difficulty to 1/2/3 = 基础/进阶/挑战."""
    try:
        level = int(value)
    except (TypeError, ValueError):
        level = int(default)
    if level <= 1:
        return DIFFICULTY_BASIC
    if level == 2:
        return DIFFICULTY_INTERMEDIATE
    return DIFFICULTY_CHALLENGE


def _normalize_exercise(exercise: Dict[str, Any], default_difficulty: int = DIFFICULTY_BASIC) -> Optional[Dict[str, Any]]:
    if not isinstance(exercise, dict):
        return None
    stem = str(exercise.get("stem") or "").strip()
    if not stem:
        return None
    item_type = str(exercise.get("item_type") or "mcq").strip().lower()
    if item_type not in ALL_EXERCISE_ITEM_TYPES:
        item_type = "mcq"

    # 填空缺空白符时自动补全，避免仅因格式被整题丢弃
    if item_type == "fill_blank" and not _BLANK_TOKEN_RE.search(stem):
        stem = f"{stem.rstrip('。．.？?')}：______。"

    options = exercise.get("options") if isinstance(exercise.get("options"), list) else None
    if item_type in {"mcq", "mcq_multi", "true_false"} and options:
        normalized_options = []
        for index, option in enumerate(options[:6]):
            if not isinstance(option, dict):
                continue
            text = str(option.get("text") or "").strip()
            if not text:
                continue
            label = str(option.get("label") or option.get("key") or chr(65 + index))
            normalized_options.append(
                {
                    "label": label,
                    "text": text,
                    "is_correct": bool(option.get("is_correct")),
                }
            )
        options = normalized_options or None
        if not options:
            return None
    elif item_type == "true_false" and not options:
        options = [
            {"label": "A", "text": "正确", "is_correct": True},
            {"label": "B", "text": "错误", "is_correct": False},
        ]

    try:
        difficulty = int(exercise.get("difficulty") or default_difficulty)
    except (TypeError, ValueError):
        difficulty = default_difficulty
    difficulty = _clamp_exercise_difficulty(difficulty, default_difficulty)

    explanation = str(exercise.get("explanation") or "").strip() or None
    rubric = str(exercise.get("rubric") or "").strip() or None
    # 简答缺 rubric 时用 explanation 前缀兜底，仍不达标则质量检查会丢弃
    if item_type in {"short_answer", "essay"} and not rubric and explanation:
        rubric = explanation[:80]

    item = {
        "item_type": item_type,
        "stem": stem,
        "options": options,
        "answer_key": exercise.get("answer_key"),
        "rubric": rubric,
        "hints": exercise.get("hints") if isinstance(exercise.get("hints"), list) else [],
        "explanation": explanation,
        "difficulty": difficulty,
    }
    if not _exercise_passes_quality(item):
        return None
    return item


def _is_toc_or_messy_snippet(text: str) -> bool:
    """目录页/乱码摘录，不能塞进提示或题干。短/空串也视为不可用。"""
    value = re.sub(r"\s+", " ", (text or "").strip())
    if len(value) < 8:
        return True
    return _looks_like_toc_dump(value)


def _safe_study_hint(chapter_title: str, focus: str, snippet: str = "") -> str:
    if snippet and not _is_toc_or_messy_snippet(snippet):
        clip = re.sub(r"\s+", " ", snippet.strip())[:60]
        if len(clip) >= 12 and focus and focus in clip:
            return f"对照教材中「{focus}」相关例题理解。"
    if focus and focus != chapter_title:
        return f"先回忆「{focus}」的定义与计算步骤，再动笔。"
    return f"先回顾「{chapter_title}」例题步骤，再作答。"


def _primary_decimal_mul_fallback(allowed_types: Sequence[str]) -> List[Dict[str, Any]]:
    """小数乘法专用：真正的计算/法则题，按题型×难度 2+2+2。"""
    bank: Dict[str, List[Dict[str, Any]]] = {
        "mcq": [
            {
                "item_type": "mcq",
                "stem": "计算 0.3×4，正确结果是？",
                "options": [
                    {"label": "A", "text": "1.2", "is_correct": True},
                    {"label": "B", "text": "0.12", "is_correct": False},
                    {"label": "C", "text": "12", "is_correct": False},
                    {"label": "D", "text": "0.7", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "0.3×4 可看作 3×4=12，再点上 1 位小数，得 1.2。",
                "hints": ["因数一共有几位小数，积就有几位小数。"],
                "difficulty": 1,
            },
            {
                "item_type": "mcq",
                "stem": "计算 0.25×3，正确结果是？",
                "options": [
                    {"label": "A", "text": "0.75", "is_correct": True},
                    {"label": "B", "text": "7.5", "is_correct": False},
                    {"label": "C", "text": "0.075", "is_correct": False},
                    {"label": "D", "text": "75", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "25×3=75，因数有 2 位小数，积为 0.75。",
                "hints": ["先按整数相乘，再点小数点。"],
                "difficulty": 1,
            },
            {
                "item_type": "mcq",
                "stem": "0.6×0.4 的积有几位小数？",
                "options": [
                    {"label": "A", "text": "2 位", "is_correct": True},
                    {"label": "B", "text": "1 位", "is_correct": False},
                    {"label": "C", "text": "0 位", "is_correct": False},
                    {"label": "D", "text": "3 位", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "积的小数位数 = 两个因数小数位数之和 = 1+1=2。",
                "hints": ["看两个因数各有几位小数。"],
                "difficulty": 2,
            },
            {
                "item_type": "mcq",
                "stem": "计算 1.25×0.4，正确结果是？",
                "options": [
                    {"label": "A", "text": "0.5", "is_correct": True},
                    {"label": "B", "text": "5", "is_correct": False},
                    {"label": "C", "text": "0.05", "is_correct": False},
                    {"label": "D", "text": "0.500", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "125×4=500，小数位数共 3 位，得 0.500，末尾 0 去掉为 0.5。",
                "hints": ["点完小数点后记得去掉积末尾的 0。"],
                "difficulty": 2,
            },
            {
                "item_type": "mcq",
                "stem": "计算 0.15×0.2，正确结果是？",
                "options": [
                    {"label": "A", "text": "0.03", "is_correct": True},
                    {"label": "B", "text": "0.3", "is_correct": False},
                    {"label": "C", "text": "0.003", "is_correct": False},
                    {"label": "D", "text": "3", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "15×2=30，应有 3 位小数，位数不够在左边补 0，得 0.030，去末尾 0 为 0.03。",
                "hints": ["位数不够要在积的左边补 0。"],
                "difficulty": 3,
            },
            {
                "item_type": "mcq",
                "stem": "把 2.4×0.8 的积保留一位小数（四舍五入），结果是？",
                "options": [
                    {"label": "A", "text": "1.9", "is_correct": True},
                    {"label": "B", "text": "1.92", "is_correct": False},
                    {"label": "C", "text": "2.0", "is_correct": False},
                    {"label": "D", "text": "1.8", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "2.4×0.8=1.92，保留一位小数看第二位是 2，舍去得 1.9。",
                "hints": ["先算精确积，再按要求取近似数。"],
                "difficulty": 3,
            },
        ],
        "fill_blank": [
            {
                "item_type": "fill_blank",
                "stem": "0.7×5 = ______。",
                "answer_key": "3.5",
                "rubric": "结果正确即可。",
                "explanation": "7×5=35，点 1 位小数得 3.5。",
                "hints": ["先按整数乘，再点小数点。"],
                "difficulty": 1,
            },
            {
                "item_type": "fill_blank",
                "stem": "0.06×9 = ______。",
                "answer_key": "0.54",
                "rubric": "小数位数与结果正确。",
                "explanation": "6×9=54，因数有 2 位小数，积为 0.54。",
                "hints": ["积的小数位数与小数因数位数相同（小数乘整数）。"],
                "difficulty": 1,
            },
            {
                "item_type": "fill_blank",
                "stem": "0.45×0.6 = ______。",
                "answer_key": "0.27",
                "rubric": "结果正确；末尾 0 已去掉也可。",
                "explanation": "45×6=270，共 3 位小数得 0.270，去末尾 0 为 0.27。",
                "hints": ["积的小数位数 = 两因数小数位数之和。"],
                "difficulty": 2,
            },
            {
                "item_type": "fill_blank",
                "stem": "2.4×0.5 = ______。",
                "answer_key": "1.2",
                "rubric": "结果正确。",
                "explanation": "24×5=120，共 2 位小数得 1.20，去 0 为 1.2。",
                "hints": ["注意去掉积末尾的 0。"],
                "difficulty": 2,
            },
            {
                "item_type": "fill_blank",
                "stem": "0.12×0.05 = ______。",
                "answer_key": "0.006",
                "rubric": "补 0 与小数点位置正确。",
                "explanation": "12×5=60，共 4 位小数，左边补 0 得 0.0060，去末尾 0 为 0.006。",
                "hints": ["位数不够时在积左边补 0。"],
                "difficulty": 3,
            },
            {
                "item_type": "fill_blank",
                "stem": "把 3.76×2.4 的积保留整数，得 ______。",
                "answer_key": "9",
                "rubric": "先算积再四舍五入到整数。",
                "explanation": "3.76×2.4=9.024，保留整数看十分位 0，舍去得 9。",
                "hints": ["先算出积，再按「四舍五入」取近似数。"],
                "difficulty": 3,
            },
        ],
        "short_answer": [
            {
                "item_type": "short_answer",
                "stem": "列竖式计算：0.72×5。（可在纸上写竖式后拍照上传）",
                "answer_key": "3.6",
                "rubric": "竖式过程合理、积为 3.6；等价竖式写法可给分。",
                "explanation": "72×5=360，因数有 2 位小数，积为 3.60，去 0 得 3.6。",
                "hints": ["先当整数相乘，再从右边数出 2 位点小数点。"],
                "difficulty": 1,
            },
            {
                "item_type": "short_answer",
                "stem": "说明：小数乘整数时，积的小数位数怎样确定？",
                "answer_key": "积的小数位数与因数中小数的位数相同。",
                "rubric": "点明与小数因数位数一致即可。",
                "explanation": "小数乘整数：积的小数位数等于小数因数的小数位数。",
                "hints": ["想一想 0.3×4 为什么是 1.2 而不是 0.12。"],
                "difficulty": 1,
            },
            {
                "item_type": "short_answer",
                "stem": "列竖式计算：2.4×0.8，并写出积的小数位数是怎么确定的。（可拍照上传）",
                "answer_key": "1.92；积有 2 位小数，因为 1+1=2。",
                "rubric": "结果 1.92，并说明位数相加；步骤等价可给分。",
                "explanation": "24×8=192，两因数各 1 位小数，积 2 位小数为 1.92。",
                "hints": ["积的小数位数 = 两个因数小数位数之和。"],
                "difficulty": 2,
            },
            {
                "item_type": "short_answer",
                "stem": "计算 1.25×0.4 后，为什么可以把 0.500 写成 0.5？",
                "answer_key": "小数末尾的 0 去掉，小数大小不变。",
                "rubric": "说明末尾 0 可去掉且大小不变。",
                "explanation": "0.500 与 0.5 相等，书写时通常去掉末尾 0。",
                "hints": ["想想 2.50 元和 2.5 元是不是一样多。"],
                "difficulty": 2,
            },
            {
                "item_type": "short_answer",
                "stem": "列竖式计算：0.15×0.2，并说明为什么要在积的左边补 0。（可拍照上传）",
                "answer_key": "0.03；因为应有 3 位小数，60 只有 2 位，需补 0 成 0.030。",
                "rubric": "结果与补 0 理由正确；竖式等价可给分。",
                "explanation": "15×2=30，共 3 位小数 → 0.030 → 0.03。",
                "hints": ["先数出应有的小数位数，再看要不要补 0。"],
                "difficulty": 3,
            },
            {
                "item_type": "short_answer",
                "stem": "一瓶饮料 2.5 元，买 0.8 瓶（按重量计）应付多少元？列出算式并计算。",
                "answer_key": "2.5×0.8=2（元）",
                "rubric": "算式与结果正确；单位可写可不写。",
                "explanation": "2.5×0.8=2.00=2 元。",
                "hints": ["先列乘法算式，再按小数乘法计算。"],
                "difficulty": 3,
            },
        ],
    }

    out: List[Dict[str, Any]] = []
    for item_type in allowed_types:
        items = bank.get(item_type) or []
        if items:
            out.extend(items)
            continue
        # 未覆盖题型：生成少量非空泛题
        for difficulty in DIFFICULTY_LEVELS:
            for slot in range(exercises_for_difficulty(difficulty)):
                label = DIFFICULTY_LABELS_ZH[difficulty]
                out.append(
                    {
                        "item_type": item_type,
                        "stem": f"【{label}{slot+1}】完成一道与「小数乘法」相关的练习（可拍照上传）。",
                        "answer_key": "按小数乘法法则正确作答。",
                        "rubric": "步骤与结果正确。",
                        "explanation": "先按整数相乘，再按小数位数点小数点。",
                        "hints": ["积的小数位数等于因数小数位数之和。"],
                        "difficulty": difficulty,
                    }
                )
    return out


def _primary_polygon_area_fallback(allowed_types: Sequence[str]) -> List[Dict[str, Any]]:
    """多边形面积章：覆盖三角/平行四边形/梯形/组合图形，套路不重复。"""
    bank: Dict[str, List[Dict[str, Any]]] = {
        "mcq": [
            {
                "item_type": "mcq",
                "stem": "一个三角形底是 6 厘米，高是 4 厘米，面积是多少平方厘米？",
                "options": [
                    {"label": "A", "text": "12", "is_correct": True},
                    {"label": "B", "text": "24", "is_correct": False},
                    {"label": "C", "text": "10", "is_correct": False},
                    {"label": "D", "text": "8", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "S=ah÷2=6×4÷2=12。",
                "hints": ["三角形面积 = 底×高÷2。"],
                "difficulty": 1,
            },
            {
                "item_type": "mcq",
                "stem": "平行四边形底 8 厘米、高 5 厘米，面积是？",
                "options": [
                    {"label": "A", "text": "40 平方厘米", "is_correct": True},
                    {"label": "B", "text": "20 平方厘米", "is_correct": False},
                    {"label": "C", "text": "13 平方厘米", "is_correct": False},
                    {"label": "D", "text": "26 平方厘米", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "S=ah=8×5=40。",
                "hints": ["平行四边形面积 = 底×高。"],
                "difficulty": 1,
            },
            {
                "item_type": "mcq",
                "stem": "梯形面积 40 平方厘米，上底 3 厘米、下底 7 厘米，高是多少厘米？",
                "options": [
                    {"label": "A", "text": "8", "is_correct": True},
                    {"label": "B", "text": "4", "is_correct": False},
                    {"label": "C", "text": "5", "is_correct": False},
                    {"label": "D", "text": "10", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "由 (3+7)h÷2=40 得 5h=40，h=8。",
                "hints": ["先变形公式再求高。"],
                "difficulty": 2,
            },
            {
                "item_type": "mcq",
                "stem": "一个平行四边形与一个三角形等底等高。若平行四边形面积是 36，三角形面积是？",
                "options": [
                    {"label": "A", "text": "18", "is_correct": True},
                    {"label": "B", "text": "36", "is_correct": False},
                    {"label": "C", "text": "72", "is_correct": False},
                    {"label": "D", "text": "9", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "等底等高时，三角形面积是平行四边形的一半。",
                "hints": ["想一想两种面积公式的关系。"],
                "difficulty": 2,
            },
            {
                "item_type": "mcq",
                "stem": "一块长方形木板长 10 厘米、宽 6 厘米，从一角锯下一个底 4 厘米、高 6 厘米的直角三角形。剩下部分面积是？",
                "options": [
                    {"label": "A", "text": "48 平方厘米", "is_correct": True},
                    {"label": "B", "text": "60 平方厘米", "is_correct": False},
                    {"label": "C", "text": "36 平方厘米", "is_correct": False},
                    {"label": "D", "text": "24 平方厘米", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "组合图形用添补/分割：长方形 60，三角形 12，剩下 48。",
                "hints": ["先求长方形，再减去锯下的三角形。"],
                "difficulty": 3,
            },
            {
                "item_type": "mcq",
                "stem": "一个组合图形由左边长方形（长 8 厘米、宽 5 厘米）和右边梯形（上底 3 厘米、下底 5 厘米、高 5 厘米）拼成，总面积是？",
                "options": [
                    {"label": "A", "text": "60 平方厘米", "is_correct": True},
                    {"label": "B", "text": "40 平方厘米", "is_correct": False},
                    {"label": "C", "text": "55 平方厘米", "is_correct": False},
                    {"label": "D", "text": "70 平方厘米", "is_correct": False},
                ],
                "answer_key": "A",
                "explanation": "长方形 40 + 梯形 (3+5)×5÷2=20，共 60。",
                "hints": ["分割成基本图形分别求面积再相加。"],
                "difficulty": 3,
            },
        ],
        "fill_blank": [
            {
                "item_type": "fill_blank",
                "stem": "三角形底 10 厘米、高 6 厘米，面积是 ______ 平方厘米。",
                "answer_key": "30",
                "rubric": "结果正确。",
                "explanation": "10×6÷2=30。",
                "hints": ["S=ah÷2。"],
                "difficulty": 1,
            },
            {
                "item_type": "fill_blank",
                "stem": "平行四边形底 7 分米、高 4 分米，面积是 ______ 平方分米。",
                "answer_key": "28",
                "rubric": "结果正确。",
                "explanation": "7×4=28。",
                "hints": ["S=ah。"],
                "difficulty": 1,
            },
            {
                "item_type": "fill_blank",
                "stem": "梯形面积 42 平方厘米，上底 5 厘米、下底 9 厘米，高是 ______ 厘米。",
                "answer_key": "6",
                "rubric": "结果正确。",
                "explanation": "由 (5+9)h÷2=42 得 7h=42，h=6。",
                "hints": ["高 = 面积×2÷(上底+下底)。"],
                "difficulty": 2,
            },
            {
                "item_type": "fill_blank",
                "stem": "三角形面积 36 平方厘米，高 9 厘米，底是 ______ 厘米。",
                "answer_key": "8",
                "rubric": "结果正确。",
                "explanation": "底=2S÷h=72÷9=8。",
                "hints": ["底 = 面积×2÷高。"],
                "difficulty": 2,
            },
            {
                "item_type": "fill_blank",
                "stem": "长方形长 12 厘米、宽 5 厘米，中间挖去一个底 4 厘米、高 5 厘米的三角形，剩下面积是 ______ 平方厘米。",
                "answer_key": "50",
                "rubric": "结果正确。",
                "explanation": "60−(4×5÷2)=60−10=50。",
                "hints": ["组合图形：大面积减去挖去部分。"],
                "difficulty": 3,
            },
            {
                "item_type": "fill_blank",
                "stem": "一个组合图形可分成一个平行四边形（底 6 厘米、高 4 厘米）和一个三角形（底 6 厘米、高 4 厘米），总面积是 ______ 平方厘米。",
                "answer_key": "36",
                "rubric": "结果正确。",
                "explanation": "平行四边形 24 + 三角形 12 = 36。",
                "hints": ["分割法：各部分面积相加。"],
                "difficulty": 3,
            },
        ],
        "short_answer": [
            {
                "item_type": "short_answer",
                "stem": "已知三角形底 8 厘米、高 5 厘米，求面积。写出算式与结果（可拍照上传）。",
                "answer_key": "8×5÷2=20（平方厘米）",
                "rubric": "算式与结果正确；单位可写可不写。",
                "explanation": "S=ah÷2=8×5÷2=20。",
                "hints": ["套用三角形面积公式。"],
                "difficulty": 1,
            },
            {
                "item_type": "short_answer",
                "stem": "平行四边形底 9 厘米、高 6 厘米，求面积，并写出所用公式。",
                "answer_key": "S=ah=9×6=54（平方厘米）",
                "rubric": "公式、算式、结果正确。",
                "explanation": "平行四边形面积等于底乘高。",
                "hints": ["注意高要对应那条底。"],
                "difficulty": 1,
            },
            {
                "item_type": "short_answer",
                "stem": "梯形面积 35 平方厘米，上底 4 厘米、下底 10 厘米。求高，写出推导步骤。",
                "answer_key": "由 (4+10)h÷2=35 得 7h=35，h=5（厘米）",
                "rubric": "公式变形正确，高=5。",
                "explanation": "先把梯形面积公式变形再求高。",
                "hints": ["高 = 面积×2÷(上底+下底)。"],
                "difficulty": 2,
            },
            {
                "item_type": "short_answer",
                "stem": "一个三角形面积是 48 平方厘米，底是 12 厘米，求高。写出推导过程。",
                "answer_key": "h=2S÷a=96÷12=8（厘米）",
                "rubric": "能由公式变形求出高=8。",
                "explanation": "由 S=ah÷2 得 h=2S÷a。",
                "hints": ["把面积公式反过来用。"],
                "difficulty": 2,
            },
            {
                "item_type": "short_answer",
                "stem": "如图（文字描述）：一个长 10 厘米、宽 5 厘米的长方形，左侧拼上一个底 4 厘米、高 5 厘米的直角三角形。用分割法求组合图形面积，写出分步算式。",
                "answer_key": "长方形 10×5=50；三角形 4×5÷2=10；总面积 50+10=60（平方厘米）",
                "rubric": "能分块计算并求和；结果 60。",
                "explanation": "组合图形用分割法：基本图形面积相加。",
                "hints": ["先认清由哪几个基本图形组成。"],
                "difficulty": 3,
            },
            {
                "item_type": "short_answer",
                "stem": "一块草坪形状可看成梯形（上底 8 米、下底 14 米、高 6 米）中间挖去一个边长 2 米的正方形花坛。求还剩多少平方米可以种草，写出步骤。",
                "answer_key": "梯形 (8+14)×6÷2=66；正方形 2×2=4；剩下 66−4=62（平方米）",
                "rubric": "先求梯形再减正方形；结果 62。",
                "explanation": "组合图形用添补/扣除：大面积减去挖去部分。",
                "hints": ["挖去的部分要从总面积里减掉。"],
                "difficulty": 3,
            },
        ],
        "drawing": [
            {
                "item_type": "drawing",
                "stem": "画出一个底 5 厘米、高 3 厘米的三角形，并标出底和高（可拍照上传）。",
                "answer_key": "三角形轮廓正确，底与高互相垂直且标注清楚。",
                "rubric": "图形、垂直关系、标注齐全。",
                "explanation": "高必须从顶点垂直画到底边所在直线。",
                "hints": ["先画底，再画高。"],
                "difficulty": 1,
            },
            {
                "item_type": "drawing",
                "stem": "画出一个平行四边形，标出一组底和对应的高。",
                "answer_key": "平行四边形正确，底与高垂直并标注。",
                "rubric": "对边平行，高垂直于底。",
                "explanation": "高是垂直于底的线段。",
                "hints": ["高不一定在图形内部。"],
                "difficulty": 1,
            },
            {
                "item_type": "drawing",
                "stem": "画出一个上底 3 厘米、下底 7 厘米、高 4 厘米的梯形，并标注各边与高。",
                "answer_key": "梯形两底平行，高垂直，尺寸标注齐全。",
                "rubric": "形状与标注正确。",
                "explanation": "梯形只有一组对边平行。",
                "hints": ["先画两底再定高。"],
                "difficulty": 2,
            },
            {
                "item_type": "drawing",
                "stem": "在方格纸上画一个面积为 12 平方厘米的三角形（每小格边长 1 厘米），并说明底和高取多少。",
                "answer_key": "例如底 6 高 4，或底 8 高 3，使 ah÷2=12。",
                "rubric": "图形合理且面积确为 12。",
                "explanation": "只要底×高÷2=12 即可。",
                "hints": ["先想好底和高再画。"],
                "difficulty": 2,
            },
            {
                "item_type": "drawing",
                "stem": "画出一个由长方形和三角形组成的组合图形，标出各部分的长、宽、底、高，并用分割法求出总面积（可拍照上传）。",
                "answer_key": "图形由长方形+三角形组成，标注齐全，分步求面积后相加正确。",
                "rubric": "能体现组合图形与分割计算。",
                "explanation": "组合图形先分割成基本图形再求面积。",
                "hints": ["先画清楚拼法，再标数据。"],
                "difficulty": 3,
            },
            {
                "item_type": "drawing",
                "stem": "画出一个大长方形，并在内部挖去一个三角形（阴影），标出数据后用添补法（大减小）求阴影外剩余面积。",
                "answer_key": "大长方形与内部三角形标注清楚，剩余面积=大−小，计算正确。",
                "rubric": "体现添补/扣除思路。",
                "explanation": "添补法：先求大图形再减去添上或挖去的部分。",
                "hints": ["剩余 = 长方形 − 三角形。"],
                "difficulty": 3,
            },
        ],
    }

    out: List[Dict[str, Any]] = []
    for item_type in allowed_types:
        items = bank.get(item_type) or []
        if items:
            out.extend(items)
            continue
        for difficulty in DIFFICULTY_LEVELS:
            for slot in range(exercises_for_difficulty(difficulty)):
                label = DIFFICULTY_LABELS_ZH[difficulty]
                out.append(
                    {
                        "item_type": item_type,
                        "stem": f"【{label}{slot+1}】一个三角形底 {4+slot} 厘米、高 {3+difficulty} 厘米，求面积。",
                        "answer_key": str((4 + slot) * (3 + difficulty) // 2),
                        "rubric": "结果正确。",
                        "explanation": "S=ah÷2。",
                        "hints": ["底×高÷2。"],
                        "difficulty": difficulty,
                    }
                )
    return out


def build_content_exercises_fallback(
    chapter_title: str,
    snippet: str,
    key_points: Optional[List[str]] = None,
    *,
    allowed_types: Optional[Sequence[str]] = None,
) -> List[Dict[str, Any]]:
    """Content-grounded fallback：对每个允许题型生成 6 道（难度 2+2+2）。"""
    points = [str(p).strip() for p in (key_points or []) if str(p).strip()]
    focus = points[0] if points else chapter_title
    focus_b = points[1] if len(points) > 1 else "基本概念与性质"
    focus_c = points[2] if len(points) > 2 else "典型计算与应用"
    types = [
        t
        for t in (allowed_types or DEFAULT_EXERCISE_ITEM_TYPES)
        if t in ALL_EXERCISE_ITEM_TYPES
    ] or list(DEFAULT_EXERCISE_ITEM_TYPES)

    title = chapter_title or ""
    blob = f"{title} {' '.join(points)}"
    if any(k in title for k in ("小数乘法", "小数乘整数", "小数乘小数")) or any(
        "小数乘" in p for p in points
    ):
        return _primary_decimal_mul_fallback(types)
    if any(
        k in blob
        for k in (
            "多边形的面积",
            "三角形的面积",
            "平行四边形的面积",
            "梯形的面积",
            "组合图形",
        )
    ) or (
        "面积" in blob
        and any(k in blob for k in ("三角形", "梯形", "平行四边形", "多边形"))
    ):
        return _primary_polygon_area_fallback(types)

    hint = _safe_study_hint(title, focus, snippet)
    # 通用兜底也要出具体题，禁止「请完成一道与…相关的练习」空壳
    concrete_bank = _generic_concrete_fallback(title, points, types, hint)
    if concrete_bank:
        return concrete_bank

    templates: List[Dict[str, Any]] = []
    for item_type in types:
        for difficulty in DIFFICULTY_LEVELS:
            for slot in range(exercises_for_difficulty(difficulty)):
                idx = slot + 1
                label = DIFFICULTY_LABELS_ZH[difficulty]
                target = (
                    focus
                    if difficulty == DIFFICULTY_BASIC
                    else (focus_b if difficulty == DIFFICULTY_INTERMEDIATE else focus_c)
                )
                n1, n2 = 2 + slot + difficulty, 3 + slot * 2
                if item_type == "mcq":
                    templates.append(
                        {
                            "item_type": "mcq",
                            "stem": f"与「{target}」有关：若相关量为 {n1} 和 {n2}，下列哪一项计算最合理？",
                            "options": [
                                {"label": "A", "text": f"先确认公式适用条件，再代入 {n1}、{n2} 计算", "is_correct": True},
                                {"label": "B", "text": f"不看条件，直接把 {n1}+{n2} 当答案", "is_correct": False},
                                {"label": "C", "text": "只抄结论，不写计算过程", "is_correct": False},
                                {"label": "D", "text": "任意猜一个接近的数", "is_correct": False},
                            ],
                            "answer_key": "A",
                            "explanation": f"应用「{target}」必须先核验条件再计算。",
                            "hints": [hint],
                            "difficulty": difficulty,
                        }
                    )
                elif item_type == "mcq_multi":
                    templates.append(
                        {
                            "item_type": "mcq_multi",
                            "stem": f"关于「{target}」的正确做法有哪些？（多选）",
                            "options": [
                                {"label": "A", "text": "对照例题弄清每一步", "is_correct": True},
                                {"label": "B", "text": "用自己的话复述关键步骤", "is_correct": True},
                                {"label": "C", "text": "忽略题设条件直接写结论", "is_correct": False},
                                {"label": "D", "text": "做完后用特例或估算检查", "is_correct": True},
                            ],
                            "answer_key": "A,B,D",
                            "explanation": "理解步骤、复述要点并检验。",
                            "hints": [hint],
                            "difficulty": difficulty,
                        }
                    )
                elif item_type == "true_false":
                    templates.append(
                        {
                            "item_type": "true_false",
                            "stem": f"判断：使用「{target}」时可以忽略适用条件直接套公式。",
                            "options": [
                                {"label": "A", "text": "正确", "is_correct": False},
                                {"label": "B", "text": "错误", "is_correct": True},
                            ],
                            "answer_key": "B",
                            "explanation": "必须先核验适用条件。",
                            "hints": ["先想适用条件，再判断对错。"],
                            "difficulty": difficulty,
                        }
                    )
                elif item_type == "fill_blank":
                    templates.append(
                        {
                            "item_type": "fill_blank",
                            "stem": f"根据「{target}」，当已知量分别为 {n1} 与 {n2} 时，先应写出的关系式是：______。",
                            "answer_key": f"应写出与「{target}」对应的公式或数量关系。",
                            "rubric": "关系式正确、要素齐全。",
                            "explanation": f"对照「{target}」写出公式再代入。",
                            "hints": [hint],
                            "difficulty": difficulty,
                        }
                    )
                elif item_type == "drawing":
                    templates.append(
                        {
                            "item_type": "drawing",
                            "stem": f"画出与「{target}」相关的示意图，并标注关键量（可拍照上传）。",
                            "answer_key": f"图中应正确体现「{target}」的关键要素与标注。",
                            "rubric": "图形正确、标注齐全。",
                            "explanation": f"对照教材图示检查「{target}」。",
                            "hints": ["先画轮廓再标注关键量。"],
                            "difficulty": difficulty,
                        }
                    )
                elif item_type == "coding":
                    templates.append(
                        {
                            "item_type": "coding",
                            "stem": f"编写程序：输入与「{target}」相关的量，输出计算结果，并说明思路。",
                            "answer_key": "程序正确处理输入并输出符合题意的结果。",
                            "rubric": "正确性、可读性、边界处理。",
                            "explanation": f"算法步骤对应「{target}」。",
                            "hints": ["先写输入输出，再写核心步骤。"],
                            "difficulty": difficulty,
                        }
                    )
                else:
                    templates.append(
                        {
                            "item_type": item_type if item_type in ALL_EXERCISE_ITEM_TYPES else "short_answer",
                            "stem": (
                                f"已知与「{target}」相关的量为 {n1}、{n2}，"
                                f"请列出算式并求出结果（可手写拍照上传）。"
                            ),
                            "answer_key": f"应正确应用「{target}」列出算式并计算结果。",
                            "rubric": "步骤完整、结果正确、允许等价写法。",
                            "explanation": f"按「{target}」公式代入 {n1}、{n2} 计算。",
                            "hints": [hint],
                            "difficulty": difficulty,
                        }
                    )
    return templates


def _generic_concrete_fallback(
    title: str,
    points: List[str],
    types: Sequence[str],
    hint: str,
) -> List[Dict[str, Any]]:
    """无法识别专题时返回空，走上方通用具体题模板。"""
    return []


def fallback_course_layout(title: str, description: Optional[str], text: str) -> Dict[str, Any]:
    outline = build_source_outline(text)
    chapters_seed = outline["chapters"][:8] or [{"code": "ch1", "title": title, "order_index": 1}]
    snippets = _split_source_snippets(text, len(chapters_seed))
    chapters = []

    for index, seed in enumerate(chapters_seed, start=1):
        chapter_title = seed["title"] or f"第 {index} 章"
        snippet = snippets[index - 1] or excerpt_for_chapter(text, chapter_title)
        key_points = resolve_chapter_foci(chapter_title)
        allowed_types = resolve_chapter_exercise_types(
            chapter_title, key_points=key_points, course_title=title, snippet=snippet
        )
        chapters.append(
            {
                "code": seed["code"],
                "title": chapter_title,
                "summary": f"围绕{chapter_title}，掌握{'、'.join(key_points[:3])}，并能完成相关计算与应用。",
                "content": (
                    f"## 学习导入\n本章对应「{chapter_title}」，请结合定义、公式与例题系统学习"
                    f"（当前为离线兜底提纲，开通模型后请「重写本章」生成完整精讲）。\n\n"
                    f"## 核心知识点\n"
                    + "\n".join(f"- {item}" for item in key_points)
                    + "\n\n## 课堂练习\n完成下方练习后，回看错题对应知识点。"
                ),
                "learning_objectives": [f"掌握{p}" for p in key_points[:3]],
                "key_points": key_points[:6],
                "activities": ["阅读本章精讲", "完成章节练习", "整理错题"],
                "estimated_minutes": 45,
                "order_index": index,
                "exercises": build_content_exercises_fallback(
                    chapter_title, snippet, key_points, allowed_types=allowed_types
                ),
            }
        )

    return {
        "summary": description or f"{title} 的标准化课程排版与练习。",
        "target_audience": "学生",
        "template_version": "practice-v2",
        "chapters": chapters,
        "generation_source": "fallback",
    }


def normalize_exercises_with_quota(
    exercises: Any,
    *,
    chapter_title: str,
    snippet: str = "",
    key_points: Optional[List[str]] = None,
    allowed_types: Optional[Sequence[str]] = None,
    course_title: str = "",
    enforce_min_types: bool = True,
) -> ExerciseNormalizeResult:
    """解析 / 去重 / 质量过滤后按题型×难度分桶，不注入占位符凑配额。

    配额：每种题型 基础3 + 进阶4 + 挑战3。任一分组不足则 is_valid=False 并给出缺失明细。
    """
    types = list(
        allowed_types
        or resolve_chapter_exercise_types(
            chapter_title,
            key_points=key_points,
            course_title=course_title,
            snippet=snippet,
        )
    )
    types = [t for t in types if t in ALL_EXERCISE_ITEM_TYPES][:MAX_TYPES_PER_CHAPTER]
    if enforce_min_types and len(types) < MIN_TYPES_PER_CHAPTER:
        for fallback_type in DEFAULT_EXERCISE_ITEM_TYPES:
            if fallback_type not in types:
                types.append(fallback_type)
            if len(types) >= MIN_TYPES_PER_CHAPTER:
                break

    type_set = set(types)
    incoming: List[Dict[str, Any]] = []
    existing_keys: set[str] = set()
    if isinstance(exercises, list):
        for exercise in exercises[: MAX_EXERCISES_PER_CHAPTER + 12]:
            item = _normalize_exercise(exercise)
            if not item or _is_meta_exercise(item) or _is_placeholder_filler_stem(str(item.get("stem") or "")):
                continue
            if not _exercise_passes_quality(item):
                continue
            item = _coerce_exercise_item_type(item)
            if item["item_type"] not in type_set:
                for fallback in ("short_answer", "fill_blank", "mcq"):
                    if fallback in type_set:
                        item["item_type"] = fallback
                        break
                else:
                    continue
            key = _stem_dedupe_key(item["stem"])
            if key and key in existing_keys:
                continue
            if key:
                existing_keys.add(key)
            incoming.append(item)

    buckets: Dict[Tuple[str, int], List[Dict[str, Any]]] = {
        (item_type, difficulty): []
        for item_type in types
        for difficulty in DIFFICULTY_LEVELS
    }

    def _try_place(item: Dict[str, Any], *, allow_remap: bool = True) -> bool:
        item_type = str(item.get("item_type") or "").strip().lower()
        if item_type not in type_set:
            return False
        difficulty = _clamp_exercise_difficulty(item.get("difficulty"), DIFFICULTY_BASIC)
        key = (item_type, difficulty)
        if len(buckets[key]) < exercises_for_difficulty(difficulty):
            item["difficulty"] = difficulty
            buckets[key].append(item)
            return True
        if not allow_remap:
            return False
        for alt in DIFFICULTY_LEVELS:
            alt_key = (item_type, alt)
            if len(buckets[alt_key]) < exercises_for_difficulty(alt):
                remapped = dict(item)
                remapped["difficulty"] = alt
                buckets[alt_key].append(remapped)
                return True
        return False

    for item in incoming:
        _try_place(item, allow_remap=True)

    missing: List[ExerciseQuotaMissing] = []
    counts: Dict[str, Dict[str, int]] = {}
    for item_type in types:
        counts[item_type] = {}
        for difficulty in DIFFICULTY_LEVELS:
            slot_key = (item_type, difficulty)
            have = len(buckets[slot_key])
            need = exercises_for_difficulty(difficulty)
            label = DIFFICULTY_LABELS_ZH.get(difficulty, str(difficulty))
            counts[item_type][label] = have
            if have < need:
                missing.append(
                    ExerciseQuotaMissing(
                        item_type=item_type,
                        difficulty=difficulty,
                        difficulty_label=label,
                        have=have,
                        need=need,
                    )
                )
                logger.info(
                    "[Course Exercises] %s/%s/%s only %s/%s after normalize (no filler)",
                    chapter_title,
                    item_type,
                    label,
                    have,
                    need,
                )

    ordered: List[Dict[str, Any]] = []
    for item_type in types:
        for difficulty in DIFFICULTY_LEVELS:
            ordered.extend(buckets[(item_type, difficulty)][: exercises_for_difficulty(difficulty)])
    ordered = ordered[:MAX_EXERCISES_PER_CHAPTER]
    return ExerciseNormalizeResult(
        exercises=ordered,
        is_valid=len(missing) == 0 and bool(ordered),
        missing=missing,
        counts=counts,
        allowed_types=types,
    )


def normalize_exercises(
    exercises: Any,
    *,
    chapter_title: str,
    snippet: str = "",
    key_points: Optional[List[str]] = None,
    allowed_types: Optional[Sequence[str]] = None,
    course_title: str = "",
    enforce_min_types: bool = True,
) -> List[Dict[str, Any]]:
    """兼容旧调用：返回归一化后的有效题目列表（不注入占位符）。"""
    return normalize_exercises_with_quota(
        exercises,
        chapter_title=chapter_title,
        snippet=snippet,
        key_points=key_points,
        allowed_types=allowed_types,
        course_title=course_title,
        enforce_min_types=enforce_min_types,
    ).exercises


# 题型展示/入库顺序
EXERCISE_TYPE_ORDER = (
    "mcq",
    "mcq_multi",
    "true_false",
    "fill_blank",
    "short_answer",
    "essay",
    "drawing",
    "coding",
)


def resolve_chapter_exercise_types(
    chapter_title: str,
    *,
    key_points: Optional[List[str]] = None,
    course_title: str = "",
    snippet: str = "",
) -> List[str]:
    """按章节内容挑选 2–4 种题型；每种题型后续强制 基础3+进阶4+挑战3。

    题型判定以章节标题 + 知识点为主，避免全书摘录串章把「小数乘法」误判成画图题。
    """
    title = (chapter_title or "").strip()
    points_text = " ".join(str(p) for p in (key_points or [])[:8])
    # 仅用章节侧信号做几何/画图判定；课程总标题与长摘录容易串章
    chapter_blob = f"{title} {points_text}".lower()
    course_blob = f"{course_title or ''} {title} {points_text}".lower()
    # snippet 只辅助编程/大学向，截短且不参与画图判定
    soft_blob = f"{course_blob} {(snippet or '')[:200]}".lower()

    selected: List[str] = []

    def _add(item_type: str) -> None:
        if item_type in ALL_EXERCISE_ITEM_TYPES and item_type not in selected:
            selected.append(item_type)

    calc_chapter = any(
        k in chapter_blob
        for k in ("乘法", "除法", "小数乘", "小数除", "竖式", "解方程", "运算律", "简便计算")
    )
    geometry_chapter = any(
        k in chapter_blob
        for k in (
            "面积",
            "周长",
            "图形",
            "几何",
            "三角形",
            "平行四边形",
            "梯形",
            "圆的",
            "画图",
            "示意图",
            "数对",
            "位置",
            "坐标",
            "角的",
            "对称",
        )
    ) and not calc_chapter

    # 编程课（可用课名）
    if any(k in soft_blob for k in ("python", "java", "编程", "程序设计", "代码", "算法实现", "leetcode")):
        _add("coding")
        _add("mcq")
        _add("short_answer")
        _add("fill_blank")

    # 图形 / 几何 / 画图 —— 仅当本章本身是图形向
    if geometry_chapter:
        _add("drawing")
        _add("mcq")
        _add("fill_blank")
        _add("short_answer")

    # 判断 / 可能性 / 概念辨析
    if any(k in chapter_blob for k in ("可能性", "判断", "方程的意义", "用字母表示数")):
        _add("true_false")
        _add("mcq")

    # 计算 / 运算 / 小数乘除 / 方程 —— 竖式手写归简答，不归画图
    if calc_chapter or any(k in chapter_blob for k in ("运算", "计算", "小数", "解方程", "简便")):
        _add("mcq")
        _add("fill_blank")
        _add("short_answer")

    # 多选适合综合复习
    if any(k in chapter_blob for k in ("总复习", "综合")):
        _add("mcq_multi")
        _add("mcq")
        _add("short_answer")

    # 论述 / 证明倾向
    if any(k in soft_blob for k in ("证明", "论述", "大学", "概率论", "数理统计")):
        _add("essay")
        _add("short_answer")
        _add("mcq")

    if not selected:
        selected = list(DEFAULT_EXERCISE_ITEM_TYPES)

    # 计算章严禁夹带 drawing
    if calc_chapter and "drawing" in selected:
        selected = [t for t in selected if t != "drawing"]

    # 保证至少有一种客观题 + 一种可写开放题
    if not any(t in OBJECTIVE_EXERCISE_TYPES for t in selected):
        _add("mcq")
    if not any(t in AI_GRADED_EXERCISE_TYPES or t == "fill_blank" for t in selected):
        _add("short_answer")

    return selected[:MAX_TYPES_PER_CHAPTER]


_CALC_STEM_MARKERS = (
    "列竖式",
    "竖式计算",
    "计算：",
    "计算:",
    "求积",
    "求商",
    "×",
    "÷",
    "等于多少",
)
_DRAW_STEM_MARKERS = (
    "画出",
    "画一画",
    "画图",
    "示意图",
    "作图",
    "标注",
    "在图中",
)


def _looks_like_fill_blank_stem(stem: str) -> bool:
    """题干是否明显是填空形式。"""
    text = stem or ""
    if _BLANK_TOKEN_RE.search(text):
        return True
    if "填空" in text:
        return True
    # 连续空括号/下划线占位
    if re.search(r"(（\s*）|\(\s*\)|_\s*_){1,}", text) and ("=" in text or "是" in text):
        return True
    return False


def _coerce_exercise_item_type(item: Dict[str, Any]) -> Dict[str, Any]:
    """纠正题型与题干明显不符（如「画图题」却是列竖式；「简答题」却是填空）。"""
    out = dict(item)
    item_type = str(out.get("item_type") or "").strip().lower()
    stem = str(out.get("stem") or "")

    # 简答/论述却写成填空 → 改回填空题
    if item_type in {"short_answer", "essay"} and _looks_like_fill_blank_stem(stem):
        out["item_type"] = "fill_blank"
        if not str(out.get("answer_key") or "").strip():
            out["answer_key"] = "按空填写正确结果。"
        if not str(out.get("rubric") or "").strip():
            out["rubric"] = "填空结果正确即可；等价写法可给分。"
        return out

    # 填空题干却标成选择且无有效选项 → 改回填空
    if item_type in {"mcq", "mcq_multi"} and _looks_like_fill_blank_stem(stem):
        options = out.get("options") if isinstance(out.get("options"), list) else []
        valid_opts = [
            o for o in options if isinstance(o, dict) and str(o.get("text") or "").strip()
        ]
        if len(valid_opts) < 2:
            out["item_type"] = "fill_blank"
            out["options"] = None
            return out

    if item_type == "drawing":
        looks_calc = any(m in stem for m in _CALC_STEM_MARKERS)
        looks_draw = any(m in stem for m in _DRAW_STEM_MARKERS)
        if looks_calc and not looks_draw:
            out["item_type"] = "short_answer"
            if "拍照" not in stem and "竖式" in stem:
                out["stem"] = stem.rstrip("。．.？?") + "（可在纸上列竖式后拍照上传）。"
            if not str(out.get("rubric") or "").strip():
                out["rubric"] = "竖式步骤正确、小数点位置正确即可；允许多种书写格式。"
    return out


def sort_exercises_by_type(exercises: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """按题型固定顺序排序；同题型内按难度 基础→进阶→挑战，再保持原相对顺序。"""

    def _rank(item: Dict[str, Any]) -> tuple:
        item_type = str(item.get("item_type") or "").strip().lower()
        try:
            type_rank = EXERCISE_TYPE_ORDER.index(item_type)
        except ValueError:
            type_rank = len(EXERCISE_TYPE_ORDER)
        difficulty = _clamp_exercise_difficulty(item.get("difficulty"), DIFFICULTY_BASIC)
        return (type_rank, difficulty, item_type)

    indexed = list(enumerate(exercises))
    indexed.sort(key=lambda pair: (_rank(pair[1]), pair[0]))
    return [item for _, item in indexed]


def normalize_course_layout(layout: Dict[str, Any], title: str, description: Optional[str], text: str) -> Dict[str, Any]:
    fallback = fallback_course_layout(title, description, text)
    chapters = layout.get("chapters")
    if not isinstance(chapters, list) or not chapters:
        return fallback

    normalized_chapters = []
    for index, raw in enumerate(chapters[:10], start=1):
        if not isinstance(raw, dict):
            continue
        fallback_chapter = fallback["chapters"][min(index - 1, len(fallback["chapters"]) - 1)]
        chapter_title = str(raw.get("title") or fallback_chapter["title"])[:255]
        key_points = (
            raw.get("key_points")
            if isinstance(raw.get("key_points"), list)
            else fallback_chapter["key_points"]
        )
        snippet = excerpt_for_chapter(text, chapter_title) or fallback_chapter.get("content", "")
        normalized_exercises = normalize_exercises(
            raw.get("exercises"),
            chapter_title=chapter_title,
            snippet=snippet,
            key_points=key_points,
            course_title=title,
        )

        normalized_chapters.append(
            {
                "code": str(raw.get("code") or f"ch{index}")[:64],
                "title": chapter_title,
                "summary": str(raw.get("summary") or fallback_chapter["summary"]),
                "content": str(raw.get("content") or fallback_chapter["content"]),
                "learning_objectives": raw.get("learning_objectives")
                if isinstance(raw.get("learning_objectives"), list)
                else fallback_chapter["learning_objectives"],
                "key_points": key_points,
                "activities": raw.get("activities") if isinstance(raw.get("activities"), list) else fallback_chapter["activities"],
                "estimated_minutes": int(raw.get("estimated_minutes") or fallback_chapter["estimated_minutes"]),
                "order_index": int(raw.get("order_index") or index),
                "exercises": normalized_exercises,
            }
        )

    if not normalized_chapters:
        return fallback

    return {
        "summary": str(layout.get("summary") or fallback["summary"]),
        "target_audience": str(layout.get("target_audience") or "学生"),
        "template_version": str(layout.get("template_version") or "practice-v2"),
        "chapters": normalized_chapters,
        "generation_source": layout.get("generation_source") or "deepseek",
    }


def _create_course_llm(*, timeout: int = 120, max_tokens: int = 8192, temperature: float = 0.3):
    return LLMServiceFactory.create(
        api_base_url=settings.deepseek_base_url,
        api_key=settings.deepseek_api_key,
        model_name=settings.deepseek_model,
        timeout=max(settings.default_llm_timeout, timeout),
        max_tokens=max(settings.default_llm_max_tokens, max_tokens),
        temperature=temperature,
    )


def resolve_chapter_foci(chapter_title: str, key_points: Optional[List[str]] = None) -> List[str]:
    title = chapter_title or ""
    for needle, foci in PRIMARY_MATH_CHAPTER_FOCI.items():
        if needle in title:
            return foci
    for needle, foci in TEXTBOOK_CHAPTER_FOCI.items():
        if needle in title:
            return foci
    cleaned = [str(p).strip() for p in (key_points or []) if str(p).strip() and p not in {"概念关系", "典型应用"}]
    if cleaned:
        return cleaned
    return [title or "本章核心概念", "基本性质与公式", "典型计算", "常见题型"]


def is_thin_or_seed_source(text: str) -> bool:
    """Detect placeholder seed text produced when PDF OCR/text extraction fails."""
    if not text or len(text.strip()) < 400:
        return True
    markers = (
        "资料状态：上传资料为图片型",
        "系统尚未接入 OCR",
        "系统已尝试文本层提取与 OCR",
        "练习方向：围绕本章核心概念生成选择题和简答题",
    )
    if any(marker in text for marker in markers):
        return True
    # Garbled text layers / CID dumps can be long but still useless for grounding.
    try:
        from app.services.pdf_extract_service import textbook_text_quality

        if textbook_text_quality(text) < 0.28:
            return True
    except Exception:
        pass
    return False


_THIN_CHAPTER_MARKERS = (
    "明确概念、符号、适用条件与常见变形",
    "重点不是背目录",
    "重点打通定义、条件与计算",
    "完成下方练习后，回看错题对应知识点",
)


def is_thin_chapter_content(content: str) -> bool:
    """识别套话兜底/过短精讲（学生会感觉「精讲越来越少」）。"""
    text = (content or "").strip()
    if not text:
        return True
    if any(m in text for m in _THIN_CHAPTER_MARKERS):
        return True
    plain = re.sub(r"[#>*`\-]+", "", text)
    plain = re.sub(r"\s+", "", plain)
    if len(plain) < 900:
        return True
    dollar_count = text.count("$")
    has_display = "$$" in text
    has_def = any(k in text for k in ("定义", "定理", "性质", "分布律", "密度", "公式"))
    if dollar_count < 4 and not has_display:
        return True
    if not has_def and len(plain) < 1600:
        return True
    return False


def _chapter_content_prompt_payload(
    *,
    course_title: str,
    chapter_title: str,
    order_index: int,
    foci: List[str],
    excerpt: str,
    snippets: List[str],
    thin_source: bool,
    textbook_hint: str,
    existing_summary: str,
    audience_band: str,
    audience_rules: List[str],
    reinforce: bool = False,
) -> Dict[str, Any]:
    rules = [
        "禁止所有章节共用同一句摘要；summary 必须出现本章特有概念",
        "key_points 必须是具体知识点，禁止“概念关系”“典型应用”",
        "不要输出 exercises 字段（习题另由专用接口生成）",
        "content 必须是教材级精讲正文，禁止提纲/目录式空壳："
        "禁止每条知识点只写「明确概念、符号、适用条件与常见变形」这类套话",
        "篇幅：正文（content）建议 2200–4500 汉字；每个 knowledge_anchors 至少展开："
        "定义陈述 + 关键公式（$...$ 或 $$...$$）+ 适用条件 + 1 个简短例题思路",
        "结构建议用二级标题：学习导入、核心定义与定理、典型分布/公式、例题思路、易错点、小结",
        "公式须尽量贴近国内概率论教材排版，用 MathLive 可渲染的 LaTeX，放在 $...$ 或 $$...$$",
        "组合数必须用 \\binom{n}{k}，禁止 C_n^k / C(n,k)",
        "离散取值概率用花括号：P\\{X=k\\}、P\\{X\\geqslant 2\\}；事件概率用圆括号：P(A)、P(A\\cup B)、P(\\bar{A})、P(A_2|A_1)",
        "不等号用教材斜体：\\geqslant / \\leqslant（不要用 \\ge / \\le）",
        "重要公式、分布律、求和恒等式、多步推导用 $$...$$ 独立成行（居中；求和上下限写在 \\sum 上下）",
        "多行对齐用 \\begin{aligned}...\\end{aligned}；分段函数用 \\begin{cases}...\\end{cases}",
        "允许：\\frac \\sqrt \\sum_{}^{} \\prod \\int \\lim \\binom \\underbrace "
        "\\bar \\overline \\cdot \\cdots \\ldots \\quad \\geqslant \\leqslant "
        "\\cup \\cap \\subset \\emptyset \\sim \\to \\left \\right "
        "\\begin{aligned}\\end{aligned} \\begin{cases}\\end{cases} 与希腊字母",
        "禁止公式内 % 注释；禁止多余整式外层大括号；禁止 C_n^k",
        "教材风格示例（对照盛骤《概率论与数理统计》）："
        "$$P\\{X=k\\}=\\binom{n}{k} p^k q^{n-k},\\quad k=0,1,2,\\ldots,n.$$ "
        "$$\\sum_{k=0}^{n}P\\{X=k\\}=\\sum_{k=0}^{n}\\binom{n}{k}p^k q^{n-k}=(p+q)^n=1.$$ "
        "$$P\\{X=k\\}=\\frac{\\lambda^k e^{-\\lambda}}{k!},\\quad k=0,1,2,\\ldots$$ "
        "$$P\\{X\\geqslant 2\\}=1-P\\{X=0\\}-P\\{X=1\\}$$ "
        "$$P(\\bar{A})=1-P(A)$$ "
        "$$P(A\\cup B)=P(A)+P(B)-P(AB)$$ "
        "$$X\\sim b(n,p),\\quad np=\\lambda.$$ "
        "连乘省略号用 \\cdots：$(n-1)\\cdots(n-k+1)$；数列用 \\ldots：$0,1,2,\\ldots,n$",
        "「服从分布」写成 $X\\sim b(n,p)$ / $X\\sim \\pi(\\lambda)$ / $X\\sim N(\\mu,\\sigma^2)$，禁止 *N",
        "求和用 \\sum，禁止希腊字母 Σ 冒充求和",
        *audience_rules,
    ]
    if reinforce:
        rules = [
            "上一次输出过短或像提纲，本次必须重写为完整教材精讲，禁止再输出条目套话。",
            "每个知识点都要写出可朗读的定义段落与至少一条 $$...$$ 公式。",
            *rules,
        ]
    return {
        "course_title": course_title,
        "chapter_title": chapter_title,
        "chapter_order": order_index,
        "knowledge_anchors": foci,
        "source_excerpt": excerpt,
        "textbook_snippets": snippets,
        "source_is_thin": thin_source,
        "textbook_hint": textbook_hint,
        "existing_summary": existing_summary,
        "audience_band": audience_band,
        "output_schema": {
            "summary": "2-3 句、只描述本章特有内容，禁止套话；若含公式也用 $...$",
            "content": (
                "Markdown 教材精讲（非提纲）：学习导入、核心定义/定理（含公式）、"
                "典型分布或推导、例题思路、易错点、小结；公式一律 $...$ / $$...$$"
            ),
            "learning_objectives": ["可观测学习目标"],
            "key_points": ["真实知识点名称，禁止写概念关系/典型应用这种空标签"],
            "activities": ["学习活动"],
            "estimated_minutes": 45,
        },
        "rules": rules,
    }


def build_rich_chapter_fallback(chapter_title: str, foci: Optional[List[str]] = None) -> str:
    """LLM 不可用时的教材级精讲兜底（含公式），避免落库空壳提纲。"""
    title = chapter_title or "本章"
    points = resolve_chapter_foci(title, foci)

    if "随机变量及其分布" in title:
        return (
            f"## 学习导入\n"
            f"本章对应教材「{title}」。核心是：用分布函数刻画随机变量，"
            f"再分别掌握离散型（分布律）与连续型（密度），并能求随机变量函数的分布。\n\n"
            f"## 随机变量与分布函数\n"
            f"设随机试验的样本空间为 $\\Omega$，若对每个 $e\\in\\Omega$ 都有唯一实数 $X(e)$ 与之对应，"
            f"则称 $X$ 为随机变量。\n\n"
            f"分布函数定义为\n"
            f"$$F(x)=P\\{{X\\leqslant x\\}},\\quad -\\infty<x<+\\infty.$$\n"
            f"它具有：单调不减、$0\\leqslant F(x)\\leqslant 1$、右连续，且\n"
            f"$$\\lim_{{x\\to-\\infty}}F(x)=0,\\quad \\lim_{{x\\to+\\infty}}F(x)=1.$$\n"
            f"对任意 $a<b$，\n"
            f"$$P\\{{a<X\\leqslant b\\}}=F(b)-F(a).$$\n\n"
            f"## 离散型随机变量\n"
            f"若 $X$ 只取有限或可列个值 $x_1,x_2,\\ldots$，记 $p_k=P\\{{X=x_k\\}}$，则分布律满足\n"
            f"$$p_k\\geqslant 0,\\quad \\sum_k p_k=1.$$\n"
            f"分布函数为\n"
            f"$$F(x)=\\sum_{{x_k\\leqslant x}}p_k.$$\n\n"
            f"### （一）0-1 分布\n"
            f"$$P\\{{X=1\\}}=p,\\quad P\\{{X=0\\}}=1-p\\quad(0<p<1).$$\n\n"
            f"### （二）二项分布 $X\\sim b(n,p)$\n"
            f"$$P\\{{X=k\\}}=\\binom{{n}}{{k}}p^k(1-p)^{{n-k}},\\quad k=0,1,\\ldots,n.$$\n"
            f"且\n"
            f"$$\\sum_{{k=0}}^{{n}}P\\{{X=k\\}}=(p+(1-p))^n=1.$$\n\n"
            f"### （三）泊松分布 $X\\sim \\pi(\\lambda)$（$\\lambda>0$）\n"
            f"$$P\\{{X=k\\}}=\\frac{{\\lambda^k e^{{-\\lambda}}}}{{k!}},\\quad k=0,1,2,\\ldots$$\n"
            f"当 $n$ 很大、$p$ 很小且 $np=\\lambda$ 时，二项分布可用泊松近似。\n\n"
            f"## 连续型随机变量\n"
            f"若存在非负可积函数 $f(x)$，使\n"
            f"$$F(x)=\\int_{{-\\infty}}^{{x}}f(t)\\,dt,$$\n"
            f"则称 $f$ 为概率密度，并有\n"
            f"$$f(x)\\geqslant 0,\\quad \\int_{{-\\infty}}^{{+\\infty}}f(x)\\,dx=1,$$\n"
            f"$$P\\{{a<X\\leqslant b\\}}=\\int_{{a}}^{{b}}f(x)\\,dx.$$\n\n"
            f"### 均匀分布 $X\\sim U(a,b)$\n"
            f"$$f(x)=\\begin{{cases}}\\dfrac{{1}}{{b-a}},&a<x<b,\\\\0,&\\text{{其他.}}\\end{{cases}}$$\n\n"
            f"### 指数分布（参数 $\\lambda>0$）\n"
            f"$$f(x)=\\begin{{cases}}\\lambda e^{{-\\lambda x}},&x>0,\\\\0,&x\\leqslant 0.\\end{{cases}}$$\n\n"
            f"### 正态分布 $X\\sim N(\\mu,\\sigma^2)$\n"
            f"$$f(x)=\\frac{{1}}{{\\sqrt{{2\\pi}}\\,\\sigma}}"
            f"\\exp\\!\\left(-\\frac{{(x-\\mu)^2}}{{2\\sigma^2}}\\right),\\quad -\\infty<x<+\\infty.$$\n"
            f"标准化：$Z=\\dfrac{{X-\\mu}}{{\\sigma}}\\sim N(0,1)$。\n\n"
            f"## 概率密度与分布函数\n"
            f"在 $f$ 的连续点，$F'(x)=f(x)$。计算概率时优先把事件改写成区间，再积分或查标准正态表。\n\n"
            f"## 随机变量函数的分布\n"
            f"已知 $X$ 的分布，求 $Y=g(X)$ 的分布：离散型可枚举；连续型常用分布函数法\n"
            f"$$F_Y(y)=P\\{{g(X)\\leqslant y\\}},$$\n"
            f"再求导得密度；若 $g$ 严格单调可微，也可用公式\n"
            f"$$f_Y(y)=f_X(h(y))\\left|h'(y)\\right|,\\quad y=g(x),\\;x=h(y).$$\n\n"
            f"## 例题思路\n"
            f"- 先判断离散/连续，再写分布律或密度，最后用归一性或区间概率检验。\n"
            f"- 求 $P\\{{X\\geqslant 2\\}}$ 时常转化：$1-P\\{{X=0\\}}-P\\{{X=1\\}}$。\n"
            f"- 正态计算先标准化再查 $\\Phi$。\n\n"
            f"## 易错点\n"
            f"- 事件用 $P(A)$，取值用 $P\\{{X=k\\}}$，括号不要混用。\n"
            f"- 不等号按教材写 $\\geqslant/\\leqslant$。\n"
            f"- 连续型单点概率为 $0$，但区间端点写法仍要与题意一致。\n\n"
            f"## 小结\n"
            f"抓住三条线：分布函数统一定义；离散看 $\\{{p_k\\}}$，连续看 $f(x)$；函数分布用分布函数法或 dens 变换。\n"
        )

    if "随机事件与概率" in title:
        return (
            f"## 学习导入\n"
            f"本章对应教材「{title}」。从样本空间与事件运算出发，建立概率公理，"
            f"再掌握条件概率、全概率与贝叶斯，以及独立性。\n\n"
            f"## 样本空间与事件\n"
            f"样本空间 $\\Omega$ 是试验一切可能结果的集合。事件是 $\\Omega$ 的子集。"
            f"并、交、差与对立分别记为 $A\\cup B$、$A\\cap B$、$A-B$、$\\bar{{A}}$。\n\n"
            f"## 概率公理与性质\n"
            f"$$P(\\Omega)=1,\\quad P(A)\\geqslant 0,$$\n"
            f"互斥时可列可加。常用：\n"
            f"$$P(\\bar{{A}})=1-P(A),$$\n"
            f"$$P(A\\cup B)=P(A)+P(B)-P(AB).$$\n\n"
            f"## 条件概率与乘法公式\n"
            f"当 $P(A)>0$ 时，\n"
            f"$$P(B|A)=\\frac{{P(AB)}}{{P(A)}},\\quad P(AB)=P(A)P(B|A).$$\n\n"
            f"## 全概率与贝叶斯\n"
            f"若 $A_1,\\ldots,A_n$ 构成完备事件组，则\n"
            f"$$P(B)=\\sum_{{i=1}}^{{n}}P(A_i)P(B|A_i),$$\n"
            f"$$P(A_j|B)=\\frac{{P(A_j)P(B|A_j)}}{{\\sum_i P(A_i)P(B|A_i)}}.$$\n\n"
            f"## 独立性\n"
            f"$A,B$ 独立当且仅当 $P(AB)=P(A)P(B)$。注意：互斥与独立不是一回事。\n\n"
            f"## 例题思路\n"
            f"先画样本空间或树图，分清求的是 $P(A)$、$P(B|A)$ 还是 $P(A|B)$，再选公式。\n\n"
            f"## 易错点\n"
            f"- 混淆互斥与独立。\n"
            f"- 条件概率改变了样本空间，分母要用对应条件。\n\n"
            f"## 小结\n"
            f"公理 → 运算公式 → 条件/全概率/贝叶斯 → 独立性，形成完整计算链条。\n"
        )

    # 通用：把每个知识点写成可学段落，而不是同一句套话
    bullets = "\n\n".join(
        f"### {idx}. {item}\n"
        f"围绕「{item}」先写清定义与符号，再给出适用条件与一条典型计算公式；"
        f"做题时先判断题型，再代入条件检验结果是否落在合理范围（如概率在 $[0,1]$）。"
        for idx, item in enumerate(points[:8], start=1)
    )
    return (
        f"## 学习导入\n"
        f"本章对应教材「{title}」。下面按知识点展开定义、公式与做题顺序"
        f"（当前为本地教材级兜底；模型可用时「重写本章」会进一步贴合你的讲义）。\n\n"
        f"## 核心讲解\n\n{bullets}\n\n"
        f"## 典型方法\n"
        f"- 识别题型与已知条件\n"
        f"- 选择对应公式/定理并核验条件\n"
        f"- 计算后用特殊情形或取值范围检验\n\n"
        f"## 易错点\n"
        f"- 公式条件没核对就套用\n"
        f"- 只记名称不会算具体数值\n"
    )


async def generate_chapter_bundle(
    *,
    course_title: str,
    chapter_title: str,
    order_index: int = 1,
    source_excerpt: str = "",
    existing_summary: str = "",
    existing_content: str = "",
    key_points: Optional[List[str]] = None,
    textbook_snippets: Optional[List[str]] = None,
    quota_mode: Optional[str] = None,
) -> Dict[str, Any]:
    """
    DeepSeek 按章生成：独特摘要/正文/知识点；习题单独再调 DeepSeek 命题。
    textbook_snippets：RAG/关键词检索出的教材片段，用于 grounding 命题。
    """
    foci = resolve_chapter_foci(chapter_title, key_points)
    excerpt = (source_excerpt or existing_content or "")[:MAX_CHAPTER_SOURCE_CHARS]
    thin_source = is_thin_or_seed_source(excerpt) or len(excerpt) < 280
    snippets = [str(s).strip()[:1300] for s in (textbook_snippets or []) if str(s).strip()][:_GROUNDING_TOP_K]
    if not snippets and excerpt:
        snippets = pick_grounding_snippets(
            excerpt,
            chapter_title=chapter_title,
            key_points=foci,
            top_k=_GROUNDING_TOP_K,
        )

    fallback_summary = (
        f"围绕{chapter_title}，掌握{'、'.join(foci[:3])}，并能完成相关计算与应用。"
    )
    fallback_content = normalize_chapter_content_latex(
        build_rich_chapter_fallback(chapter_title, foci)
    )
    llm_warning: Optional[str] = None
    allowed_types = resolve_chapter_exercise_types(
        chapter_title, key_points=foci, course_title=course_title, snippet=excerpt
    )
    fallback_exercises = build_content_exercises_fallback(
        chapter_title,
        excerpt,
        foci,
        allowed_types=allowed_types,
    )

    summary = fallback_summary
    content = fallback_content
    points = foci[:6]
    objectives = [f"理解{f}" for f in foci[:3]]
    activities = ["精读本章定义与例题", "完成配套计算题", "整理错题本"]
    estimated_minutes = 45

    if settings.use_system_llm and settings.deepseek_api_key:
        textbook_hint = ""
        if any(k in course_title for k in ("概率", "统计", "浙江大学", "浙大")) or any(
            k in chapter_title for k in TEXTBOOK_CHAPTER_FOCI
        ):
            textbook_hint = (
                "教材背景：可按浙江大学盛骤等《概率论与数理统计》（第五版）对应章节的正式教学内容命题与讲解；"
                "即使原文摘录不足，也必须输出该章真实知识点与讲解。"
            )

        audience_band = _infer_audience_band(course_title, chapter_title=chapter_title)
        audience_rules = _audience_prompt_rules(audience_band)

        async def _ask_chapter_content(*, reinforce: bool = False) -> Dict[str, Any]:
            messages = [
                {
                    "role": "system",
                    "content": (
                        f"{_audience_system_role(audience_band)}"
                        "请为指定章节生成可直接给学生使用的教材级精讲正文（不含习题）。"
                        "必须写成完整讲解，禁止只有「学习导入+知识点条目」的提纲空壳。"
                        "所有数学公式必须使用可视化公式面板（MathLive）可渲染的 LaTeX，"
                        "且必须写在 $...$ 或 $$...$$ 中；"
                        "禁止 Unicode 伪公式、禁止裸露 ^{}/_{}、禁止 *N(0,1) 这类破损记号；"
                        "禁止在正文中写出无法渲染的 LaTeX 源码碎片。"
                        "只返回 JSON，不要 markdown 围栏。"
                    ),
                },
                {
                    "role": "user",
                    "content": json.dumps(
                        _chapter_content_prompt_payload(
                            course_title=course_title,
                            chapter_title=chapter_title,
                            order_index=order_index,
                            foci=foci,
                            excerpt=excerpt,
                            snippets=snippets,
                            thin_source=thin_source,
                            textbook_hint=textbook_hint,
                            existing_summary=existing_summary,
                            audience_band=audience_band,
                            audience_rules=audience_rules,
                            reinforce=reinforce,
                        ),
                        ensure_ascii=False,
                    ),
                },
            ]
            service = _create_course_llm(timeout=240, max_tokens=8192, temperature=0.35)
            raw, _ = await service.raw_completion(
                messages,
                temperature=0.35,
                max_tokens=8192,
                timeout_override=240,
                use_json_mode=True,
            )
            data = parse_llm_json(raw)
            if not isinstance(data, dict):
                raise ValueError("chapter bundle JSON is not an object")
            return data

        try:
            data = await _ask_chapter_content(reinforce=False)
            content_candidate = normalize_chapter_content_latex(
                str(data.get("content") or "").strip()
            )
            if is_thin_chapter_content(content_candidate):
                logger.warning(
                    "[Course Generation] chapter content too thin, retrying (%s)",
                    chapter_title,
                )
                data = await _ask_chapter_content(reinforce=True)
                content_candidate = normalize_chapter_content_latex(
                    str(data.get("content") or "").strip()
                )

            summary = str(data.get("summary") or "").strip() or fallback_summary
            if "建立基本理解，并把课程材料整理成可学习" in summary:
                summary = fallback_summary

            content = content_candidate or fallback_content
            if is_thin_chapter_content(content):
                logger.warning(
                    "[Course Generation] chapter content still thin after retry (%s); using rich fallback",
                    chapter_title,
                )
                content = fallback_content
                llm_warning = (
                    llm_warning
                    or "模型返回的精讲过短，已替换为本地教材级精讲兜底。"
                )

            summary = normalize_chapter_content_latex(summary)
            objectives_raw = (
                data.get("learning_objectives")
                if isinstance(data.get("learning_objectives"), list)
                else []
            )
            points_raw = data.get("key_points") if isinstance(data.get("key_points"), list) else []
            activities_raw = data.get("activities") if isinstance(data.get("activities"), list) else []
            points = [
                str(p).strip()
                for p in points_raw
                if str(p).strip() and str(p).strip() not in {"概念关系", "典型应用"}
            ]
            if len(points) < 3:
                points = foci[:6]
            objectives = [str(x) for x in objectives_raw if str(x).strip()][:6] or [
                f"掌握{p}" for p in points[:3]
            ]
            activities = [str(x) for x in activities_raw if str(x).strip()][:6] or [
                "精读定义与例题",
                "完成计算练习",
                "复盘错题",
            ]
            estimated_minutes = int(data.get("estimated_minutes") or 45)
        except Exception as exc:
            err_text = str(exc)
            if "Insufficient Balance" in err_text or "402" in err_text:
                llm_warning = (
                    "DeepSeek 账户余额不足（HTTP 402），本章精讲已写入本地教材级兜底。"
                    "请充值后再点「重写本章」以生成个性化精讲与练习。"
                )
            else:
                llm_warning = f"精讲模型调用失败，已使用本地教材级兜底：{err_text[:180]}"
            logger.warning("[Course Generation] chapter content failed (%s): %s", chapter_title, exc)

    summary = normalize_chapter_content_latex(summary)
    content = normalize_chapter_content_latex(content)

    # 习题：专用 DeepSeek 按题型出题（与正文拆开，避免 JSON 截断）
    chapter_draft = {
        "title": chapter_title,
        "summary": summary,
        "content": content,
        "learning_objectives": objectives,
        "key_points": points[:8],
        "activities": activities,
        "estimated_minutes": estimated_minutes,
        "order_index": order_index,
        "generation_warning": llm_warning,
    }
    try:
        exercises = await generate_chapter_exercises(
            course_title=course_title,
            chapter_title=chapter_title,
            chapter_summary=summary,
            key_points=points,
            source_excerpt=excerpt,
            chapter_content=content,
            textbook_snippets=snippets or textbook_snippets,
            quota_mode=quota_mode,
        )
    except ExerciseQuotaInsufficientError as exc:
        # 把已生成的精讲挂到异常上，避免路由因 422 整段丢弃
        if not exc.chapter_draft:
            exc.chapter_draft = chapter_draft
        raise
    except Exception as exc:
        logger.warning("[Course Generation] chapter exercises via DeepSeek failed (%s): %s", chapter_title, exc)
        if resolve_exercise_quota_mode(quota_mode) == "strict":
            raise ExerciseQuotaInsufficientError(
                EXERCISE_QUOTA_FAIL_MESSAGE,
                chapter_draft=chapter_draft,
            ) from exc
        exercises = fallback_exercises

    return {
        **chapter_draft,
        "exercises": exercises or fallback_exercises,
        "generation_warning": llm_warning,
    }


async def _generate_exercises_for_type_difficulty(
    *,
    service: Any,
    item_type: str,
    difficulty: int,
    count: int,
    course_title: str,
    chapter_title: str,
    chapter_summary: str,
    key_points: Optional[List[str]],
    snippets: List[str],
    context_block: str,
    audience_band: str,
    previous_stems: Sequence[str],
    repair_note: str = "",
) -> List[Dict[str, Any]]:
    """DeepSeek：按单个难度档，依据知识点+教材出题（新命题规范：每型 3+4+3）。"""
    from pathlib import Path

    audience_rules = _audience_prompt_rules(audience_band)
    subject_rules = _subject_exercise_rules(chapter_title, key_points)
    label = DIFFICULTY_LABELS_ZH.get(difficulty, str(difficulty))
    type_label = ITEM_TYPE_LABELS_ZH.get(item_type, item_type)
    points = [str(p).strip() for p in (key_points or []) if str(p).strip()][:8]

    type_extra = ""
    if item_type == "short_answer":
        type_extra = "简答题/计算题禁止使用 ______ / 填空形式；需要填空的题不要出在本轮。"
    elif item_type == "fill_blank":
        type_extra = "填空题题干必须含 ______，让学生填写具体结果。"
    elif item_type == "drawing":
        type_extra = "必须明确要求画图/标注，禁止出纯计算填空。"
    elif item_type == "mcq":
        type_extra = "单选题四选一，仅 1 个正确；选项为具体数值或短结论。"
    elif item_type == "mcq_multi":
        type_extra = "多选题至少 2 个正确。"
    elif item_type == "true_false":
        type_extra = "判断题 options 仅为「正确」「错误」。"

    subject_rule_block = "\n".join(
        [
            "## 学科/学段规则",
            *[f"- {r}" for r in audience_rules],
            *[f"- {r}" for r in subject_rules],
            *[f"- {r}" for r in _gold_content_rules(points)],
        ]
    )
    classic_templates_block = _classic_templates_block(
        chapter_title,
        key_points,
        item_type=item_type,
        difficulty=difficulty,
    )
    meta_json = json.dumps(
        {
            "course_title": course_title,
            "chapter_title": chapter_title,
            "chapter_summary": (chapter_summary or "")[:800],
            "knowledge_points": points,
            "audience_band": audience_band,
            "item_type": item_type,
            "item_type_label": type_label,
            "difficulty": difficulty,
            "difficulty_label": label,
            "count": count,
            "quota_per_type": {
                DIFFICULTY_LABELS_ZH[DIFFICULTY_BASIC]: EXERCISES_BY_DIFFICULTY[DIFFICULTY_BASIC],
                DIFFICULTY_LABELS_ZH[DIFFICULTY_INTERMEDIATE]: EXERCISES_BY_DIFFICULTY[DIFFICULTY_INTERMEDIATE],
                DIFFICULTY_LABELS_ZH[DIFFICULTY_CHALLENGE]: EXERCISES_BY_DIFFICULTY[DIFFICULTY_CHALLENGE],
            },
        },
        ensure_ascii=False,
        indent=2,
    )
    chapter_parts = [s for s in snippets[:8] if str(s).strip()]
    if context_block and context_block.strip():
        chapter_parts.append(context_block.strip()[:3200])
    chapter_text = "\n\n---\n\n".join(chapter_parts)[:MAX_CHAPTER_SOURCE_CHARS] or chapter_title
    stems = [str(s).strip() for s in previous_stems if str(s).strip()][:16]
    already_block = "\n".join(f"- {s[:180]}" for s in stems) if stems else "- （无）"
    repair_block = f"\n上一轮修复说明：{repair_note}\n" if repair_note else ""
    type_extra_block = f"\n题型补充：{type_extra}\n" if type_extra else ""

    templates_dir = Path(__file__).resolve().parents[1] / "prompts" / "templates" / "course_exercises"
    system_tpl = (templates_dir / "generate_type_difficulty.system.md").read_text(encoding="utf-8")
    user_tpl = (templates_dir / "generate_type_difficulty.user.md").read_text(encoding="utf-8")
    user_content = user_tpl.format(
        subject_rule_block=subject_rule_block,
        item_type_label=type_label,
        item_type=item_type,
        difficulty_label=label,
        difficulty=difficulty,
        count=count,
        already_generated_stems_block=already_block,
        classic_templates_block=classic_templates_block,
        type_extra_block=type_extra_block,
        repair_note_block=repair_block,
        meta_json=meta_json,
        chapter_text=chapter_text,
    )

    messages = [
        {"role": "system", "content": system_tpl.strip()},
        {"role": "user", "content": user_content},
    ]

    raw, _ = await service.raw_completion(
        messages,
        temperature=0.4 if not repair_note else 0.55,
        max_tokens=4096,
        timeout_override=120,
        use_json_mode=True,
    )
    data = parse_llm_json(raw)
    if isinstance(data, dict) and data.get("insufficient_grounding"):
        logger.info(
            "[Course Generation] insufficient_grounding %s/%s/d%s: %s",
            chapter_title,
            item_type,
            difficulty,
            str(data.get("grounding_note") or "")[:200],
        )
    exercises = data.get("exercises") if isinstance(data, dict) else None
    if not isinstance(exercises, list):
        exercises = data if isinstance(data, list) else []
    out: List[Dict[str, Any]] = []
    for ex in exercises:
        if not isinstance(ex, dict):
            continue
        item = dict(ex)
        item["item_type"] = item_type
        item["difficulty"] = difficulty
        if _is_placeholder_filler_stem(str(item.get("stem") or "")):
            continue
        out.append(item)
    return out[:count]


async def _generate_exercises_for_one_type(
    *,
    service: Any,
    item_type: str,
    course_title: str,
    chapter_title: str,
    chapter_summary: str,
    key_points: Optional[List[str]],
    snippets: List[str],
    context_block: str,
    audience_band: str,
    repair_note: str = "",
) -> List[Dict[str, Any]]:
    """DeepSeek 单题型：按基础→进阶→挑战分档命题（每档 3/4/3），难度逐步升级。"""
    collected: List[Dict[str, Any]] = []
    previous_stems: List[str] = []
    for difficulty in DIFFICULTY_LEVELS:
        note = repair_note
        for attempt in range(2):
            try:
                batch = await _generate_exercises_for_type_difficulty(
                    service=service,
                    item_type=item_type,
                    difficulty=difficulty,
                    count=exercises_for_difficulty(difficulty),
                    course_title=course_title,
                    chapter_title=chapter_title,
                    chapter_summary=chapter_summary,
                    key_points=key_points,
                    snippets=snippets,
                    context_block=context_block,
                    audience_band=audience_band,
                    previous_stems=previous_stems,
                    repair_note=note,
                )
                kept = [ex for ex in batch if str(ex.get("stem") or "").strip() and not _is_meta_exercise(ex)]
                if len(kept) >= exercises_for_difficulty(difficulty):
                    for ex in kept[:exercises_for_difficulty(difficulty)]:
                        ex["difficulty"] = difficulty
                        collected.append(ex)
                        previous_stems.append(str(ex.get("stem") or ""))
                    break
                if kept and attempt == 1:
                    for ex in kept:
                        ex["difficulty"] = difficulty
                        collected.append(ex)
                        previous_stems.append(str(ex.get("stem") or ""))
                    break
                note = (
                    f"上一轮 {DIFFICULTY_LABELS_ZH[difficulty]} 题不合格或数量不足。"
                    "请严格依据知识点与教材重出具体题，禁止空壳/同构题。"
                )
            except Exception as exc:
                logger.warning(
                    "[Course Generation] DeepSeek %s/%s/d%s attempt %s failed: %s",
                    chapter_title,
                    item_type,
                    difficulty,
                    attempt + 1,
                    exc,
                )
                note = "上次生成失败，请严格输出 JSON，并紧扣教材与知识点。"
    return collected


async def _judge_chapter_exercises(
    *,
    service: Any,
    course_title: str,
    chapter_title: str,
    exercises: List[Dict[str, Any]],
    allowed_types: Sequence[str],
    normalize_report: Dict[str, Any],
) -> Dict[str, Any]:
    """Judge Prompt：对配额与占位假题做第二重校验。"""
    from pathlib import Path

    templates_dir = Path(__file__).resolve().parents[1] / "prompts" / "templates" / "course_exercises"
    system_tpl = (templates_dir / "judge_quota.system.md").read_text(encoding="utf-8")
    user_tpl = (templates_dir / "judge_quota.user.md").read_text(encoding="utf-8")
    slim = []
    for ex in exercises[:MAX_EXERCISES_PER_CHAPTER]:
        slim.append(
            {
                "item_type": ex.get("item_type"),
                "difficulty": ex.get("difficulty"),
                "stem": str(ex.get("stem") or "")[:220],
                "answer_key": str(ex.get("answer_key") or "")[:120],
            }
        )
    user_content = user_tpl.format(
        chapter_title=chapter_title,
        course_title=course_title,
        allowed_types_json=json.dumps(list(allowed_types), ensure_ascii=False),
        basic_quota=EXERCISES_BY_DIFFICULTY[DIFFICULTY_BASIC],
        intermediate_quota=EXERCISES_BY_DIFFICULTY[DIFFICULTY_INTERMEDIATE],
        challenge_quota=EXERCISES_BY_DIFFICULTY[DIFFICULTY_CHALLENGE],
        normalize_missing_json=json.dumps(normalize_report.get("missing") or [], ensure_ascii=False),
        exercises_json=json.dumps(slim, ensure_ascii=False),
    )
    try:
        raw, _ = await service.raw_completion(
            [
                {"role": "system", "content": system_tpl.strip()},
                {"role": "user", "content": user_content},
            ],
            temperature=0.1,
            max_tokens=2048,
            timeout_override=90,
            use_json_mode=True,
        )
        data = parse_llm_json(raw)
        if not isinstance(data, dict):
            raise ValueError("judge response is not an object")
        is_valid = bool(data.get("is_valid"))
        # 若发现占位题干，强制失败
        placeholders = data.get("placeholder_stems") if isinstance(data.get("placeholder_stems"), list) else []
        if placeholders:
            is_valid = False
        return {
            "is_valid": is_valid,
            "missing": data.get("missing") if isinstance(data.get("missing"), list) else [],
            "reasons": data.get("reasons") if isinstance(data.get("reasons"), list) else [],
            "placeholder_stems": placeholders,
        }
    except Exception as exc:
        logger.warning("[Course Exercises] Judge failed for %s: %s", chapter_title, exc)
        # Judge 不可用时回退到规则侧报告，避免误把残缺当成功
        return {
            "is_valid": bool(normalize_report.get("is_valid")),
            "missing": normalize_report.get("missing") or [],
            "reasons": [f"Judge 调用失败，回退规则校验：{exc}"],
            "placeholder_stems": [],
        }


async def generate_chapter_exercises(
    *,
    course_title: str,
    chapter_title: str,
    chapter_summary: str = "",
    key_points: Optional[List[str]] = None,
    source_excerpt: str = "",
    chapter_content: str = "",
    textbook_snippets: Optional[List[str]] = None,
    quota_mode: Optional[str] = None,
) -> List[Dict[str, Any]]:
    """DeepSeek 按题型分档命题；归一化+Judge 双重校验；失败最多重试 2 次。

    strict：配额不达标且重试耗尽 → 抛出 ExerciseQuotaInsufficientError（禁止残缺当成功）。
    loose：返回已有有效题，不强制补齐。
    """
    mode = resolve_exercise_quota_mode(quota_mode)
    allowed_types = resolve_chapter_exercise_types(
        chapter_title,
        key_points=key_points,
        course_title=course_title,
        snippet=source_excerpt or chapter_content or "",
    )
    fallback = build_content_exercises_fallback(
        chapter_title,
        source_excerpt or chapter_content,
        key_points,
        allowed_types=allowed_types,
    )
    if not settings.use_system_llm or not settings.deepseek_api_key:
        logger.warning(
            "[Course Generation] DeepSeek unavailable, using fallback bank for %s",
            chapter_title,
        )
        report = normalize_exercises_with_quota(
            _reassign_difficulties_by_hardness(
                fallback, allowed_types=allowed_types, chapter_title=chapter_title
            ),
            chapter_title=chapter_title,
            snippet=source_excerpt or chapter_content or "",
            key_points=key_points,
            allowed_types=allowed_types,
            course_title=course_title,
        )
        if mode == "strict" and not report.is_valid:
            raise ExerciseQuotaInsufficientError(
                EXERCISE_QUOTA_FAIL_MESSAGE,
                missing=[m.to_dict() for m in report.missing],
                report=report.to_report(),
                exercises=report.exercises,
            )
        return sort_exercises_by_type(report.exercises)

    context_block = (source_excerpt or chapter_content or chapter_summary or chapter_title)[
        :MAX_CHAPTER_SOURCE_CHARS
    ]
    snippets = [str(s).strip()[:1300] for s in (textbook_snippets or []) if str(s).strip()][:_GROUNDING_TOP_K]
    if not snippets and context_block:
        snippets = pick_grounding_snippets(
            context_block,
            chapter_title=chapter_title,
            key_points=key_points,
            top_k=_GROUNDING_TOP_K,
        )
    snippets = [s for s in snippets if not _looks_like_toc_dump(s)]
    if snippets:
        grounded = "\n\n".join(snippets)
        context_block = f"{grounded}\n\n{context_block}"[:MAX_CHAPTER_SOURCE_CHARS]
    grounding_for_normalize = "\n".join(snippets) if snippets else (
        context_block if not _looks_like_toc_dump(context_block) else chapter_title
    )
    # 依据 grounding 长度动态收缩题型，减少严格模式空跑
    g_stats = grounding_text_stats(snippets, grounding_for_normalize)
    allowed_types = adapt_exercise_types_for_grounding(
        allowed_types,
        grounding_text=grounding_for_normalize,
        key_points=key_points,
        chapter_title=chapter_title,
    )
    logger.info(
        "[Course Generation] grounding stats for %s: %s; types=%s",
        chapter_title,
        g_stats,
        allowed_types,
    )
    fallback = build_content_exercises_fallback(
        chapter_title,
        source_excerpt or chapter_content,
        key_points,
        allowed_types=allowed_types,
    )
    audience_band = _infer_audience_band(course_title, chapter_title=chapter_title)
    service = _create_course_llm(timeout=120, max_tokens=4096, temperature=0.45)
    semaphore = asyncio.Semaphore(min(3, max(1, len(allowed_types))))

    async def _one_type(item_type: str, *, repair_note: str = "") -> List[Dict[str, Any]]:
        async with semaphore:
            try:
                raw_items = await _generate_exercises_for_one_type(
                    service=service,
                    item_type=item_type,
                    course_title=course_title,
                    chapter_title=chapter_title,
                    chapter_summary=chapter_summary,
                    key_points=key_points,
                    snippets=snippets,
                    context_block=context_block,
                    audience_band=audience_band,
                    repair_note=repair_note,
                )
                prepared: List[Dict[str, Any]] = []
                for ex in raw_items:
                    item = dict(ex)
                    item["item_type"] = item_type
                    item = _coerce_exercise_item_type(item)
                    if str(item.get("item_type")) != item_type:
                        continue
                    if _is_placeholder_filler_stem(str(item.get("stem") or "")):
                        continue
                    item["difficulty"] = _clamp_exercise_difficulty(
                        item.get("difficulty"), DIFFICULTY_BASIC
                    )
                    prepared.append(item)
                prepared = _dedupe_by_solution_pattern(prepared, max_per_pattern=2)
                prepared = _dedupe_by_scenario(prepared, max_per_scenario=1)
                prepared = _dedupe_by_story_trope(prepared)
                filtered: List[Dict[str, Any]] = []
                for ex in prepared:
                    stem = str(ex.get("stem") or "")
                    diff = _clamp_exercise_difficulty(ex.get("difficulty"), DIFFICULTY_BASIC)
                    if _stem_overlaps_textbook_example(stem, snippets):
                        continue
                    if diff >= DIFFICULTY_INTERMEDIATE and _is_shallow_single_multiply_story(stem):
                        continue
                    filtered.append(ex)
                prepared = filtered
                type_report = normalize_exercises_with_quota(
                    prepared,
                    chapter_title=chapter_title,
                    snippet=grounding_for_normalize,
                    key_points=key_points,
                    allowed_types=[item_type],
                    course_title=course_title,
                    enforce_min_types=False,
                )
                normalized = [
                    x for x in type_report.exercises if str(x.get("item_type")) == item_type
                ][:EXERCISES_PER_TYPE]
                logger.info(
                    "[Course Generation] DeepSeek %s/%s: %s items (valid=%s)",
                    chapter_title,
                    item_type,
                    len(normalized),
                    type_report.is_valid,
                )
                return normalized
            except Exception as exc:
                logger.warning(
                    "[Course Generation] DeepSeek %s/%s failed: %s",
                    chapter_title,
                    item_type,
                    exc,
                )
                return []

    last_report: Optional[ExerciseNormalizeResult] = None
    last_judge: Dict[str, Any] = {}
    max_attempts = 1 + EXERCISE_GENERATION_MAX_RETRIES
    for attempt in range(max_attempts):
        repair = ""
        if attempt > 0 and last_report is not None:
            miss_txt = "; ".join(
                f"{m.item_type}/{m.difficulty_label} 缺{m.need - m.have}"
                for m in last_report.missing
            ) or "配额不足"
            repair = (
                f"上一轮校验未通过（第{attempt}次重试）。缺失：{miss_txt}。"
                "禁止占位符硬凑；请按基础3/进阶4/挑战3 补足真实可作答题。"
            )
            if last_judge.get("reasons"):
                repair += " Judge：" + "；".join(str(r) for r in last_judge["reasons"][:4])

        type_results = await asyncio.gather(*[_one_type(t, repair_note=repair) for t in allowed_types])
        merged: List[Dict[str, Any]] = []
        for part in type_results:
            merged.extend(part)

        merged = _dedupe_by_scenario(merged, max_per_scenario=1)
        merged = _dedupe_by_solution_pattern(merged, max_per_pattern=2)
        merged = _dedupe_by_story_trope(merged)
        merged = [
            ex
            for ex in merged
            if not _is_placeholder_filler_stem(str(ex.get("stem") or ""))
            and not _stem_overlaps_textbook_example(str(ex.get("stem") or ""), snippets)
            and not (
                _clamp_exercise_difficulty(ex.get("difficulty"), DIFFICULTY_BASIC) >= DIFFICULTY_INTERMEDIATE
                and _is_shallow_single_multiply_story(str(ex.get("stem") or ""))
            )
        ]
        report = normalize_exercises_with_quota(
            merged,
            chapter_title=chapter_title,
            snippet=grounding_for_normalize,
            key_points=key_points,
            allowed_types=allowed_types,
            course_title=course_title,
        )
        last_report = report
        judge = await _judge_chapter_exercises(
            service=service,
            course_title=course_title,
            chapter_title=chapter_title,
            exercises=report.exercises,
            allowed_types=allowed_types,
            normalize_report=report.to_report(),
        )
        last_judge = judge
        passed = bool(report.is_valid) and bool(judge.get("is_valid"))
        logger.info(
            "[Course Generation] %s attempt %s/%s normalize_valid=%s judge_valid=%s total=%s missing=%s",
            chapter_title,
            attempt + 1,
            max_attempts,
            report.is_valid,
            judge.get("is_valid"),
            len(report.exercises),
            len(report.missing),
        )
        if passed:
            return sort_exercises_by_type(report.exercises)

    assert last_report is not None
    if mode == "loose":
        logger.warning(
            "[Course Generation] %s quota shortfall kept in loose mode: %s",
            chapter_title,
            last_report.to_report().get("missing"),
        )
        return sort_exercises_by_type(last_report.exercises)

    raise ExerciseQuotaInsufficientError(
        EXERCISE_QUOTA_FAIL_MESSAGE,
        missing=[m.to_dict() for m in last_report.missing],
        report={
            **last_report.to_report(),
            "judge": last_judge,
            "quota_mode": mode,
            "grounding": grounding_text_stats(snippets, grounding_for_normalize),
        },
        exercises=sort_exercises_by_type(last_report.exercises),
    )


async def _enrich_layout_exercises(
    layout: Dict[str, Any],
    *,
    course_title: str,
    source_text: str,
) -> Dict[str, Any]:
    chapters = layout.get("chapters")
    if not isinstance(chapters, list) or not chapters:
        return layout

    thin_source = is_thin_or_seed_source(source_text)
    semaphore = asyncio.Semaphore(EXERCISE_ENRICH_CONCURRENCY)

    async def enrich_one(chapter: Dict[str, Any]) -> Dict[str, Any]:
        async with semaphore:
            chapter_title = str(chapter.get("title") or "")
            excerpt = excerpt_for_chapter(source_text, chapter_title)
            # 固定套话 / 空标签 / 题少 → 整章重写（正文+习题）
            summary = str(chapter.get("summary") or "")
            points = chapter.get("key_points") if isinstance(chapter.get("key_points"), list) else []
            snippets = pick_grounding_snippets(
                source_text,
                chapter_title=chapter_title or "本章",
                key_points=points,
                top_k=_GROUNDING_TOP_K,
            )
            needs_rewrite = (
                thin_source
                or "建立基本理解，并把课程材料整理成可学习" in summary
                or set(str(p) for p in points) <= {"概念关系", "典型应用"}
                or len(chapter.get("exercises") or []) < MIN_EXERCISES_PER_CHAPTER
                or any(_is_meta_exercise(ex) for ex in (chapter.get("exercises") or []) if isinstance(ex, dict))
            )
            if needs_rewrite:
                bundle = await generate_chapter_bundle(
                    course_title=course_title,
                    chapter_title=chapter_title or "本章",
                    order_index=int(chapter.get("order_index") or 1),
                    source_excerpt=excerpt,
                    existing_summary=summary,
                    existing_content=str(chapter.get("content") or ""),
                    key_points=points,
                    textbook_snippets=snippets,
                    # 建课富集用宽松：避免整课导入因单章配额失败；教师重写走配置/strict
                    quota_mode="loose",
                )
                chapter.update({k: v for k, v in bundle.items() if k != "title"})
                return chapter

            exercises = await generate_chapter_exercises(
                course_title=course_title,
                chapter_title=chapter_title or "本章",
                chapter_summary=summary,
                key_points=points,
                source_excerpt=excerpt,
                chapter_content=str(chapter.get("content") or ""),
                textbook_snippets=snippets,
                quota_mode="loose",
            )
            chapter["exercises"] = exercises
            return chapter

    layout["chapters"] = list(await asyncio.gather(*[enrich_one(ch) for ch in chapters if isinstance(ch, dict)]))
    return layout


async def generate_course_layout(title: str, description: Optional[str], text: str) -> Dict[str, Any]:
    if not settings.use_system_llm or not settings.deepseek_api_key:
        return fallback_course_layout(title, description, text)

    source_excerpt = text[:MAX_SOURCE_CHARS]
    messages = [
        {
            "role": "system",
            "content": (
                "你是一位课程设计专家。请把教师上传的课程材料整理成正式的学生端学习模板。"
                "章节正文要像教材精讲，不要水词。只返回 JSON，不要输出 markdown 围栏。"
            ),
        },
        {
            "role": "user",
            "content": json.dumps(
                {
                    "course_title": title,
                    "course_description": description or "",
                    "source_excerpt": source_excerpt,
                    "required_schema": {
                        "summary": "课程总览",
                        "target_audience": "学生画像",
                        "template_version": "practice-v2",
                        "chapters": [
                            {
                                "code": "ch1",
                                "title": "章节标题（尽量保留原书目录名）",
                                "summary": "章节摘要",
                                "content": "Markdown 正文：学习导入、核心定义/定理、例题思路、易错点、小结",
                                "learning_objectives": ["目标1", "目标2", "目标3"],
                                "key_points": ["知识点1", "知识点2", "知识点3"],
                                "activities": ["学习活动1", "学习活动2"],
                                "estimated_minutes": 40,
                                "order_index": 1,
                                "exercises": [],
                            }
                        ],
                    },
                    "rules": [
                        "章节严格按材料目录顺序，优先识别“第X章”标题",
                        "content 必须是教材级精讲（含定义、公式、例题思路），禁止空洞提纲套话",
                        "content 建议每章 2000 字以上，公式使用 $...$ / $$...$$",
                        "key_points 写真实知识点名称（定义/定理/公式名）",
                        "exercises 可先留空数组，后续会单独命题",
                        "学生端不应出现原文件下载信息",
                        "至少生成与目录对应的章节（建议 4-8 章，最多 10 章）",
                    ],
                },
                ensure_ascii=False,
            ),
        },
    ]

    try:
        service = _create_course_llm(timeout=180, max_tokens=8192, temperature=0.25)
        raw, _ = await service.raw_completion(
            messages,
            temperature=0.25,
            max_tokens=8192,
            timeout_override=180,
            use_json_mode=True,
        )
        data = parse_llm_json(raw)
        layout = normalize_course_layout(data, title, description, text)
        layout = await _enrich_layout_exercises(layout, course_title=title, source_text=text)
        layout["generation_source"] = "deepseek"
        # Re-normalize after enrichment to enforce counts/types
        return normalize_course_layout(layout, title, description, text)
    except Exception as exc:
        logger.warning("[Course Generation] DeepSeek generation failed, using fallback: %s", exc)
        return fallback_course_layout(title, description, text)

/**
 * 章节精讲展示：把旧稿整理为公式面板（MathLive）可渲染的 $...$ / $$...$$。
 */

import { restoreMarkdownSpacing } from "@/lib/plainMath"

/** ASCII 粗体占位，避免私用区字符在 UI 里漏成方框 */
export const STRONG_OPEN = "[[B]]"
export const STRONG_CLOSE = "[[/B]]"

const UNICODE_TO_LATEX: Array<[string, string]> = [
  ["≤", "\\leqslant "],
  ["≥", "\\geqslant "],
  ["⩽", "\\leqslant "],
  ["⩾", "\\geqslant "],
  ["≠", "\\ne "],
  ["≈", "\\approx "],
  ["≡", "\\equiv "],
  ["∞", "\\infty "],
  ["∈", "\\in "],
  ["∉", "\\notin "],
  ["⊂", "\\subset "],
  ["⊆", "\\subseteq "],
  ["∪", "\\cup "],
  ["∩", "\\cap "],
  ["∅", "\\emptyset "],
  ["∀", "\\forall "],
  ["∃", "\\exists "],
  ["→", "\\to "],
  ["⇒", "\\Rightarrow "],
  ["⇔", "\\Leftrightarrow "],
  ["±", "\\pm "],
  ["×", "\\times "],
  ["÷", "\\div "],
  ["·", "\\cdot "],
  ["√", "\\sqrt "],
  ["∑", "\\sum "],
  ["∏", "\\prod "],
  ["∫", "\\int "],
  ["α", "\\alpha "],
  ["β", "\\beta "],
  ["γ", "\\gamma "],
  ["δ", "\\delta "],
  ["ε", "\\varepsilon "],
  ["θ", "\\theta "],
  ["λ", "\\lambda "],
  ["μ", "\\mu "],
  ["ξ", "\\xi "],
  ["π", "\\pi "],
  ["ρ", "\\rho "],
  ["σ", "\\sigma "],
  ["τ", "\\tau "],
  ["φ", "\\varphi "],
  ["ω", "\\omega "],
  ["Δ", "\\Delta "],
  ["Ω", "\\Omega "],
  ["Π", "\\Pi "],
  ["∼", "\\sim "],
]

const SUP_MAP: Record<string, string> = {
  "⁰": "0",
  "¹": "1",
  "²": "2",
  "³": "3",
  "⁴": "4",
  "⁵": "5",
  "⁶": "6",
  "⁷": "7",
  "⁸": "8",
  "⁹": "9",
  "⁺": "+",
  "⁻": "-",
  "ⁿ": "n",
  "ⁱ": "i",
}

const SUB_MAP: Record<string, string> = {
  "₀": "0",
  "₁": "1",
  "₂": "2",
  "₃": "3",
  "₄": "4",
  "₅": "5",
  "₆": "6",
  "₇": "7",
  "₈": "8",
  "₉": "9",
  "₊": "+",
  "₋": "-",
  "ₐ": "a",
  "ₑ": "e",
  "ᵢ": "i",
  "ₒ": "o",
  "ᵤ": "u",
  "ₙ": "n",
  "ₘ": "m",
  "ⱼ": "j",
  "ₓ": "x",
}

const BINOM_RE =
  /(?<![A-Za-z\\])C_(?:\{([A-Za-z0-9]+)\}|([A-Za-z0-9]+))\^(?:\{([A-Za-z0-9]+)\}|([A-Za-z0-9]))(?=(?:[pqe(,]|[^A-Za-z0-9]|$))/g

function mapRun(input: string, table: Record<string, string>): string {
  return [...input].map((ch) => table[ch] ?? ch).join("")
}

/** 修复 LLM/旧稿常见破损 LaTeX，避免 MathLive 粉红报错露源码 */
export function repairLatexForMathLive(body: string): string {
  let out = (body || "").trim()
  if (!out) return ""

  // 错误转义 / 伪命令
  out = out.replace(/\\=/g, "=")
  // \$ 在字母前多半是想开数学；在比较符前多半是坏掉的 \}
  out = out.replace(/\\\$(?=[A-Za-z\\])/g, "")
  out = out.replace(/\\?\$(?=\s*[>≥<≤=!])/g, "")
  out = out.replace(/\\\$/g, "")
  // 勿碰 \, \; \! \: 等间距命令
  out = out.replace(/\\(?=[\s。；]|$)/g, "")

  // MathLive 无 \dots 别名（仅 \ldots/\cdots），统一替换
  out = out.replace(/[\\＼]text\s*\{\s*dots\s*\}/gi, "\\ldots")
  out = out.replace(/[\\＼]mathrm\s*\{\s*dots\s*\}/gi, "\\ldots")
  out = out.replace(/[\\＼]dots[a-z]*/gi, "\\ldots")

  // min/max 残缺：min X, Y / \min X,Y
  out = out.replace(/\\?min\s*\(?\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)?/gi, "\\min($1,$2)")
  out = out.replace(/\\?max\s*\(?\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)?/gi, "\\max($1,$2)")
  out = out.replace(/\\?min\s*,\s*([A-Za-z])/gi, "\\min($1)")
  out = out.replace(/\\?max\s*,\s*([A-Za-z])/gi, "\\max($1)")

  // PY \leq y → P\{Y \leqslant y\}（教材斜体不等号）
  out = out.replace(
    /\bP\s*([XY])\s*(\\leqslant|\\geqslant|\\leq|\\geq|\\neq|\\le|\\ge|≤|≥|⩽|⩾|≠|<|>|=)\s*([A-Za-z0-9]+)/g,
    (_m, v: string, op: string, rhs: string) => {
      const norm =
        op === "\\leqslant" || op === "\\leq" || op === "\\le" || op === "≤" || op === "⩽"
          ? "\\leqslant"
          : op === "\\geqslant" || op === "\\geq" || op === "\\ge" || op === "≥" || op === "⩾"
            ? "\\geqslant"
            : op === "≠" || op === "\\neq"
              ? "\\ne"
              : op
      return `P\\{${v} ${norm} ${rhs}\\}`
    },
  )

  // F(+ \infty , y) → F(+\infty, y)
  out = out.replace(/\+\s*\\infty/g, "+\\infty")
  out = out.replace(/\+\s*∞/g, "+\\infty")
  out = out.replace(/\s+,/g, ",")
  out = out.replace(/,\s+/g, ", ")

  // 条件概率常见错写：分子多乘了 P{Y=...}、分母空
  out = out.replace(
    /\\frac\{P\\\{(X\s*=\s*[^}]+),\s*(Y\s*=\s*[^}]+)\\\}\s*P\\\{Y\s*=\s*([^}]+)\\\}\}(?:\{\s*\}|\\square|□)?/g,
    "\\frac{P\\{$1, $2\\}}{P\\{Y=$3\\}}",
  )
  out = out.replace(/\\frac\{([^{}]+)\}\{\s*\}/g, "$1")

  // 修复已被误伤的 P\{X\} > z, Y > z\} → P\{X > z, Y > z\}
  out = out.replace(
    /P\\\{([XY])\}\s*(>|<|\\leqslant|\\geqslant|\\le|\\ge|≤|≥)\s*([^,，]+)\s*,\s*([XY])\s*(?:>|<|\\leqslant|\\geqslant|\\le|\\ge|≤|≥)\s*([^}]+)\}/g,
    "P\\{$1 $2 $3, $4 $2 $5\\}",
  )

  // 剥掉误入公式的粗体占位
  out = out.replace(/\[\[B\]\]/g, "")
  out = out.replace(/\[\[\/B\]\]/g, "")

  // D = (x,y): ... → D = \{(x,y): ...\}
  out = out.replace(
    /\bD\s*=\s*\(\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)\s*[:|：]\s*(.+)$/g,
    (_m, x: string, y: string, cond: string) =>
      `D=\\{(${x},${y}): ${cond.replace(/\\\$+$/g, "").replace(/\$+$/g, "").trim()}\\}`,
  )

  // 单字母下标 F_Y → F_{Y}；L_1 → L_{1}
  out = out.replace(/([A-Za-z])_([A-Za-z0-9])(?![A-Za-z0-9{])/g, "$1_{$2}")

  for (const [src, dst] of UNICODE_TO_LATEX) {
    out = out.split(src).join(dst)
  }

  // 教材：\\geqslant / \\leqslant
  out = out.replace(/\\geq(?!slant)\b/g, "\\geqslant ")
  out = out.replace(/\\leq(?!slant)\b/g, "\\leqslant ")
  out = out.replace(/\\ge\b/g, "\\geqslant ")
  out = out.replace(/\\le\b/g, "\\leqslant ")
  // 连乘用 \\cdots
  out = out.replace(/\)\s*\\ldots\s*\(/g, ")\\cdots(")
  out = out.replace(/(\\cdot)\s*\\ldots\s*(\\cdot)/g, "$1\\cdots$2")

  out = out.replace(/[ \t]{2,}/g, " ").trim()
  out = out.replace(/\\+$/g, "").trim()
  return out
}

function latexBody(body: string): string {
  let out = repairLatexForMathLive(body)
  out = out.replace(/[Σ∑]\s*([a-zA-Z](?:_[a-zA-Z0-9]+)?)/g, "\\sum $1")
  for (const [src, dst] of UNICODE_TO_LATEX) {
    out = out.split(src).join(dst)
  }
  out = out.replace(/~/g, "\\sim ")
  out = out.replace(/[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻ⁿⁱ]+/g, (m) => `^{${mapRun(m, SUP_MAP)}}`)
  out = out.replace(/[₀₁₂₃₄₅₆₇₈₉₊₋ₐₑᵢₒᵤₙₘⱼₓ]+/g, (m) => `_{${mapRun(m, SUB_MAP)}}`)
  out = out.replace(BINOM_RE, (_m, n1: string, n2: string, k1: string, k2: string) => {
    const n = n1 || n2 || ""
    const k = k1 || k2 || ""
    return `\\binom{${n}}{${k}}`
  })
  out = out.replace(/(?<!\\)P\{([^{}]+)\}/g, "P\\{$1\\}")
  out = out.replace(
    /P\(\s*(X\s*(?:=|\\leqslant|\\geqslant|\\leq|\\geq|\\le|\\ge|≤|≥|<|>)\s*[^)]+)\s*\)/g,
    (_m, inner: string) => {
      let s = inner.trim().replace(/\s+/g, " ")
      s = s.replace(/\\geq(?!slant)\b/g, "\\geqslant").replace(/\\leq(?!slant)\b/g, "\\leqslant")
      s = s.replace(/\\ge\b/g, "\\geqslant").replace(/\\le\b/g, "\\leqslant")
      s = s.replace(/≥|⩾/g, "\\geqslant").replace(/≤|⩽/g, "\\leqslant")
      return `P\\{${s}\\}`
    },
  )
  out = out.replace(/P\\\{([^{}]+)\\\}/g, (_m, inner: string) => {
    let s = inner
    s = s.replace(/\\geq(?!slant)\b/g, "\\geqslant").replace(/\\leq(?!slant)\b/g, "\\leqslant")
    s = s.replace(/\\ge\b/g, "\\geqslant").replace(/\\le\b/g, "\\leqslant")
    s = s.replace(/≥|⩾/g, "\\geqslant").replace(/≤|⩽/g, "\\leqslant")
    return `P\\{${s}\\}`
  })
  out = out.replace(/(?<![\\{])\*(?=N\()/g, "\\sim ")
  out = out.replace(/\\dfrac/g, "\\frac").replace(/\\tfrac/g, "\\frac")
  out = out.replace(/\\begin\{equation\*?\}|\\end\{equation\*?\}/g, "")
  out = out.replace(/\\begin\{align\*?\}/g, "\\begin{aligned}")
  out = out.replace(/\\end\{align\*?\}/g, "\\end{aligned}")
  out = out.replace(/%[^\n}]*/g, "")
  const stripped = out.trim()
  if (
    stripped.startsWith("{") &&
    !stripped.startsWith("P\\{") &&
    stripped.endsWith("}") &&
    (stripped.match(/\{/g) || []).length === (stripped.match(/\}/g) || []).length
  ) {
    const inner = stripped.slice(1, -1).trim()
    if (inner.includes("=") || inner.includes("\\binom") || inner.includes("\\frac")) {
      out = inner
    }
  }
  return out.replace(/[ \t]{2,}/g, " ").trim()
}

function dollar(inner: string): string {
  let body = latexBody(inner.trim()).trim()
  if (body.startsWith("$") && body.endsWith("$") && (body.match(/\$/g) || []).length === 2) {
    return body
  }
  body = body.replace(/^\$+/, "").replace(/\$+$/, "").trim()
  // 反复去掉尾部标点（避免 ", ..." 只剥掉点号后仍留逗号）
  for (let i = 0; i < 4; i++) {
    const next = body.replace(/[,，;；。．.]+$/g, "").trim()
    if (next === body) break
    body = next
  }
  if (!body) return ""
  return `$${body}$`
}

function protectMath(text: string): { text: string; pockets: string[] } {
  const pockets: string[] = []
  const next = text.replace(/\$\$([\s\S]+?)\$\$|\$([^$\n]+?)\$/g, (m, displayBody?: string, inlineBody?: string) => {
    const body = displayBody ?? inlineBody ?? ""
    const isDisplay = displayBody !== undefined
    if (/[\u4e00-\u9fff]/.test(body) || body.includes("[[B]]")) {
      return peelMixedMath(body, isDisplay)
    }
    pockets.push(isDisplay ? `$$${body}$$` : `$${body}$`)
    return `\u0000MATH${pockets.length - 1}\u0000`
  })
  return { text: next, pockets }
}

function restoreMath(text: string, pockets: string[]): string {
  return text.replace(/\u0000MATH(\d+)\u0000/g, (_m, i: string) => pockets[Number(i)] || "")
}

/** 拆开误把中文/粗体吞进 $...$ 的口袋，并处理未闭合 $ */
function sanitizeDollarSpans(text: string): string {
  text = text.replace(/\$\$([\s\S]+?)\$\$/g, (_m, body: string) => peelMixedMath(body, true))
  text = text.replace(/\$([^$\n]+?)\$/g, (_m, body: string) => peelMixedMath(body, false))

  // 真正未闭合的 $：仅当 $ 像「新开」时才收口（勿把合法闭包 $ 当成开符）
  text = text.replace(
    /(^|[\s\u4e00-\u9fff【】《》（）()，,：:；;])\$([^$\n]+?)(?=\[\[B\]\]|[\u4e00-\u9fff【】《》]|例\s*\d+)/g,
    (_m, lead: string, body: string) => {
      const trimmed = body.trim()
      if (!trimmed) return lead
      if (/\\[a-zA-Z]|[_^=]/.test(trimmed)) return lead + dollar(trimmed)
      return lead + trimmed
    },
  )

  return text
}

function peelMixedMath(body: string, display: boolean): string {
  // 公式不得吞：粗体占位、Markdown 粗体、例题、汉字（不含逗号等，避免拆开 min{X,Y}）
  const marker = /\[\[B\]\]|\*\*|＊＊|例\s*\d+|[\u4e00-\u9fff]/
  const idx = body.search(marker)
  if (idx < 0) {
    const cleaned = body.trim()
    if (!cleaned) return ""
    return display ? `$$${cleaned}$$` : dollar(cleaned)
  }
  const mathPart = body.slice(0, idx).replace(/[,，;；\s*]+$/g, "").trim()
  const rest = body.slice(idx)
  const mathOut = mathPart ? (display ? `$$${mathPart}$$` : dollar(mathPart)) : ""
  return mathOut + rest
}

/**
 * 把含 \\int / \\frac 等的连续公式整段包进 $...$，避免被拆成多个碎片命令。
 */
function wrapLatexHeavyRuns(text: string): string {
  const { text: protectedText, pockets } = protectMath(text)
  const next = protectedText.replace(
    /(?:(?![\u4e00-\u9fff【】（）《》。．；，、！？：])[^\n\u0000]){4,}/g,
    (segment) => {
      const trimmed = segment.trim()
      if (!trimmed) return segment
      if (trimmed.includes("[[B]]")) return segment
      const cmds = trimmed.match(/\\[a-zA-Z]+/g) || []
      const heavy =
        cmds.length >= 2 ||
        /\\(?:int|sum|prod|frac|oint|binom|lim|min|max)\b/.test(trimmed) ||
        /P\\\{/.test(trimmed)
      if (!heavy) return segment
      const lead = segment.match(/^\s*/)?.[0] ?? ""
      const trail = segment.match(/\s*$/)?.[0] ?? ""
      return `${lead}${dollar(trimmed)}${trail}`
    },
  )
  return restoreMath(next, pockets)
}

/** 章节精讲 / 摘要：整理为可渲染 $...$，再交给 MathLive（不给学生看源码）。 */
export function prepareChapterMarkdownMath(input: string): string {
  if (!input) return ""
  let text = restoreMarkdownSpacing(input)

  // 先拆开「公式$吞掉中文/例题」的坏口袋
  text = sanitizeDollarSpans(text)

  // 兼容旧私用区粗体占位
  text = text.replace(/\uE000strong\uE001([\s\S]*?)\uE002/g, `${STRONG_OPEN}$1${STRONG_CLOSE}`)

  // 标题：保证 #### 独占一行
  text = text.replace(/([^\n])(#{1,6}\s+)/g, "$1\n\n$2")
  text = text.replace(/^(#{1,6})([^#\s])/gm, "$1 $2")

  // 粗体 → ASCII 占位；例题另起段落，避免粘在上式末尾
  text = text.replace(
    /(?:\*\*|＊＊)\s*([^*＊\n]+?)\s*(?:\*\*|＊＊)/g,
    `${STRONG_OPEN}$1${STRONG_CLOSE}`,
  )
  text = text.replace(/\*+\s*(例\s*\d+)\s*\*+/g, `${STRONG_OPEN}$1${STRONG_CLOSE}`)
  text = text.replace(
    /([^\n])\s*(\[\[B\]\]例\s*\d+\[\[\/B\]\])/g,
    "$1\n\n$2",
  )
  text = text.replace(/[*＊]{1,2}/g, "")

  // \$：字母前当误转义打开数学；P{...\$ > 常是坏掉的 \}（勿用 = 作哨兵）
  text = text.replace(/\\\$(?=[A-Za-z\\])/g, "$")
  text = text.replace(
    /P(?:\\\{|\{)\s*([^$}]*?)\s*(?:\\\$)(?=\s*[>≥<≤])/g,
    (_m, inner: string) => `P\\{${inner.trim()}\\}`,
  )
  text = text.replace(/\\=/g, "=")
  text = text.replace(/\\\$/g, "")
  text = text.replace(/[\\＼]text\s*\{\s*dots\s*\}/gi, "\\ldots")
  text = text.replace(/[\\＼]dots[a-z]*/gi, "\\ldots")
  // LLM/乱码近似号（勿二次转义已有 \approx）
  text = text.replace(/\bSprox\b/gi, "\\approx")
  text = text.replace(/(?<![\\A-Za-z])approx\b(?!\s*\{)/gi, "\\approx")
  // 泊松分布常见乱码碎片
  text = text.replace(/\bbda\b/gi, "\\lambda")
  // 裸露 $$ / 标题前孤儿 $
  text = text.replace(/\$\$(?=\s*[\u4e00-\u9fff（(])/g, "")
  text = text.replace(/\$+\s*(?=[（(]?[一二三四五六七八九十])/g, "")
  // \approx 0.9972 → 公式
  text = text.replace(
    /(?<!\$)\\approx\s*([0-9]+(?:\.[0-9]+)?)/g,
    (_m, n: string) => dollar(`\\approx ${n}`),
  )

  // 分布律：PX=x_k=p_k / P{X=x_k}=p_k → P\{X=x_k\}=p_k
  text = text.replace(
    /(?<!\$)\bP\s*\{?\s*X\s*=\s*x_([A-Za-z0-9]+)\s*\}?\s*=\s*p_([A-Za-z0-9]+)/gi,
    (_m, a: string, b: string) => dollar(`P\\{X=x_{${a}}\\}=p_{${b}}`),
  )
  // p_k ⩾ 0 / p_k\geqslant 0
  text = text.replace(
    /(?<!\$)\b([a-zA-Z])_([A-Za-z0-9]+)\s*(⩾|≤|≥|⩽|\\geqslant|\\leqslant|\\ge|\\le)\s*([0-9]+)/g,
    (_m, v: string, sub: string, op: string, n: string) => {
      const norm =
        /⩾|≥|\\geqslant|\\ge/.test(op) ? "\\geqslant" : /⩽|≤|\\leqslant|\\le/.test(op) ? "\\leqslant" : op
      return dollar(`${v}_{${sub}} ${norm} ${n}`)
    },
  )
  // 求和恒等式：\sum_{k=1}^{\infty}p_k=1 → 独立居中
  text = text.replace(
    /(?<!\$)\\sum\s*(?:_\{[^}]+\})?\s*(?:\^\{[^}]+\})?\s*[a-zA-Z](?:_\{[^}]+\}|_[A-Za-z0-9])?\s*=\s*[0-9]+(?:\.[0-9]+)?/g,
    (m) => `$$${latexBody(m)}$$`,
  )
  text = text.replace(
    /(?<!\$)[Σ∑]\s*_?\s*\{?([^}=]+)\}?\s*\^?\s*\{?([^}=\s]*)\}?\s*([a-zA-Z](?:_[A-Za-z0-9]+)?)\s*=\s*([0-9]+)/g,
    (_m, lo: string, hi: string, v: string, n: string) => {
      const low = (lo || "").trim()
      const up = (hi || "").trim()
      const body =
        low && up
          ? `\\sum_{${low}}^{${up}} ${v} = ${n}`
          : low
            ? `\\sum_{${low}} ${v} = ${n}`
            : `\\sum ${v} = ${n}`
      return `$$${latexBody(body)}$$`
    },
  )

  // 泊松碎片：\lambda^k e^{-\lambda}/k! 或 \lambda^k e^{-\lambda} k!
  text = text.replace(
    /(?<!\$)\\lambda\s*\^\s*\{?\s*([A-Za-z0-9]+)\s*\}?\s*e\s*\^\s*\{?\s*-\s*\\lambda\s*\}?\s*(?:\/\s*([A-Za-z0-9]+)\s*!|(?:\\,?|\s+)([A-Za-z0-9]+)\s*!)/gi,
    (_m, k: string, den1?: string, den2?: string) => {
      const den = den1 || den2 || "k"
      return dollar(`\\dfrac{\\lambda^{${k}} e^{-\\lambda}}{${den}!}`)
    },
  )
  // λ = np
  text = text.replace(
    /(?<!\$)(?:\\lambda|λ)\s*=\s*([A-Za-z0-9]+)/g,
    (_m, rhs: string) => dollar(`\\lambda=${rhs}`),
  )

  // 串联/并联寿命（允许无空格 Z=min X,Y；已在 $ 内不重复包）
  text = text.replace(
    /(?<!\$)\bZ\s*=\s*\\?min\s*\(?\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)?\s*\$*/gi,
    (_m, a: string, b: string) => dollar(`Z=\\min(${a},${b})`),
  )
  text = text.replace(
    /(?<!\$)\bZ\s*=\s*\\?max\s*\(?\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)?\s*\$*/gi,
    (_m, a: string, b: string) => dollar(`Z=\\max(${a},${b})`),
  )

  // 区域 {(x,y): ...} / D=(x,y): ...（条件里常有逗号，吃到句读为止）
  text = text.replace(
    /(?<!\$)(?:\\\{|\{|｛)\s*\(\s*([A-Za-z])\s*[,，]\s*([A-Za-z])\s*\)\s*[:|｜：]\s*([^}｝]+?)\s*(?:\\\}|\}|｝)/g,
    (_m, x: string, y: string, cond: string) => dollar(`\\{(${x},${y}): ${cond.trim()}\\}`),
  )
  text = text.replace(
    /(?<!\$)\bD\s*=\s*(?:\\\{|\{)?\s*\(\s*([A-Za-z])\s*[,，]\s*([A-Za-z])\s*\)\s*[:|｜：]\s*([^。；\n]+?)(?=\s*[。．.；]|\s*\$|$)/g,
    (_m, x: string, y: string, cond: string) => {
      const cleaned = cond.replace(/\\\$+$/g, "").replace(/\$+$/g, "").trim()
      return `D=${dollar(`\\{(${x},${y}): ${cleaned}\\}`)}`
    },
  )

  // 先包函数式 f_X(x)=... / F_Y(y)=...，避免被拆成 $f_{X}$(x)
  text = text.replace(
    /(?<!\$)\b([Ff]_[A-Za-z0-9]+\s*\([^)]*\)\s*=\s*[^。；\n$]{3,220})/g,
    (_m, body: string) => dollar(body),
  )

  // 下标：L_1；以及分布律常见 p_k / x_k（紧邻中文或标点时包起来）
  text = text.replace(/`([A-Za-z])_([0-9A-Za-z])`/g, (_m, a: string, b: string) => `$${a}_{${b}}$`)
  text = text.replace(
    /(?<!\$)\b([A-Za-z])_([0-9])\b(?!\(|\$)/g,
    (_m, a: string, b: string) => `$${a}_{${b}}$`,
  )
  text = text.replace(
    /(?<=[\u4e00-\u9fff，,：:；;（(]\s*)\b([a-zA-Z])_([A-Za-z0-9])\b(?!\()/g,
    (_m, a: string, b: string) => `$${a}_{${b}}$`,
  )
  text = text.replace(
    /\b([a-zA-Z])_([A-Za-z0-9])\b(?=\s*[,，、]|[\u4e00-\u9fff])/g,
    (_m, a: string, b: string) => `$${a}_{${b}}$`,
  )

  // 仅清理「中文/$ 粘连」与「字母+$+句号」类孤儿
  text = text.replace(/([\u4e00-\u9fff])\$(?=[\u4e00-\u9fff])/g, "$1")
  text = text.replace(/([A-Za-z])\$(?=[。．.])/g, "$1")

  text = text.replace(/记为\s*\*\s*N\(([^)]*)\)/g, (_m, args: string) => dollar(`X\\sim N(${args})`))
  text = text.replace(
    /\b([A-Za-z])\s*\*\s*N\(([^)]*)\)/g,
    (_m, v: string, args: string) => dollar(`${v}\\sim N(${args})`),
  )
  text = text.replace(/(?<![\w$\\])\*N\(([^)]*)\)/g, (_m, args: string) => dollar(`X\\sim N(${args})`))
  text = text.replace(
    /\b([A-Za-z])\s+N\(([^)]*)\)/g,
    (_m, v: string, args: string) => dollar(`${v}\\sim N(${args})`),
  )
  text = text.replace(
    /\b([A-Za-z])\s*[~∼]\s*N\(([^)]*)\)/g,
    (_m, v: string, args: string) => dollar(`${v}\\sim N(${args})`),
  )
  text = text.replace(
    /[Σ∑]\s*([a-zA-Z](?:_[a-zA-Z0-9]+)?)\s*=\s*([0-9]+)/g,
    (_m, v: string, n: string) => dollar(`\\sum ${v} = ${n}`),
  )
  text = text.replace(
    /[Σ∑]\s*([a-zA-Z](?:_[a-zA-Z0-9]+)?)/g,
    (_m, v: string) => dollar(`\\sum ${v}`),
  )

  // 先整段包住重公式，再做局部保护
  text = wrapLatexHeavyRuns(text)

  let { text: protectedText, pockets } = protectMath(text)
  protectedText = protectedText.replace(BINOM_RE, (_m, n1: string, n2: string, k1: string, k2: string) => {
    const n = n1 || n2 || ""
    const k = k1 || k2 || ""
    return `\\binom{${n}}{${k}}`
  })
  protectedText = protectedText.replace(
    /(?:P(?:\\\{[^{}\\]+\\\}|\{[^}]+\}|\([^)]+\))=[^，。；\n$]{2,200}|[fF]\(x\)\s*=\s*[^，。；\n$]{2,200}|Z\s*=\s*\([^)]+\)\/[^，。；\n$]{1,60})/g,
    (m) => dollar(m),
  )

  const second = protectMath(protectedText)
  protectedText = second.text
  pockets = pockets.concat(second.pockets)

  protectedText = protectedText.replace(
    /(?<![\\$])([A-Za-z0-9()+\-/=\\]{0,40})(\^\{[^}]+\}|_\{[^}]+\})([A-Za-z0-9()+\-/=]{0,20})/g,
    (_m, a: string, mid: string, b: string) => {
      if (!a && !b) return `${a}${mid}${b}`
      return dollar(`${a}${mid}${b}`)
    },
  )
  protectedText = protectedText.replace(
    /(?<!\$)\b([A-Za-z]_[0-9]\([^)]*\)[^，。；\n$]{0,80})/g,
    (m) => dollar(m),
  )

  text = restoreMath(protectedText, pockets)
  text = text.replace(/\$([^$\n]+?)\$/g, (_m, body: string) => peelMixedMath(body, false))
  text = text.replace(/\$\s+\$/g, " ")
  text = text.replace(/[\\＼]dots[a-z]*/gi, "\\ldots")

  // 再扫一次：仍裸露的重公式；并再次拆开误吞中文的 $
  text = wrapLatexHeavyRuns(text)
  text = sanitizeDollarSpans(text)

  // 收尾再包一次可能漏网的 Z=min/max、L_1（已在 $ 内的不要再包）
  text = text.replace(
    /(?<!\$)\bZ\s*=\s*\\?min\s*\(?\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)?\s*\$*/gi,
    (_m, a: string, b: string) => dollar(`Z=\\min(${a},${b})`),
  )
  text = text.replace(
    /(?<!\$)\bZ\s*=\s*\\?max\s*\(?\s*([A-Za-z])\s*,\s*([A-Za-z])\s*\)?\s*\$*/gi,
    (_m, a: string, b: string) => dollar(`Z=\\max(${a},${b})`),
  )
  text = text.replace(
    /(?<!\$)\b([A-Za-z])_([0-9])\b(?!\(|\$)/g,
    (_m, a: string, b: string) => `$${a}_{${b}}$`,
  )
  // 相邻下标口袋 $L_{1}$$L_{2}$ → $L_{1}$, $L_{2}$
  text = text.replace(
    /\$([A-Za-z]_\{[0-9]+\})\$\$([A-Za-z]_\{[0-9]+\})\$/g,
    (_m, a: string, b: string) => "$" + a + "$, $" + b + "$",
  )
  // 下标后紧贴中文时补上闭包
  text = text.replace(
    /\$([A-Za-z]_\{[0-9]+\})([\u4e00-\u9fff])/g,
    (_m, a: string, c: string) => "$" + a + "$" + c,
  )

  // 未闭合公式碰到中文/句读时强制收口（绝不用逗号作哨兵；勿把合法闭包 $ 当开符）
  text = text.replace(
    /(^|[\s\u4e00-\u9fff【】《》（）()，,：:；;])\$([^$\n]+?)(?=[\uFF1B\u3002；。．]|\([\d]+\)|[\u4e00-\u9fff])/g,
    (_m, lead: string, body: string) => {
      const cut = body.search(/[\uFF1B\u3002；。．]|[\u4e00-\u9fff]/)
      const math = (cut >= 0 ? body.slice(0, cut) : body).trim()
      const rest = cut >= 0 ? body.slice(cut) : ""
      if (!math) return lead + rest
      if (/^[A-Za-z]_\{[0-9A-Za-z]+\}$/.test(math)) return lead + "$" + math + "$" + rest
      if (!/[=\\^_]/.test(math)) return lead + math + rest
      return lead + dollar(math) + rest
    },
  )
  // 句末仍裸露的 $Z=\max(X,Y)。 → 补闭包
  text = text.replace(
    /\$([^$\n]*\\(?:min|max)\([^)]*\)[^$\n]*)(?=[\u3002。．.\uFF1B；;]|$)/g,
    (_m, body: string) => dollar(body),
  )
  // 下标公式与中文之间补空格
  text = text.replace(/\$([A-Za-z]_\{[0-9]+\})\$([\u4e00-\u9fff])/g, "$$$1$ $2")
  text = text.replace(
    /\$([A-Za-z]_\{[0-9]+\})\$\$([A-Za-z]_\{[0-9]+\})\$/g,
    (_m, a: string, b: string) => "$" + a + "$, $" + b + "$",
  )

  // 真正的孤儿：字母+$+句号（如 Y$。）
  text = text.replace(/([\u4e00-\u9fff])\$(?=[\u4e00-\u9fff])/g, "$1")
  text = text.replace(/([A-Za-z])\$(?=[\u3002。．.])/g, "$1")

  return text
}

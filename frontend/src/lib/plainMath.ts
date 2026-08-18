/**
 * Convert common LaTeX math snippets into plain Unicode symbols
 * (DeepSeek-style readable math: P(A∪B), Ω, ∅ …).
 *
 * Important: never collapse newlines on full documents — only normalize
 * whitespace inside individual math fragments.
 */

const COMMAND_MAP: Record<string, string> = {
  Omega: "Ω",
  omega: "ω",
  alpha: "α",
  beta: "β",
  gamma: "γ",
  Gamma: "Γ",
  delta: "δ",
  Delta: "Δ",
  epsilon: "ε",
  varepsilon: "ε",
  theta: "θ",
  Theta: "Θ",
  lambda: "λ",
  Lambda: "Λ",
  mu: "μ",
  xi: "ξ",
  pi: "π",
  Pi: "Π",
  sigma: "σ",
  Sigma: "Σ",
  tau: "τ",
  phi: "φ",
  Phi: "Φ",
  psi: "ψ",
  chi: "χ",
  rho: "ρ",
  subset: "⊂",
  subseteq: "⊆",
  supset: "⊃",
  supseteq: "⊇",
  cup: "∪",
  bigcup: "∪",
  cap: "∩",
  bigcap: "∩",
  emptyset: "∅",
  varnothing: "∅",
  infty: "∞",
  cdot: "·",
  times: "×",
  div: "÷",
  pm: "±",
  mp: "∓",
  leq: "≤",
  geq: "≥",
  le: "≤",
  ge: "≥",
  neq: "≠",
  approx: "≈",
  equiv: "≡",
  sim: "∼",
  propto: "∝",
  in: "∈",
  notin: "∉",
  forall: "∀",
  exists: "∃",
  to: "→",
  rightarrow: "→",
  leftarrow: "←",
  Rightarrow: "⇒",
  Leftrightarrow: "⇔",
  mid: "|",
  vert: "|",
  lvert: "|",
  rvert: "|",
  langle: "⟨",
  rangle: "⟩",
  cdots: "⋯",
  ldots: "…",
  dots: "…",
  sum: "∑",
  prod: "∏",
  int: "∫",
  partial: "∂",
  quad: " ",
  qquad: "  ",
}

const SUP: Record<string, string> = {
  "0": "⁰",
  "1": "¹",
  "2": "²",
  "3": "³",
  "4": "⁴",
  "5": "⁵",
  "6": "⁶",
  "7": "⁷",
  "8": "⁸",
  "9": "⁹",
  "+": "⁺",
  "-": "⁻",
  n: "ⁿ",
  i: "ⁱ",
}

const SUB: Record<string, string> = {
  "0": "₀",
  "1": "₁",
  "2": "₂",
  "3": "₃",
  "4": "₄",
  "5": "₅",
  "6": "₆",
  "7": "₇",
  "8": "₈",
  "9": "₉",
  "+": "₊",
  "-": "₋",
  a: "ₐ",
  e: "ₑ",
  i: "ᵢ",
  o: "ₒ",
  u: "ᵤ",
  n: "ₙ",
  m: "ₘ",
  j: "ⱼ",
  x: "ₓ",
}

function mapChars(input: string, table: Record<string, string>): string {
  return [...input].map((ch) => table[ch] ?? ch).join("")
}

function toSuperscript(input: string): string {
  return mapChars(plainMath(input), SUP)
}

function toSubscript(input: string): string {
  return mapChars(plainMath(input), SUB)
}

function replaceBar(expr: string): string {
  return expr
    .replace(/\\overline\{([^}]+)\}/g, (_, inner: string) => `${plainMath(inner)}̄`)
    .replace(/\\bar\{([^}]+)\}/g, (_, inner: string) => `${plainMath(inner)}̄`)
    .replace(/\\hat\{([^}]+)\}/g, (_, inner: string) => `${plainMath(inner)}̂`)
}

function replaceFrac(expr: string): string {
  let out = expr.replace(/\\frac\{([^{}]+)\}\{([^{}]+)\}/g, (_, a: string, b: string) => {
    return `(${plainMath(a)})/(${plainMath(b)})`
  })
  // Malformed LLM output: \fracP(Bj)P(A|Bj)
  out = out.replace(
    /\\frac([A-Za-z0-9()_|Ā-žΑ-Ωα-ω∪∩⊂⊃∅ΣΠ]+?)([A-Za-z0-9()_|Ā-žΑ-Ωα-ω∪∩⊂⊃∅ΣΠ]+)/g,
    (_, a: string, b: string) => `(${plainMath(a)})/(${plainMath(b)})`,
  )
  return out
}

function replaceSqrt(expr: string): string {
  return expr
    .replace(/\\sqrt\[([^\]]+)\]\{([^{}]+)\}/g, (_, n: string, inner: string) => `√[${n}](${plainMath(inner)})`)
    .replace(/\\sqrt\{([^{}]+)\}/g, (_, inner: string) => `√(${plainMath(inner)})`)
}

function replaceTextCommands(expr: string): string {
  return expr
    .replace(/\\(?:text|mathrm|mathbf|mathit|mathcal|mathbb)\{([^{}]*)\}/g, "$1")
    .replace(/\\left\s*/g, "")
    .replace(/\\right\s*/g, "")
    .replace(/\\,/g, " ")
    .replace(/\\;/g, " ")
    .replace(/\\!/g, "")
    .replace(/\\:/g, " ")
}

function replaceCommands(expr: string): string {
  let out = expr
  // Longer names first to avoid partial matches
  const keys = Object.keys(COMMAND_MAP).sort((a, b) => b.length - a.length)
  for (const cmd of keys) {
    out = out.replace(new RegExp(`\\\\${cmd}(?![a-zA-Z])`, "g"), COMMAND_MAP[cmd])
  }
  return out
}

function convertMathBody(raw: string): string {
  let expr = raw.trim()
  // iterate a few times for nested frac/bar
  for (let i = 0; i < 3; i += 1) {
    expr = replaceFrac(expr)
    expr = replaceSqrt(expr)
    expr = replaceBar(expr)
  }
  expr = replaceTextCommands(expr)
  expr = replaceCommands(expr)
  expr = expr
    .replace(/\^\{([^{}]+)\}/g, (_, s: string) => toSuperscript(s))
    .replace(/_\{([^{}]+)\}/g, (_, s: string) => toSubscript(s))
    .replace(/\^([0-9a-zA-Z])/g, (_, s: string) => toSuperscript(s))
    .replace(/_([0-9a-zA-Z])/g, (_, s: string) => toSubscript(s))
    .replace(/[{}]/g, "")
    .replace(/[^\S\n]+/g, " ")
    .trim()
  return expr
}

/** Convert a math fragment (without surrounding $) into plain Unicode. */
export function plainMath(input: string): string {
  if (!input) return ""
  return convertMathBody(input)
}

/**
 * Restore Markdown structure when newlines were accidentally flattened.
 */
function polishHeadings(text: string): string {
  return text
    .replace(
      /^(#{2,3})\s+(学习导入|核心讲解|核心知识点|例题思路|易错点|易错提醒|小结)(\s+)/gm,
      "$1 $2\n\n",
    )
    .replace(
      /^(#{2,3}\s+\d+\.\s+[^\n]{2,40}?)([。；]?)\s+(设|令|若|当|已知|性质|定义|定理|公式)/gm,
      "$1$2\n\n$3",
    )
    .replace(/([：:])\s+(-\s+)/g, "$1\n$2")
    .replace(/([。；])\s+(-\s+)/g, "$1\n$2")
    .replace(/\n{3,}/g, "\n\n")
    .trim()
}

export function restoreMarkdownSpacing(input: string): string {
  if (!input) return ""
  let text = input.replace(/\r\n/g, "\n").trim()

  // Fix previously broken "##\n\n学习导入" -> "## 学习导入"
  text = text.replace(/(#{2,3})\n+\s*/g, "$1 ")

  const newlineCount = (text.match(/\n/g) || []).length
  if (newlineCount >= 8 && /^#{2,3}\s+\S/m.test(text)) {
    return polishHeadings(text)
  }

  text = text
    .replace(/\s+(#{2,3}\s+)/g, "\n\n$1")
    .replace(/\s+(-\s+\*\*)/g, "\n$1")
    .replace(/(?<![#\d])\s+(\d+\.\s+)/g, "\n$1")
    .replace(/(?<!#)\s+(例题思路|易错点|易错提醒|小结|运算律)(?=\s|：|:|，|,|$)/g, "\n\n$1")

  text = text.replace(/(#{2,3}[^\n]+)\n(?!\n)/g, "$1\n\n")
  return polishHeadings(text)
}

/**
 * Convert mixed text that may contain $...$ / $$...$$ / bare \\cmd into
 * readable Unicode math similar to DeepSeek answers.
 * Preserves Markdown newlines and list structure.
 */
export function toPlainMathText(input: string): string {
  if (!input) return ""

  let text = restoreMarkdownSpacing(input)

  // Display / inline math first
  text = text.replace(/\$\$([\s\S]+?)\$\$/g, (_, body: string) => plainMath(body))
  text = text.replace(/\$([^$\n]+?)\$/g, (_, body: string) => plainMath(body))

  // Convert remaining bare commands line-by-line (never flatten whole doc)
  text = text
    .split("\n")
    .map((line) => {
      if (!/\\[a-zA-Z]/.test(line)) return line
      return plainMath(line)
    })
    .join("\n")

  return text
}

/**
 * 简答/题解展示：保留已有换行；若整段挤在一行，按句读与「解/答」软换行，便于阅读。
 * 会把公式压成 Unicode 纯文本（旧展示）。新 UI 请用 {@link softWrapAnswer} + InlineLatex。
 */
export function formatMultilineAnswer(input: string): string {
  const text = toPlainMathText(input).replace(/\r\n/g, "\n").trim()
  if (!text) return ""
  if (text.includes("\n")) return text

  return text
    .replace(/\s*(答[：:])\s*/g, "\n$1")
    .replace(/([。；;])(?!$)/g, "$1\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim()
}

/**
 * 保留 $...$ / LaTeX，仅做软换行，供 InlineLatex 与输入区预览同款渲染。
 */
export function softWrapAnswer(input: string): string {
  const text = (input || "").replace(/\r\n/g, "\n").trim()
  if (!text) return ""
  if (text.includes("\n")) return text

  return text
    .replace(/\s*(答[：:])\s*/g, "\n$1")
    .replace(/([。；;])(?!$)/g, "$1\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim()
}

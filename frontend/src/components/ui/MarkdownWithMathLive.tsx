/**
 * 精讲展示：学生只看到可视化公式与正常排版，永不看到 LaTeX/Markdown 源码。
 */
import { useMemo, type ReactNode } from "react"

import { MathLiveStatic, splitLatexParts, type LatexPart } from "@/components/exercise/MathAnswerInput"
import {
  prepareChapterMarkdownMath,
  repairLatexForMathLive,
  STRONG_CLOSE,
  STRONG_OPEN,
} from "@/lib/chapterMath"
import { cn } from "@/lib/utils"

/**
 * 裸露命令匹配：允许 ^\infty、_{-\infty} 等挂在命令后，减少碎片化。
 * 优先仍应靠 prepare 整段包 $...$。
 */
const SUBSUP =
  "(?:\\s*(?:\\{[^{}]*\\}|\\[[^\\]]*\\]|[_^](?:\\{[^{}]*\\}|\\\\[a-zA-Z]+|[A-Za-z0-9])))*"
const BARE_CMD = new RegExp(
  `\\\\(?:binom|frac|sqrt|sum|prod|int|oint|lim|cdot|times|div|pm|leqslant|geqslant|le|ge|neq|approx|equiv|sim|in|notin|cup|cap|subset|emptyset|forall|exists|to|Rightarrow|Leftrightarrow|overline|bar|vec|underbrace|ldots|cdots|infty|alpha|beta|gamma|delta|varepsilon|theta|lambda|mu|xi|pi|rho|sigma|tau|varphi|omega|Delta|Omega|Pi|min|max|log|ln|sin|cos|tan|left|right|mathrm|mathbf|text|quad|qquad)\\b${SUBSUP}`,
  "g",
)

function promoteBareLatexInText(text: string): LatexPart[] {
  if (!text) return []

  // 整段仍是重公式：直接当一个 math，绝不拆碎
  const cmds = text.match(/\\[a-zA-Z]+/g) || []
  if (
    cmds.length >= 2 ||
    /\\(?:int|sum|prod|frac|oint|binom)\b/.test(text)
  ) {
    const cleaned = text.replaceAll(STRONG_OPEN, "").replaceAll(STRONG_CLOSE, "").trim()
    if (cleaned && /\\[a-zA-Z]/.test(cleaned) && !/[\u4e00-\u9fff]/.test(cleaned)) {
      const isDisplay = /\\(?:sum|prod|int|frac|binom)\b/.test(cleaned)
      return [{ type: "math", value: repairLatexForMathLive(cleaned), display: isDisplay }]
    }
  }

  if (!text.includes("\\")) return [{ type: "text", value: text }]

  const parts: LatexPart[] = []
  let last = 0
  for (const match of text.matchAll(BARE_CMD)) {
    const index = match.index ?? 0
    if (index > last) {
      const chunk = text.slice(last, index)
      if (chunk) parts.push({ type: "text", value: chunk })
    }
    // 向后吞掉紧跟的上下标、变量、等号，拼回完整式子（尤其 \sum）
    let end = index + match[0].length
    let extended = match[0]
    const rest = text.slice(end)
    const more = rest.match(
      /^(?:(?:\s*[+\-=]|\\,|\\;)*\s*(?:[A-Za-z0-9]+(?:_\{[^}]+\}|_[A-Za-z0-9])?(?:\^\{[^}]+\}|\^[A-Za-z0-9])?|\\[a-zA-Z]+\b(?:\s*(?:\{[^{}]*\}|\[[^\]]*\]|[_^](?:\{[^{}]*\}|\\[a-zA-Z]+|[A-Za-z0-9])))*|[_^](?:\{[^{}]*\}|\\[a-zA-Z]+|[A-Za-z0-9])))+/,
    )
    if (more && !/[\u4e00-\u9fff]/.test(more[0])) {
      extended += more[0]
      end += more[0].length
    }
    // \sum 再尽量吃到 = 数字
    if (/\\sum\b/.test(extended)) {
      const tail = text.slice(end).match(/^\s*=\s*[0-9]+(?:\.[0-9]+)?/)
      if (tail) {
        extended += tail[0]
        end += tail[0].length
      }
    }
    const latex = repairLatexForMathLive(extended)
    if (latex && /\\[a-zA-Z]{2,}/.test(latex)) {
      parts.push({
        type: "math",
        value: latex,
        display: /\\(?:sum|prod|int)\b/.test(latex) && /[=_]/.test(latex),
      })
    } else if (extended) {
      parts.push({ type: "text", value: extended })
    }
    last = end
  }
  if (last < text.length) {
    const chunk = text.slice(last)
    if (chunk) parts.push({ type: "text", value: chunk })
  }
  return parts.length ? parts : [{ type: "text", value: text }]
}

/** 最后防线：抹掉学生仍可能看到的源码 / 标记碎片 */
function scrubResidualSource(text: string): string {
  return text
    .replaceAll(STRONG_OPEN, "")
    .replaceAll(STRONG_CLOSE, "")
    .replace(/\uE000strong\uE001/g, "")
    .replace(/\uE002/g, "")
    .replace(/\\=/g, "=")
    .replace(/\\\$/g, "")
    .replace(/\\ldots/g, "…")
    .replace(/\\dots/g, "…")
    .replace(/\\[a-zA-Z]+/g, "")
    .replace(/\\/g, "")
    .replace(/#{1,6}/g, "")
    .replace(/\*{1,}/g, "")
    .replace(/[{}]/g, "")
    .replace(/\^{([^}]*)}/g, "^$1")
    .replace(/_{([^}]*)}/g, "_$1")
    .replace(/[ \t]{2,}/g, " ")
    .replace(/^\s*'+\s*|\s*'+\s*$/g, "")
    .trim()
}

function expandParts(parts: LatexPart[]): LatexPart[] {
  const out: LatexPart[] = []
  for (const part of parts) {
    if (part.type === "math") {
      const repaired = repairLatexForMathLive(part.value)
      if (repaired) out.push({ ...part, value: repaired })
      continue
    }
    out.push(...promoteBareLatexInText(part.value))
  }
  return out
}

function renderInlineMarkdown(text: string): ReactNode[] {
  const nodes: ReactNode[] = []
  const escapedOpen = STRONG_OPEN.replace(/[\[\]]/g, "\\$&")
  const escapedClose = STRONG_CLOSE.replace(/[\[\]]/g, "\\$&")
  const re = new RegExp(
    `${escapedOpen}([\\s\\S]*?)${escapedClose}|\\uE000strong\\uE001([\\s\\S]*?)\\uE002|\\*\\*\\s*([^*]+?)\\s*\\*\\*|\`([^\`]+)\``,
    "g",
  )
  let last = 0
  let key = 0
  for (const match of text.matchAll(re)) {
    const index = match.index ?? 0
    if (index > last) {
      const plain = scrubResidualSource(text.slice(last, index))
      if (plain) nodes.push(plain)
    }
    const strong = (match[1] ?? match[2] ?? match[3] ?? "").trim()
    const code = match[4]
    if (code !== undefined) {
      if (/\\[a-zA-Z]|[_^]/.test(code)) {
        nodes.push(<MathLiveStatic key={`c-${key++}`} latex={repairLatexForMathLive(code)} />)
      } else {
        const cleaned = scrubResidualSource(code)
        if (cleaned) nodes.push(<span key={`c-${key++}`}>{cleaned}</span>)
      }
    } else if (strong) {
      nodes.push(<strong key={`b-${key++}`}>{scrubResidualSource(strong) || strong}</strong>)
    }
    last = index + match[0].length
  }
  if (last < text.length) {
    const plain = scrubResidualSource(text.slice(last))
    if (plain) nodes.push(plain)
  }
  return nodes
}

function InlineWithMath({ text }: { text: string }) {
  const parts = expandParts(splitLatexParts(text))
  return (
    <>
      {parts.map((part, index) => {
        if (part.type === "math" && part.value) {
          return (
            <MathLiveStatic
              key={`m-${index}`}
              latex={part.value}
              display={part.display}
            />
          )
        }
        if (!part.value) return null
        return <span key={`t-${index}`}>{renderInlineMarkdown(part.value)}</span>
      })}
    </>
  )
}

function ListBlock({
  items,
  ordered,
}: {
  items: string[]
  ordered: boolean
}) {
  const Tag = ordered ? "ol" : "ul"
  return (
    <Tag className={cn(ordered ? "list-decimal" : "list-disc", "my-3 pl-5")}>
      {items.map((item, i) => (
        <li key={i} className="my-1.5 leading-7">
          <InlineWithMath text={item} />
        </li>
      ))}
    </Tag>
  )
}

function parseListBlock(block: string): { ordered: boolean; items: string[] } | null {
  const lines = block.split("\n").filter((l) => l.trim())
  if (!lines.length) return null
  const ul = lines.every((l) => /^[-*•]\s+/.test(l.trim()))
  const ol = lines.every((l) => /^\d+[.)]\s+/.test(l.trim()))
  if (!ul && !ol) return null
  return {
    ordered: ol,
    items: lines.map((l) => l.trim().replace(/^([-*•]|\d+[.)])\s+/, "")),
  }
}

function headingLevel(line: string): number {
  const m = /^(#{1,6})\s+/.exec(line)
  return m ? m[1].length : 0
}

function Block({ text }: { text: string }) {
  const trimmed = text.trim()
  if (!trimmed) return null

  const lines = trimmed.split("\n")
  if (lines.length > 1 && lines.some((l) => headingLevel(l.trim()) > 0)) {
    return (
      <>
        {lines.map((line, i) => {
          const t = line.trim()
          if (!t) return null
          return <Block key={i} text={t} />
        })}
      </>
    )
  }

  const level = headingLevel(trimmed)
  if (level > 0) {
    const body = trimmed.replace(/^#{1,6}\s+/, "")
    const cls =
      level <= 1
        ? "mb-3 mt-8 text-2xl font-semibold text-slate-900 first:mt-0"
        : level === 2
          ? "mb-3 mt-8 text-xl font-semibold text-slate-900 first:mt-0"
          : "mb-3 mt-6 text-base font-semibold text-slate-900 first:mt-0"
    if (level <= 1) {
      return (
        <h1 className={cls}>
          <InlineWithMath text={body} />
        </h1>
      )
    }
    if (level === 2) {
      return (
        <h2 className={cls}>
          <InlineWithMath text={body} />
        </h2>
      )
    }
    return (
      <h3 className={cls}>
        <InlineWithMath text={body} />
      </h3>
    )
  }

  const list = parseListBlock(trimmed)
  if (list) return <ListBlock ordered={list.ordered} items={list.items} />

  // 整段几乎是公式：用独立居中块
  const onlyMath = /^\$\$([\s\S]+)\$\$$/.exec(trimmed)
  if (onlyMath) {
    return (
      <div className="my-4">
        <MathLiveStatic latex={repairLatexForMathLive(onlyMath[1])} display />
      </div>
    )
  }
  const singleDollar = /^\$([^$\n]+)\$$/.exec(trimmed)
  if (singleDollar && /\\(?:int|sum|frac|prod|oint)\b/.test(singleDollar[1])) {
    return (
      <div className="my-4">
        <MathLiveStatic latex={repairLatexForMathLive(singleDollar[1])} display />
      </div>
    )
  }

  return (
    <p className={cn("my-3 leading-8 text-slate-700", trimmed.includes("\n") && "whitespace-pre-wrap")}>
      <InlineWithMath text={trimmed} />
    </p>
  )
}

type MarkdownWithMathLiveProps = {
  content: string
  className?: string
  muted?: boolean
}

export function MarkdownWithMathLive({ content, className, muted }: MarkdownWithMathLiveProps) {
  const blocks = useMemo(() => {
    const raw = prepareChapterMarkdownMath(content || "")
      .replace(/\r\n/g, "\n")
      .trim()
    if (!raw) return []
    return raw.split(/\n{2,}/)
  }, [content])

  if (!blocks.length) return null

  return (
    <div
      className={cn(
        "chapter-math-prose max-w-none text-sm",
        muted ? "leading-7 text-slate-500" : "leading-7 text-slate-700",
        className,
      )}
    >
      {blocks.map((block, i) => (
        <Block key={i} text={block} />
      ))}
    </div>
  )
}

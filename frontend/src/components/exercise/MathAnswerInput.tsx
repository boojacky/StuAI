import { useEffect, useId, useRef, useState } from "react"
import "mathlive"
import type { MathfieldElement } from "mathlive"

import { cn } from "@/lib/utils"
import { repairLatexForMathLive } from "@/lib/chapterMath"

declare global {
  namespace JSX {
    interface IntrinsicElements {
      "math-field": React.DetailedHTMLProps<
        React.HTMLAttributes<MathfieldElement> & { readOnly?: boolean },
        MathfieldElement
      >
    }
  }
}

type MathVirtualKeyboardHost = Window & {
  mathVirtualKeyboard?: {
    layouts?: unknown
    show?: (options?: { animate?: boolean }) => void
  }
}

let stuAIKeyboardConfigured = false

function configureStuAIMathKeyboard() {
  if (stuAIKeyboardConfigured || typeof window === "undefined") return
  const keyboard = (window as MathVirtualKeyboardHost).mathVirtualKeyboard
  if (!keyboard) return

  keyboard.layouts = [
    {
      label: "数字",
      rows: [
        ["[7]", "[8]", "[9]", "[+]", { label: "[backspace]", width: 2 }],
        ["[4]", "[5]", "[6]", "[-]", "[(]", "[)]"],
        ["[1]", "[2]", "[3]", "\\times", "\\square", "="],
        [{ label: "[0]", width: 2 }, "[.]", "\\div", "[left]", "[right]"],
      ],
    },
    {
      label: "算式",
      rows: [
        [{ latex: "\\frac{#@}{#0}", label: "分数" }, "\\sqrt{#@}", "#@^2", "#@^{#?}", "\\%", "\\pm"],
        ["\\lt", "\\leqslant", "\\gt", "\\geqslant", "\\ne", "\\approx", "\\equiv"],
        ["\\left(#0\\right)", "\\left[#0\\right]", "\\pi", "\\infty", "[left]", "[right]", { label: "[backspace]", width: 2 }],
      ],
    },
    {
      label: "高级",
      rows: [
        ["x", "y", "a", "b", "c", "n", "#@_{#?}", "\\left|#@\\right|"],
        ["\\sqrt[#?]{#@}", "\\log", "\\ln", "\\sin", "\\cos", "\\tan"],
        ["\\sum_{#?}^{#?}", "\\prod_{#?}^{#?}", "\\int_{#?}^{#?}", "\\lim_{#?\\to #?}", "\\Delta", "\\theta"],
        ["[left]", "[right]", { label: "[backspace]", width: 2 }],
      ],
    },
    {
      label: "几何统计",
      rows: [
        ["\\angle", "\\triangle", "\\parallel", "\\perp", "\\overline{#@}", "\\vec{#@}", "\\degree"],
        ["P(#@)", "E(#@)", "Var(#@)", "\\binom{#@}{#0}", "\\cup", "\\cap", "\\in", "\\notin"],
        ["\\mu", "\\sigma", "\\bar{x}", "\\hat{p}", "\\forall", "\\exists", "\\Rightarrow", "\\Leftrightarrow"],
        [
          { latex: "P\\{#@\\}", label: "P{}" },
          { latex: "\\underbrace{#@}_{#?}", label: "下括号" },
          "\\bar{#@}",
          "\\ldots",
          "\\quad",
          "\\geqslant",
          "\\leqslant",
        ],
        ["[left]", "[right]", { label: "[backspace]", width: 2 }],
      ],
    },
  ]
  stuAIKeyboardConfigured = true
}

function stripOuterDollars(raw: string): string {
  const trimmed = raw.trim()
  if (trimmed.startsWith("$$") && trimmed.endsWith("$$") && trimmed.length >= 4) {
    return trimmed.slice(2, -2).trim()
  }
  if (trimmed.startsWith("$") && trimmed.endsWith("$") && trimmed.length >= 2) {
    return trimmed.slice(1, -1).trim()
  }
  return trimmed
}

function toInlineLatexSnippet(latex: string): string {
  const body = stripOuterDollars(latex).replace(/\s+/g, " ").trim()
  if (!body) return ""
  return `$${body}$`
}

export type LatexPart =
  | { type: "text"; value: string }
  | { type: "math"; value: string; display?: boolean }

/**
 * 从后台字符串拆出 $...$ / $$...$$ 里的 LaTeX 原文（去掉定界符），
 * 再交给 MathLive setValue。
 * 数学口袋不得跨越中文或粗体占位，避免例题正文被吞进公式。
 */
export function splitLatexParts(input: string): LatexPart[] {
  const text = input || ""
  if (!text) return []
  const parts: LatexPart[] = []
  let i = 0
  while (i < text.length) {
    if (text.startsWith("$$", i)) {
      const end = text.indexOf("$$", i + 2)
      if (end === -1) {
        parts.push({ type: "text", value: text.slice(i) })
        break
      }
      const body = text.slice(i + 2, end)
      if (/[\u4e00-\u9fff]/.test(body) || body.includes("[[B]]")) {
        // 不当数学，降级为文本继续扫描内部
        parts.push({ type: "text", value: "$$" })
        i += 2
        continue
      }
      parts.push({ type: "math", value: body.trim(), display: true })
      i = end + 2
      continue
    }
    if (text[i] === "$") {
      let j = i + 1
      while (j < text.length && text[j] !== "$" && text[j] !== "\n") {
        if (/[\u4e00-\u9fff]/.test(text[j]) || text.startsWith("[[B]]", j)) break
        j++
      }
      if (j < text.length && text[j] === "$") {
        const body = text.slice(i + 1, j).trim()
        if (body) parts.push({ type: "math", value: body, display: false })
        i = j + 1
        continue
      }
      // 未闭合或碰到中文：把 $ 当噪声丢掉，正文留作 text
      i += 1
      continue
    }
    const nextDollar = text.indexOf("$", i)
    const chunkEnd = nextDollar === -1 ? text.length : nextDollar
    const chunk = text.slice(i, chunkEnd)
    if (chunk) parts.push({ type: "text", value: chunk })
    i = chunkEnd
  }
  if (parts.length === 0) parts.push({ type: "text", value: text })
  return parts
}

/**
 * 后台 LaTeX 字符串 → MathLive 可视化公式（教材风：行内 / 独立居中）。
 * 只展示排版结果，不把源码暴露给学生。
 */
export function MathLiveStatic({
  latex,
  display = false,
  className,
}: {
  latex: string
  display?: boolean
  className?: string
}) {
  const ref = useRef<MathfieldElement | null>(null)
  const [failed, setFailed] = useState(false)
  const body = repairLatexForMathLive(stripOuterDollars(latex))

  useEffect(() => {
    setFailed(false)
    const mf = ref.current
    if (!mf || !body) return
    mf.readOnly = true
    mf.mathVirtualKeyboardPolicy = "manual"
    try {
      ;(mf as MathfieldElement & { menuItems?: unknown[] }).menuItems = []
    } catch {
      /* older mathlive */
    }
    mf.setAttribute("aria-label", "公式")
    try {
      mf.setValue(body, { silenceNotifications: true })
    } catch {
      setFailed(true)
      return
    }
    // MathLive 解析失败会画出粉红错误源码（多在 shadowRoot）——检测到则隐藏
    window.requestAnimationFrame(() => {
      const roots: ParentNode[] = [mf]
      if (mf.shadowRoot) roots.push(mf.shadowRoot)
      const err = roots.some((root) => root.querySelector(".ML__error, [class*='error']"))
      if (err) setFailed(true)
    })
  }, [body])

  if (!body) return null

  if (display) {
    return (
      <div
        className={cn(
          "my-4 flex w-full justify-center overflow-x-auto py-1",
          failed && "hidden",
          className,
        )}
      >
        <math-field
          ref={ref}
          readOnly
          aria-label="公式"
          className="math-answer-field math-textbook-display"
          style={{
            display: "block",
            fontSize: "1.28rem",
            border: "none",
            background: "transparent",
            padding: "6px 8px",
            maxWidth: "100%",
            outline: "none",
            textAlign: "center",
          }}
        />
      </div>
    )
  }

  return (
    <math-field
      ref={ref}
      readOnly
      aria-label="公式"
      className={cn("math-answer-field align-middle", failed && "hidden", className)}
      style={{
        display: failed ? "none" : "inline-block",
        fontSize: "1.08rem",
        border: "none",
        background: "transparent",
        padding: "0 2px",
        maxWidth: "100%",
        verticalAlign: "middle",
        outline: "none",
      }}
    />
  )
}

/** 后台「文字 + $公式$」→ 公式段直接进 MathLive */
function MathLiveAnswerPreview({
  value,
  className,
}: {
  value: string
  className?: string
}) {
  const parts = splitLatexParts(value)
  return (
    <div className={cn("whitespace-pre-wrap break-words text-[1.05rem] leading-7 text-slate-800", className)}>
      {parts.map((part, index) =>
        part.type === "math" && part.value ? (
          <MathLiveStatic
            key={`m-${index}-${part.value}`}
            latex={part.value}
            display={part.display}
          />
        ) : (
          <span key={`t-${index}`}>{part.value}</span>
        ),
      )}
    </div>
  )
}

type MathAnswerInputProps = {
  value: string
  onChange: (value: string) => void
  disabled?: boolean
  variant?: "fill" | "short"
  placeholder?: string
  className?: string
  compact?: boolean
  "aria-label"?: string
}

export function MathAnswerInput({
  value,
  onChange,
  disabled = false,
  variant = "fill",
  placeholder = "点击输入公式或答案",
  className,
  compact = false,
  "aria-label": ariaLabel,
}: MathAnswerInputProps) {
  const ref = useRef<MathfieldElement | null>(null)
  const textAreaRef = useRef<HTMLTextAreaElement | null>(null)
  const lastEmitted = useRef(value)
  const editorId = useId()
  /** 默认看排版预览（与算式栏同款 MathLive）；点「编辑文字」才进 textarea */
  const [shortEditing, setShortEditing] = useState(() => !value.trim())

  useEffect(() => {
    const mf = ref.current
    if (!mf) return

    configureStuAIMathKeyboard()
    mf.mathVirtualKeyboardPolicy = "auto"
    mf.smartMode = true
    mf.readOnly = disabled
    const handleFocus = () => {
      if (disabled) return
      ;(window as MathVirtualKeyboardHost).mathVirtualKeyboard?.show?.({ animate: true })
    }
    mf.addEventListener("focusin", handleFocus)
    try {
      mf.placeholder = variant === "short" ? "输入算式后插入到答案" : placeholder
    } catch {
      /* older builds */
    }
    return () => mf.removeEventListener("focusin", handleFocus)
  }, [disabled, placeholder, variant])

  useEffect(() => {
    if (variant === "short") return
    const mf = ref.current
    if (!mf) return
    if (value === lastEmitted.current) return
    lastEmitted.current = value
    const bare = stripOuterDollars(value || "")
    try {
      mf.setValue(bare, { silenceNotifications: true })
    } catch {
      mf.value = bare
    }
  }, [value, variant])

  useEffect(() => {
    if (variant === "short") return
    const mf = ref.current
    if (!mf) return

    const handleInput = () => {
      let latex = ""
      try {
        latex = (mf.getValue("latex-expanded") || "").trim()
      } catch {
        /* older mathlive */
      }
      if (!latex) latex = (mf.getValue("latex") || mf.getValue() || "").trim()
      const next = latex ? toInlineLatexSnippet(latex) : ""
      lastEmitted.current = next
      onChange(next)
    }

    mf.addEventListener("input", handleInput)
    return () => mf.removeEventListener("input", handleInput)
  }, [onChange, variant])

  const readComposerLatex = () => {
    const mf = ref.current
    if (!mf) return ""
    try {
      const expanded = (mf.getValue("latex-expanded") || "").trim()
      if (expanded) return expanded
    } catch {
      /* older mathlive */
    }
    return (mf.getValue("latex") || mf.getValue() || "").trim()
  }

  const insertFormulaIntoAnswer = () => {
    const snippet = toInlineLatexSnippet(readComposerLatex())
    if (!snippet) return

    const textarea = textAreaRef.current
    const start = textarea?.selectionStart ?? value.length
    const end = textarea?.selectionEnd ?? value.length
    const needsSpaceBefore = start > 0 && !/\s$/.test(value.slice(0, start))
    const needsSpaceAfter = end < value.length && !/^\s/.test(value.slice(end))
    const padded = `${needsSpaceBefore ? " " : ""}${snippet}${needsSpaceAfter ? " " : ""}`
    const next = `${value.slice(0, start)}${padded}${value.slice(end)}`

    onChange(next)
    setShortEditing(false)

    const mf = ref.current
    if (mf) {
      try {
        mf.setValue("", { silenceNotifications: true })
      } catch {
        mf.value = ""
      }
    }
  }

  if (variant === "short") {
    const hasContent = Boolean(value.trim())
    const showPreview = hasContent && (disabled || !shortEditing)

    return (
      <div
        className={cn(
          "overflow-hidden rounded-2xl border border-slate-200 bg-white transition focus-within:border-sky-300 focus-within:ring-4 focus-within:ring-sky-100",
          disabled && "opacity-80",
          className,
        )}
      >
        {showPreview ? (
          <button
            type="button"
            onClick={() => {
              if (disabled) return
              setShortEditing(true)
              window.requestAnimationFrame(() => {
                const el = textAreaRef.current
                if (!el) return
                el.focus()
                const len = el.value.length
                el.setSelectionRange(len, len)
              })
            }}
            disabled={disabled}
            className="block min-h-[168px] w-full px-4 py-3 text-left outline-none disabled:cursor-default"
            aria-label={disabled ? "已提交的答案" : "点击编辑答案"}
          >
            <MathLiveAnswerPreview value={value} />
          </button>
        ) : (
          <textarea
            id={editorId}
            aria-label={ariaLabel}
            ref={textAreaRef}
            value={value}
            onChange={(event) => onChange(event.target.value)}
            onBlur={() => {
              if (value.trim()) setShortEditing(false)
            }}
            disabled={disabled}
            placeholder={placeholder}
            rows={7}
            className="block min-h-[168px] w-full resize-y bg-transparent px-4 py-3 text-[1.05rem] leading-7 text-slate-800 outline-none placeholder:text-slate-400 disabled:cursor-not-allowed"
          />
        )}
        <div className="flex flex-col gap-2 border-t border-slate-100 bg-slate-50/80 px-3 py-3 sm:flex-row sm:items-center">
          <label className="flex min-h-[48px] min-w-0 flex-1 items-center gap-2 rounded-xl border border-slate-200 bg-white px-3 text-sm text-slate-500 focus-within:border-sky-300">
            <span className="shrink-0 font-medium text-slate-600">算式</span>
            <math-field
              aria-label="算式输入"
              ref={ref}
              className="math-answer-field block min-h-[40px] min-w-0 flex-1 text-slate-800 outline-none"
              style={{
                fontSize: "1.05rem",
                display: "block",
                width: "100%",
              }}
            />
          </label>
          <button
            type="button"
            onClick={insertFormulaIntoAnswer}
            disabled={disabled}
            className="inline-flex h-11 shrink-0 items-center justify-center rounded-xl bg-slate-900 px-4 text-sm font-semibold text-white transition hover:bg-slate-800 disabled:cursor-not-allowed disabled:bg-slate-300"
          >
            插入算式
          </button>
        </div>
      </div>
    )
  }

  if (compact) {
    return (
      <span
        className={cn(
          "mx-1 inline-flex min-w-[8rem] max-w-[18rem] overflow-hidden rounded-xl border border-slate-200 bg-white align-middle transition focus-within:border-sky-300 focus-within:ring-4 focus-within:ring-sky-100",
          disabled && "opacity-80",
          className,
        )}
      >
        <math-field
          aria-label={ariaLabel}
          ref={ref}
          className="math-answer-field block min-h-[42px] w-full px-3 py-2 text-center text-slate-800 outline-none"
          style={{
            fontSize: "1rem",
            display: "block",
            width: "100%",
          }}
        />
      </span>
    )
  }

  return (
    <div
      className={cn(
        "overflow-hidden rounded-2xl border border-slate-200 bg-slate-50 transition focus-within:border-sky-300 focus-within:bg-white focus-within:ring-4 focus-within:ring-sky-100",
        disabled && "opacity-80",
        className,
      )}
    >
      <math-field
        aria-label={ariaLabel}
        ref={ref}
        className="math-answer-field block min-h-[52px] w-full px-4 py-3 text-slate-800 outline-none"
        style={{
          fontSize: "1.05rem",
          display: "block",
          width: "100%",
        }}
      />
      <p className="border-t border-slate-100 px-4 py-1.5 text-[11px] text-slate-400">
        支持公式键盘；提交后展示与此处同一套排版
      </p>
    </div>
  )
}

/** 供掌握度复习 / 题干外的「上次错答」等处复用，与输入框同款 MathLive 排版 */
export function MathLiveAnswerPreviewView({
  value,
  className,
}: {
  value: string
  className?: string
}) {
  return <MathLiveAnswerPreview value={value} className={className} />
}

import { Fragment, useMemo } from "react"

import { MathAnswerInput } from "@/components/exercise/MathAnswerInput"
import InlineLatex from "@/components/ui/InlineLatex"
import { cn } from "@/lib/utils"

/** 与练习会话一致：连续下划线或方框视为空 */
export const FILL_BLANK_RE = /_{3,}|□+/g

export function countFillBlanks(stem: string): number {
  return (stem.match(FILL_BLANK_RE) || []).length
}

/** 多空答案统一序列化，便于判分与参考答案对齐 */
export function joinFillBlankAnswers(parts: string[]): string {
  return parts
    .map((part) => part.trim())
    .filter(Boolean)
    .join(" × ")
}

export function splitFillBlankAnswers(value: string, blankCount: number): string[] {
  if (blankCount <= 1) return [value || ""]
  const raw = (value || "").trim()
  if (!raw) return Array.from({ length: blankCount }, () => "")
  const parts = raw
    .split(/\s*[×*xX;；,，/|]\s*|和|与/)
    .map((part) => part.trim())
    .filter(Boolean)
  const next = Array.from({ length: blankCount }, (_, index) => parts[index] || "")
  // 若无法拆开且只有一段，放进第一空，其余留空
  if (parts.length === 1 && blankCount > 1) {
    next[0] = parts[0]
  }
  return next
}

type FillBlankStemInputProps = {
  stem: string
  value: string
  onChange: (value: string) => void
  disabled?: boolean
  className?: string
  /** 题干字号/颜色等 */
  stemClassName?: string
  /** 题干已在外部展示时，只渲染答题框 */
  inputOnly?: boolean
}

/**
 * 多空填空：题干里每个空白处嵌一个输入框，避免「一个框里该写成 0.65;3.9 还是 0.65×3.9」的歧义。
 */
export function FillBlankStemInput({
  stem,
  value,
  onChange,
  disabled = false,
  className,
  stemClassName,
  inputOnly = false,
}: FillBlankStemInputProps) {
  const parts = useMemo(() => stem.split(FILL_BLANK_RE), [stem])
  const blankCount = Math.max(0, parts.length - 1)
  const values = useMemo(() => splitFillBlankAnswers(value, Math.max(blankCount, 1)), [value, blankCount])
  const stemTextClass = cn(
    "text-lg leading-8 text-slate-900 whitespace-pre-wrap sm:text-[19px] sm:leading-9",
    stemClassName,
  )

  if (inputOnly || blankCount <= 0) {
    return (
      <div className={cn("space-y-3", className)}>
        {!inputOnly && stem.trim() ? (
          <p className={stemTextClass}>
            <InlineLatex text={stem} />
          </p>
        ) : null}
        <MathAnswerInput
          value={value}
          onChange={onChange}
          disabled={disabled}
          variant="fill"
          placeholder="在此填写答案（可用公式键盘）…"
        />
      </div>
    )
  }

  const updateAt = (index: number, nextValue: string) => {
    const next = [...values]
    next[index] = nextValue
    onChange(blankCount === 1 ? nextValue : joinFillBlankAnswers(next))
  }

  return (
    <div className={cn("space-y-3", className)}>
      <div className={cn(stemTextClass, "leading-9")}>
        {parts.map((part, index) => (
          <Fragment key={`blank-part-${index}`}>
            {part ? (
              <span className="whitespace-pre-wrap">
                <InlineLatex text={part} />
              </span>
            ) : null}
            {index < blankCount ? (
              <MathAnswerInput
                aria-label={blankCount === 1 ? "填空答案" : `第 ${index + 1} 空`}
                value={values[index] || ""}
                onChange={(nextValue) => updateAt(index, nextValue)}
                disabled={disabled}
                compact
                className="mx-1 min-w-[7.5rem] max-w-[14rem] align-middle"
              />
            ) : null}
          </Fragment>
        ))}
      </div>
      {blankCount > 1 ? (
        <p className="text-xs leading-5 text-slate-500">
          共 {blankCount} 个空，请按空分别填写；每个空填一个数即可，不必写成整条算式。
        </p>
      ) : null}
    </div>
  )
}

/** 参考答案展示：多空时分空列出，避免只显示「0.65×3.9」造成格式误解 */
export function formatFillBlankAnswerKey(answerKey: unknown, stem = ""): string {
  const blankCount = countFillBlanks(stem)
  if (Array.isArray(answerKey)) {
    return answerKey
      .map((item, index) => `第${index + 1}空：${String(item)}`)
      .join("；")
  }
  const raw = String(answerKey ?? "").trim()
  if (!raw) return ""
  if (blankCount <= 1) return raw
  const parts = splitFillBlankAnswers(raw, blankCount)
  if (parts.filter(Boolean).length >= 2) {
    return parts.map((item, index) => `第${index + 1}空：${item || "（可合理即可）"}`).join("；")
  }
  return `${raw}（按空分别填写即可，写法不唯一）`
}

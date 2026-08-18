import { useEffect, useMemo, useState } from "react"
import { useNavigate, useParams } from "react-router-dom"
import {
  ArrowLeft,
  BookOpenCheck,
  CheckCircle2,
  Code2,
  HelpCircle,
  Lightbulb,
  ListChecks,
  LockKeyhole,
  Loader2,
  Paperclip,
  PenLine,
  PencilRuler,
  RefreshCw,
  Sparkles,
  PenSquare,
  ToggleLeft,
  XCircle,
} from "lucide-react"

import { toast } from "sonner"

import { API_BASE_URL, api, getApiErrorMessage } from "@/lib/api"
import type { CourseChapterDetail, CourseExercise, CourseSummary } from "@/lib/backendTypes"
import axios from "axios"
import { navigatePush, navigateUp } from "@/lib/navigateBack"
import { softWrapAnswer } from "@/lib/plainMath"
import { prepareChapterMarkdownMath } from "@/lib/chapterMath"
import { cn } from "@/lib/utils"
import { MathAnswerInput, MathLiveAnswerPreviewView } from "@/components/exercise/MathAnswerInput"
import { FillBlankStemInput, formatFillBlankAnswerKey } from "@/components/exercise/FillBlankStemInput"
import { ConfirmDialog } from "@/components/ConfirmDialog"
import { ChapterMathExperiments } from "@/components/learning/ChapterMathExperiments"
import { MarkdownWithMathLive } from "@/components/ui/MarkdownWithMathLive"
import { useAuthStore } from "@/stores/auth"
import { useChatStore } from "@/stores/chat"

type AnswerMap = Record<string, string>
type SubmittedMap = Record<string, boolean>
type ResultMap = Record<
  string,
  { is_correct: boolean | null; score?: number | null; feedback?: string | null; grading_method?: string | null }
>
type AttachmentMap = Record<string, { urls: string[]; ocrText: string }>

const AI_GRADED_TYPES = new Set(["short_answer", "essay", "drawing", "coding"])

const TYPE_META: Record<
  string,
  { label: string; accent: string; icon: typeof PenLine }
> = {
  mcq: { label: "选择题", accent: "bg-sky-50 text-sky-700 border-sky-100", icon: ListChecks },
  mcq_multi: { label: "多选题", accent: "bg-indigo-50 text-indigo-700 border-indigo-100", icon: ListChecks },
  true_false: { label: "判断题", accent: "bg-teal-50 text-teal-700 border-teal-100", icon: ToggleLeft },
  fill_blank: { label: "填空题", accent: "bg-violet-50 text-violet-700 border-violet-100", icon: PenSquare },
  short_answer: { label: "简答题", accent: "bg-amber-50 text-amber-700 border-amber-100", icon: PenLine },
  essay: { label: "论述题", accent: "bg-rose-50 text-rose-700 border-rose-100", icon: HelpCircle },
  drawing: { label: "画图题", accent: "bg-emerald-50 text-emerald-700 border-emerald-100", icon: PencilRuler },
  coding: { label: "编程题", accent: "bg-slate-100 text-slate-700 border-slate-200", icon: Code2 },
}

/** 与后端 EXERCISE_TYPE_ORDER 对齐 */
const TYPE_ORDER = [
  "mcq",
  "mcq_multi",
  "true_false",
  "fill_blank",
  "short_answer",
  "essay",
  "drawing",
  "coding",
] as const

function clampDifficulty(level: number | undefined | null) {
  const n = Number(level || 1)
  if (n <= 1) return 1
  if (n === 2) return 2
  return 3
}

/** 过滤历史占位/空壳题，不假设数组固定长度 */
function isPlaceholderOrShellExercise(exercise: CourseExercise): boolean {
  const stem = (exercise.stem || "").trim()
  if (!stem) return true
  if (/^【[^】]{0,24}补\d+】/.test(stem)) return true
  if (/结合[「『《].{0,40}[」』》].{0,12}完成本题练习/.test(stem)) return true
  if (/请完成一道与.{0,40}相关的练习/.test(stem)) return true
  return false
}

type PartialPracticeExercise = {
  item_type?: string
  stem?: string
  options?: CourseExercise["options"]
  answer_key?: CourseExercise["answer_key"]
  rubric?: string | null
  hints?: string[]
  difficulty?: number
  explanation?: string
}

type QuotaFailState = {
  mode: "chapter" | "practice"
  message: string
  hint?: string
  partialCount: number
  exercises: PartialPracticeExercise[]
  chapterContentSaved?: boolean
}

function extractQuotaFailDetail(
  err: unknown,
  mode: "chapter" | "practice",
): QuotaFailState | null {
  if (!axios.isAxiosError(err) || err.response?.status !== 422) return null
  const data = err.response.data as { detail?: unknown } | undefined
  const detail = data?.detail
  if (!detail || typeof detail !== "object" || Array.isArray(detail)) return null
  const payload = detail as {
    code?: string
    message?: string
    hint?: string
    exercises?: PartialPracticeExercise[]
    partial_count?: number
    chapter_content_saved?: boolean
  }
  const message = typeof payload.message === "string" ? payload.message : ""
  const isQuota =
    payload.code === "exercise_quota_insufficient" ||
    message.includes("部分题型题目生成数量不足")
  if (!isQuota) return null
  const exercises = Array.isArray(payload.exercises) ? payload.exercises : []
  return {
    mode,
    message: message || "部分题型题目生成数量不足，建议调整章节范围后重新生成",
    hint:
      typeof payload.hint === "string"
        ? payload.hint
        : "可重新生成（严格配额），或使用已生成的有效题目（宽松保存，不强制补齐）。",
    partialCount:
      typeof payload.partial_count === "number" ? payload.partial_count : exercises.length,
    exercises,
    chapterContentSaved: Boolean(payload.chapter_content_saved),
  }
}

function sortExercisesByType(exercises: CourseExercise[]) {
  return [...exercises].sort((a, b) => {
    const ia = TYPE_ORDER.indexOf(a.item_type as (typeof TYPE_ORDER)[number])
    const ib = TYPE_ORDER.indexOf(b.item_type as (typeof TYPE_ORDER)[number])
    const ra = ia === -1 ? TYPE_ORDER.length : ia
    const rb = ib === -1 ? TYPE_ORDER.length : ib
    if (ra !== rb) return ra - rb
    const da = clampDifficulty(a.difficulty)
    const db = clampDifficulty(b.difficulty)
    if (da !== db) return da - db
    return (a.order_index ?? 0) - (b.order_index ?? 0)
  })
}

function optionLabel(option: NonNullable<CourseExercise["options"]>[number], index: number) {
  return option.label || option.key || String.fromCharCode(65 + index)
}

function stringifyAnswer(answer: unknown) {
  if (answer === null || answer === undefined) return ""
  if (Array.isArray(answer)) return answer.map((item, index) => `第${index + 1}空：${String(item)}`).join("；")
  if (typeof answer === "object") return JSON.stringify(answer)
  return String(answer)
}

function normalizeAnswerText(raw: string) {
  return raw
    .trim()
    .toLowerCase()
    .replace(/\$+/g, "")
    .replace(/\\left|\\right/g, "")
    .replace(/\\frac\s*\{([^}]*)\}\s*\{([^}]*)\}/g, "($1)/($2)")
    .replace(/\\div/g, "/")
    .replace(/\\times|\\cdot/g, "*")
    .replace(/\\/g, "")
    .replace(/\s+/g, "")
}

function difficultyMeta(level: number) {
  if (level <= 1) return { label: "基础", className: "bg-sky-50 text-sky-700 border-sky-100" }
  if (level === 2) return { label: "进阶", className: "bg-amber-50 text-amber-700 border-amber-100" }
  return { label: "挑战", className: "bg-rose-50 text-rose-700 border-rose-100" }
}

function isAnswerCorrect(exercise: CourseExercise, value: string) {
  const normalized = normalizeAnswerText(value)
  if (!normalized) return false

  const correctOption = exercise.options?.find((option) => option.is_correct)
  const answer =
    exercise.answer_key ??
    (correctOption ? optionLabel(correctOption, exercise.options?.indexOf(correctOption) ?? 0) : "")

  const splitParts = (raw: string) =>
    raw
      .split(/\s*[×*xX;；,，/|]\s*|和|与/)
      .map((part) => part.trim())
      .filter(Boolean)

  if (Array.isArray(answer)) {
    const responseParts = splitParts(value)
    if (responseParts.length === answer.length) {
      return responseParts.every(
        (part, index) => normalizeAnswerText(part) === normalizeAnswerText(String(answer[index])),
      )
    }
    return answer.some((item) => normalizeAnswerText(String(item)) === normalized)
  }

  const answerText = normalizeAnswerText(String(answer))
  if (!answerText) return false

  if (exercise.item_type !== "mcq") {
    const responseParts = splitParts(value)
    const answerParts = splitParts(String(answer))
    if (responseParts.length >= 2 && responseParts.length === answerParts.length) {
      return responseParts.every(
        (part, index) => normalizeAnswerText(part) === normalizeAnswerText(answerParts[index] || ""),
      )
    }
    if (normalized === answerText) return true
    if (normalized.length >= 4 && (answerText.includes(normalized) || normalized.includes(answerText))) {
      return true
    }
    return false
  }

  return answerText === normalized
}

function ExerciseBlock({
  index,
  exercise,
  answer,
  submitted,
  submitting,
  result,
  attachments,
  onAnswer,
  onSubmit,
  onReset,
  onUpload,
}: {
  index: number
  exercise: CourseExercise
  answer: string
  submitted: boolean
  submitting?: boolean
  result?: ResultMap[string]
  attachments?: { urls: string[]; ocrText: string }
  onAnswer: (value: string) => void
  onSubmit: () => void
  onReset: () => void
  onUpload: (file: File) => Promise<void>
}) {
  const correct = submitted ? (result?.is_correct ?? null) : null
  const isMulti = exercise.item_type === "mcq_multi"
  const isChoice =
    (exercise.item_type === "mcq" || exercise.item_type === "true_false" || isMulti) &&
    !!exercise.options?.length
  const isFillBlank = exercise.item_type === "fill_blank"
  const isOpen = AI_GRADED_TYPES.has(exercise.item_type) || exercise.item_type === "drawing"
  const needsTextInput = !isChoice
  const typeMeta = TYPE_META[exercise.item_type] || TYPE_META.short_answer
  const TypeIcon = typeMeta.icon
  const difficulty = difficultyMeta(clampDifficulty(exercise.difficulty))
  const selectedLabels = new Set(
    answer
      .split(/[\s,，、;；|/]+/)
      .map((s) => s.trim().toUpperCase())
      .filter(Boolean),
  )
  const canSubmit = Boolean(answer.trim() || (attachments?.urls?.length ?? 0) > 0)

  const toggleMulti = (label: string) => {
    if (submitted) return
    const next = new Set(selectedLabels)
    if (next.has(label)) next.delete(label)
    else next.add(label)
    onAnswer(Array.from(next).sort().join(","))
  }

  return (
    <article
      id={`exercise-${exercise.id}`}
      className="overflow-hidden rounded-2xl border border-slate-200/90 bg-white shadow-[0_18px_40px_-28px_rgba(15,23,42,0.45)]"
    >
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 bg-[linear-gradient(180deg,#f8fafc,white)] px-5 py-3.5">
        <div className="flex flex-wrap items-center gap-2">
          <span className="inline-flex h-7 min-w-7 items-center justify-center rounded-lg bg-slate-900 px-2 text-xs font-bold text-white">
            {index}
          </span>
          <span className={cn("inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-[11px] font-semibold", typeMeta.accent)}>
            <TypeIcon className="h-3.5 w-3.5" />
            {typeMeta.label}
          </span>
          <span className={cn("inline-flex items-center rounded-full border px-2.5 py-1 text-[11px] font-semibold", difficulty.className)}>
            {difficulty.label}
          </span>
          {isOpen ? (
            <span className="inline-flex items-center rounded-full border border-violet-100 bg-violet-50 px-2.5 py-1 text-[11px] font-semibold text-violet-700">
              AI 判分
            </span>
          ) : null}
          {exercise.explanation ? (
            <span className="inline-flex items-center rounded-full border border-emerald-100 bg-emerald-50 px-2.5 py-1 text-[11px] font-semibold text-emerald-700">
              含题解
            </span>
          ) : null}
        </div>
        {submitted && (
          <span
            className={cn(
              "inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-semibold",
              correct === true && "bg-emerald-50 text-emerald-700",
              correct === false && "bg-rose-50 text-rose-600",
              correct == null && "bg-slate-100 text-slate-600",
            )}
          >
            {correct === true ? <CheckCircle2 className="h-3.5 w-3.5" /> : null}
            {correct === false ? <XCircle className="h-3.5 w-3.5" /> : null}
            {correct === true ? "回答正确" : correct === false ? "再看一看" : "已记录"}
            {typeof result?.score === "number" ? ` · ${result.score}分` : ""}
          </span>
        )}
      </div>

      <div className="px-5 py-5">
        {!isFillBlank ? (
              <div className="text-lg leading-8 text-slate-900 sm:text-[19px] sm:leading-9">
            <MathLiveAnswerPreviewView
              value={prepareChapterMarkdownMath(softWrapAnswer(exercise.stem))}
            />
          </div>
        ) : null}

        {isChoice ? (
          <div className={cn("grid gap-2.5", !isFillBlank && "mt-5")}>
            {exercise.options!.map((option, optionIndex) => {
              const label = optionLabel(option, optionIndex)
              const selected = isMulti ? selectedLabels.has(label.toUpperCase()) : answer === label
              const showCorrect = submitted && !!option.is_correct
              const showWrong = submitted && selected && !option.is_correct
              return (
                <button
                  key={`${exercise.id}-${label}`}
                  type="button"
                  onClick={() => {
                    if (submitted) return
                    if (isMulti) toggleMulti(label.toUpperCase())
                    else onAnswer(label)
                  }}
                  disabled={submitted}
                  className={cn(
                    "flex items-start gap-3 rounded-2xl border px-4 py-3.5 text-left text-base transition",
                    showCorrect && "border-emerald-300 bg-emerald-50 text-emerald-950",
                    showWrong && "border-rose-300 bg-rose-50 text-rose-900",
                    !showCorrect &&
                      !showWrong &&
                      selected &&
                      "border-sky-300 bg-sky-50 text-sky-950 shadow-[0_0_0_3px_rgba(14,165,233,0.12)]",
                    !showCorrect &&
                      !showWrong &&
                      !selected &&
                      "border-slate-200 bg-white text-slate-700 hover:border-slate-300 hover:bg-slate-50",
                    submitted && "cursor-default",
                  )}
                >
                  <span
                    className={cn(
                      "mt-0.5 flex h-7 w-7 flex-shrink-0 items-center justify-center rounded-xl text-xs font-bold",
                      selected || showCorrect ? "bg-slate-900 text-white" : "bg-slate-100 text-slate-600",
                    )}
                  >
                    {label}
                  </span>
                  <span className="leading-7">
                    <MathLiveAnswerPreviewView value={prepareChapterMarkdownMath(option.text)} />
                  </span>
                </button>
              )
            })}
          </div>
        ) : needsTextInput ? (
          <div className={cn(isFillBlank ? "" : "mt-5")}>
            {isFillBlank ? (
              <FillBlankStemInput
                stem={exercise.stem}
                value={answer}
                onChange={onAnswer}
                disabled={submitted}
              />
            ) : (
              <MathAnswerInput
                value={answer}
                onChange={onAnswer}
                disabled={submitted}
                variant="short"
                placeholder={
                  exercise.item_type === "coding"
                    ? "粘贴代码或写出算法步骤…"
                    : exercise.item_type === "drawing"
                      ? "可简要说明画图要点，或直接上传手写/画图照片…"
                      : "分点作答，可输入公式与关键步骤；也可上传手写照片…"
                }
              />
            )}
          </div>
        ) : null}

        {!isChoice ? (
          <div className="mt-4 space-y-2">
            <label
              className={cn(
                "inline-flex h-10 cursor-pointer items-center gap-2 rounded-xl border border-dashed border-slate-300 bg-slate-50 px-4 text-sm font-medium text-slate-700 hover:bg-white",
                submitted && "pointer-events-none opacity-60",
              )}
            >
              <Paperclip className="h-4 w-4" />
              上传附件 / 拍照
              <input
                type="file"
                accept="image/*"
                capture="environment"
                className="hidden"
                disabled={submitted || submitting}
                onChange={(e) => {
                  const file = e.target.files?.[0]
                  if (file) void onUpload(file)
                  e.target.value = ""
                }}
              />
            </label>
            {attachments?.urls?.length ? (
              <div className="flex flex-wrap gap-2">
                {attachments.urls.map((url) => (
                  <a
                    key={url}
                    href={`${API_BASE_URL}${url}`}
                    target="_blank"
                    rel="noreferrer"
                    className="block overflow-hidden rounded-xl border border-slate-200"
                  >
                    <img src={`${API_BASE_URL}${url}`} alt="作答附件" className="h-24 w-auto object-cover" />
                  </a>
                ))}
              </div>
            ) : null}
            {attachments?.ocrText ? (
              <p className="rounded-xl bg-slate-50 px-3 py-2 text-xs leading-5 text-slate-500">
                已识别手写文字：{attachments.ocrText.slice(0, 120)}
                {attachments.ocrText.length > 120 ? "…" : ""}
              </p>
            ) : null}
          </div>
        ) : null}

        <div className="mt-5 flex flex-wrap items-center gap-3">
          {!submitted ? (
            <button
              type="button"
              onClick={onSubmit}
              disabled={!canSubmit || submitting}
              className="inline-flex h-10 items-center justify-center gap-2 rounded-xl bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800 disabled:cursor-not-allowed disabled:bg-slate-200 disabled:text-slate-400"
            >
              {submitting ? <Loader2 className="h-4 w-4 animate-spin" /> : null}
              {submitting ? (isOpen ? "AI 判分中…" : "提交中…") : "提交答案"}
            </button>
          ) : (
            <button
              type="button"
              onClick={onReset}
              className="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-600 transition hover:bg-slate-50"
            >
              查看本题
            </button>
          )}
          {exercise.hints?.[0] && (
            <span className="inline-flex max-w-full items-start gap-1.5 rounded-xl bg-amber-50 px-3 py-2 text-xs leading-5 text-amber-800">
              <Lightbulb className="mt-0.5 h-3.5 w-3.5 flex-shrink-0 text-amber-500" />
              <span>提示：{exercise.hints[0]}</span>
            </span>
          )}
        </div>

        {submitted && (
          <div className="mt-5 space-y-3 rounded-2xl border border-slate-100 bg-slate-50/90 px-4 py-4 text-sm leading-7 text-slate-600">
            {result?.feedback ? (
              <div className="rounded-xl border border-violet-100 bg-violet-50/80 px-3 py-3">
                <p className="font-semibold text-violet-900">AI 评语</p>
                <p className="mt-1.5 whitespace-pre-wrap text-violet-950/90">{result.feedback}</p>
              </div>
            ) : null}
            <div>
              <p className="font-semibold text-slate-800">参考答案</p>
              <p className="mt-1.5 whitespace-pre-wrap text-slate-700">
                {(() => {
                  const reveal = isFillBlank
                    ? formatFillBlankAnswerKey(exercise.answer_key, exercise.stem)
                    : stringifyAnswer(exercise.answer_key)
                  if (!reveal) return "（见题解）"
                  return (
                    <MathLiveAnswerPreviewView
                      value={prepareChapterMarkdownMath(softWrapAnswer(reveal))}
                    />
                  )
                })()}
              </p>
            </div>
            {exercise.explanation ? (
              <div className="rounded-xl border border-emerald-100 bg-emerald-50/70 px-3 py-3">
                <p className="font-semibold text-emerald-900">题解</p>
                <div className="mt-1.5 text-emerald-900/90">
                  <MathLiveAnswerPreviewView
                    value={prepareChapterMarkdownMath(softWrapAnswer(exercise.explanation))}
                  />
                </div>
              </div>
            ) : null}
            {exercise.rubric ? (
              <div>
                <p className="font-semibold text-slate-800">评分标准</p>
                <div className="mt-1.5 text-slate-700">
                  <MathLiveAnswerPreviewView
                    value={prepareChapterMarkdownMath(
                      softWrapAnswer(stringifyAnswer(exercise.rubric)),
                    )}
                  />
                </div>
              </div>
            ) : null}
          </div>
        )}
      </div>
    </article>
  )
}

export default function ChapterDetail() {
  const { courseId, chapterId } = useParams<{ courseId: string; chapterId: string }>()
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"
  const setLearningContext = useChatStore((s) => s.setLearningContext)
  const [chapter, setChapter] = useState<CourseChapterDetail | null>(null)
  const [courseTitle, setCourseTitle] = useState<string>("")
  const [answers, setAnswers] = useState<AnswerMap>({})
  const [submitted, setSubmitted] = useState<SubmittedMap>({})
  const [results, setResults] = useState<ResultMap>({})
  const [attachments, setAttachments] = useState<AttachmentMap>({})
  const [submittingId, setSubmittingId] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [rewriteMode, setRewriteMode] = useState<"chapter" | "practice" | null>(null)
  const [rewriteConfirmMode, setRewriteConfirmMode] = useState<"chapter" | "practice" | null>(null)
  const [rewriteMessage, setRewriteMessage] = useState<string | null>(null)
  const [rewriteError, setRewriteError] = useState<string | null>(null)
  const [quotaFail, setQuotaFail] = useState<QuotaFailState | null>(null)
  const [reviewHint, setReviewHint] = useState<string | null>(null)
  const [reextracting, setReextracting] = useState(false)
  const [acceptingPartial, setAcceptingPartial] = useState(false)

  const runReextractTextbook = async () => {
    if (!courseId || reextracting || rewriteMode) return
    setReextracting(true)
    setRewriteError(null)
    setQuotaFail(null)
    setRewriteMessage("正在用 MinerU/OCR 重新提取教材（大 PDF 可能需要 5–15 分钟，请勿关闭本页）…")
    try {
      const { data } = await api.post<{
        message?: string
        char_count?: number
        content_origin?: CourseChapterDetail["content_origin"]
        source_extraction?: {
          char_count?: number
          files?: Array<{
            file?: string
            engine?: string
            used_ocr?: boolean
            mineru_fallback?: string
            error?: string
          }>
        }
      }>(`/api/courses/${courseId}/reextract-textbook`, null, { timeout: 900000 })
      const { data: chapterData } = await api.get<CourseChapterDetail>(
        `/api/courses/${courseId}/chapters/${chapterId}`,
        { params: { _ts: Date.now() } },
      )
      setChapter(chapterData)
      const chars = typeof data.char_count === "number" ? data.char_count : chapterData.content_origin?.char_count
      const engines = (data.source_extraction?.files || [])
        .map((f) => f.engine)
        .filter((e): e is string => Boolean(e))
      const engineLabel = engines.length ? engines.join("、") : null
      const mineruFallback = (data.source_extraction?.files || []).find((f) => f.mineru_fallback)
        ?.mineru_fallback
      const parts = [
        chars ? `约 ${chars} 字` : null,
        engineLabel ? `引擎：${engineLabel}` : null,
      ].filter(Boolean)
      let msg =
        parts.length > 0
          ? `教材已重新提取（${parts.join(" · ")}）。可继续点「仅重写练习」。`
          : data.message || "教材已重新提取。可继续点「仅重写练习」。"
      if (mineruFallback) {
        msg += `（MinerU 失败已回退：${mineruFallback.slice(0, 80)}）`
      }
      setRewriteMessage(msg)
    } catch (err) {
      setRewriteError(getApiErrorMessage(err))
      setRewriteMessage(null)
    } finally {
      setReextracting(false)
    }
  }

  const runLivingBlock = async (mode: "chapter" | "practice") => {
    if (!courseId || !chapterId || rewriteMode) return

    setRewriteMode(mode)
    setRewriteError(null)
    setQuotaFail(null)
    setRewriteMessage(mode === "chapter" ? "正在重写本章精讲与练习…" : "正在重写本章练习…")
    try {
      const path =
        mode === "chapter"
          ? `/api/courses/${courseId}/chapters/${chapterId}/regenerate-exercises`
          : `/api/courses/${courseId}/chapters/${chapterId}/regenerate-practice`
      const { data } = await api.post<CourseChapterDetail>(path, null, {
        timeout: 180000,
        params: { quota_mode: "strict" },
      })
      setChapter(data)
      setAnswers({})
      setSubmitted({})
      setResults({})
      setAttachments({})
      setQuotaFail(null)
      setRewriteMessage(mode === "chapter" ? "本章已重写完成" : "本章练习已更新")
    } catch (err) {
      const fail = extractQuotaFailDetail(err, mode)
      if (fail) {
        setQuotaFail(fail)
        setRewriteError(null)
        // 精讲可能已落库：立刻刷新本章，避免用户以为「重写没变化」
        if (fail.chapterContentSaved && courseId && chapterId) {
          try {
            const { data: chapterData } = await api.get<CourseChapterDetail>(
              `/api/courses/${courseId}/chapters/${chapterId}`,
              { params: { _ts: Date.now() } },
            )
            setChapter(chapterData)
          } catch {
            // ignore refresh failure; 用户仍可手动刷新
          }
        }
      } else {
        setRewriteError(getApiErrorMessage(err))
        setQuotaFail(null)
      }
      setRewriteMessage(null)
    } finally {
      setRewriteMode(null)
    }
  }

  const acceptPartialExercises = async () => {
    if (!courseId || !chapterId || !quotaFail || acceptingPartial || rewriteMode) return
    if (!quotaFail.exercises.length) {
      setRewriteError("当前没有可保存的有效题目，请调整章节范围后重新生成。")
      return
    }
    setAcceptingPartial(true)
    setRewriteError(null)
    try {
      const { data } = await api.post<CourseChapterDetail>(
        `/api/courses/${courseId}/chapters/${chapterId}/accept-practice`,
        { exercises: quotaFail.exercises },
        { timeout: 60000 },
      )
      setChapter(data)
      setAnswers({})
      setSubmitted({})
      setResults({})
      setAttachments({})
      setQuotaFail(null)
      setRewriteMessage(
        `已按宽松模式保存 ${data.exercises?.length ?? quotaFail.partialCount} 道有效题目（未强制补齐配额）。`,
      )
    } catch (err) {
      setRewriteError(getApiErrorMessage(err))
    } finally {
      setAcceptingPartial(false)
    }
  }

  useEffect(() => {
    if (!courseId || !chapter) {
      return
    }
    setLearningContext({
      courseId,
      chapterTitle: chapter.title,
      chapterSummary: chapter.summary || undefined,
      subject: "班级课程",
    })
    return () => setLearningContext(null)
  }, [chapter, courseId, setLearningContext])

  useEffect(() => {
    if (!courseId || !chapterId) return
    let cancelled = false
    setLoading(true)
    setError(null)
    setAnswers({})
    setSubmitted({})
    setResults({})
    setAttachments({})

    Promise.all([
      api.get<CourseChapterDetail>(`/api/courses/${courseId}/chapters/${chapterId}`, {
        params: { _ts: Date.now() },
      }),
      api.get<{
        attempts: Array<{
          exercise_id: string
          response?: string | null
          is_correct?: boolean | null
          score?: number | null
          feedback?: string | null
          grading_method?: string | null
          attachment_urls?: string[] | null
        }>
      }>(`/api/courses/${courseId}/chapters/${chapterId}/attempts`),
      api.get<CourseSummary>(`/api/courses/${courseId}`).catch(() => ({ data: null as CourseSummary | null })),
    ])
      .then(([chapterRes, attemptsRes, courseRes]) => {
        if (cancelled) return
        setChapter(chapterRes.data)
        if (courseRes.data?.title) setCourseTitle(courseRes.data.title)
        const nextAnswers: AnswerMap = {}
        const nextSubmitted: SubmittedMap = {}
        const nextResults: ResultMap = {}
        const nextAttachments: AttachmentMap = {}
        for (const attempt of attemptsRes.data.attempts || []) {
          nextAnswers[attempt.exercise_id] = attempt.response || ""
          nextSubmitted[attempt.exercise_id] = true
          nextResults[attempt.exercise_id] = {
            is_correct: attempt.is_correct ?? null,
            score: attempt.score,
            feedback: attempt.feedback,
            grading_method: attempt.grading_method,
          }
          if (attempt.attachment_urls?.length) {
            nextAttachments[attempt.exercise_id] = { urls: attempt.attachment_urls, ocrText: "" }
          }
        }
        setAnswers(nextAnswers)
        setSubmitted(nextSubmitted)
        setResults(nextResults)
        setAttachments(nextAttachments)
      })
      .catch((err) => {
        if (!cancelled) setError(getApiErrorMessage(err))
      })
      .finally(() => {
        if (!cancelled) setLoading(false)
      })

    return () => {
      cancelled = true
    }
  }, [chapterId, courseId])

  const submitExercise = async (exercise: CourseExercise) => {
    if (!courseId || !chapterId) return
    if (submitted[exercise.id]) {
      toast.error("本题已作答，不可重做")
      return
    }
    const value = answers[exercise.id] || ""
    const attachment = attachments[exercise.id]
    if (!value.trim() && !(attachment?.urls?.length)) {
      toast.error("请先作答或上传照片")
      return
    }
    const localCorrect = isAnswerCorrect(exercise, value)
    const useServerGrade = AI_GRADED_TYPES.has(exercise.item_type)
    setSubmittingId(exercise.id)
    try {
      const { data } = await api.post<{
        is_correct?: boolean | null
        score?: number | null
        feedback?: string | null
        grading_method?: string | null
      }>(`/api/courses/${courseId}/chapters/${chapterId}/exercises/${exercise.id}/attempts`, {
        response: value,
        is_correct: useServerGrade ? null : localCorrect,
        attachment_urls: attachment?.urls || [],
        ocr_text: attachment?.ocrText || "",
      }, { timeout: useServerGrade ? 120000 : 30000 })
      setSubmitted((prev) => ({ ...prev, [exercise.id]: true }))
      setResults((prev) => ({
        ...prev,
        [exercise.id]: {
          is_correct: data.is_correct ?? (useServerGrade ? null : localCorrect),
          score: data.score,
          feedback: data.feedback,
          grading_method: data.grading_method,
        },
      }))
      if (data.is_correct === false) {
        setReviewHint("答错已加入掌握度复习，可在「我的学情」里到期再练。")
      }
    } catch (err) {
      const message = getApiErrorMessage(err)
      if (message.includes("不可重做") || message.includes("已作答")) {
        toast.error("本题已作答，不可重做")
        setSubmitted((prev) => ({ ...prev, [exercise.id]: true }))
        return
      }
      console.warn(message)
      toast.error(message || "提交失败，请稍后重试")
    } finally {
      setSubmittingId(null)
    }
  }

  const uploadAttachment = async (exercise: CourseExercise, file: File) => {
    if (!courseId || !chapterId) return
    const form = new FormData()
    form.append("file", file)
    try {
      const { data } = await api.post<{ url: string; ocr_text?: string }>(
        `/api/courses/${courseId}/chapters/${chapterId}/exercises/${exercise.id}/attachments`,
        form,
        { headers: { "Content-Type": "multipart/form-data" }, timeout: 60000 },
      )
      setAttachments((prev) => {
        const cur = prev[exercise.id] || { urls: [], ocrText: "" }
        return {
          ...prev,
          [exercise.id]: {
            urls: [...cur.urls, data.url].slice(0, 4),
            ocrText: [cur.ocrText, data.ocr_text || ""].filter(Boolean).join("\n"),
          },
        }
      })
      toast.success(data.ocr_text ? "已上传并识别手写内容" : "已上传附件")
    } catch (err) {
      toast.error(getApiErrorMessage(err) || "上传失败")
    }
  }

  const orderedExercises = useMemo(() => {
    if (!chapter?.exercises?.length) return []
    const real = chapter.exercises.filter((exercise) => !isPlaceholderOrShellExercise(exercise))
    return sortExercisesByType(real)
  }, [chapter])

  const completedCount = useMemo(
    () => orderedExercises.filter((exercise) => submitted[exercise.id]).length,
    [orderedExercises, submitted],
  )

  const correctCount = useMemo(() => {
    return orderedExercises.filter((exercise) => results[exercise.id]?.is_correct === true).length
  }, [orderedExercises, results])

  const typeCounts = useMemo(() => {
    const counts: Record<string, number> = {}
    for (const exercise of orderedExercises) {
      const key = exercise.item_type || "short_answer"
      counts[key] = (counts[key] || 0) + 1
    }
    return counts
  }, [orderedExercises])

  const difficultyCounts = useMemo(() => {
    const counts = { 1: 0, 2: 0, 3: 0 }
    for (const exercise of orderedExercises) {
      const level = clampDifficulty(exercise.difficulty) as 1 | 2 | 3
      counts[level] += 1
    }
    return counts
  }, [orderedExercises])

  if (loading) {
    return (
      <div className="flex h-full items-center justify-center bg-white">
        <div className="flex items-center gap-3 text-sm text-slate-500">
          <div className="h-5 w-5 animate-spin rounded-full border-2 border-slate-200 border-t-slate-900" />
          正在生成学习视图...
        </div>
      </div>
    )
  }

  if (error || !chapter) {
    return (
      <div className="flex h-full flex-col items-center justify-center gap-4 bg-white">
        <BookOpenCheck className="h-14 w-14 text-slate-300" />
        <p className="text-sm text-slate-500">{error || "章节不存在"}</p>
        <button
          type="button"
          onClick={() => navigateUp(navigate, courseId ? `/app/interactive-learning/${courseId}` : "/app/interactive-learning")}
          className="rounded-xl bg-slate-900 px-5 py-2.5 text-sm font-semibold text-white transition hover:bg-slate-800"
        >
          返回课程目录
        </button>
      </div>
    )
  }

  return (
    <div className="flex h-full min-h-0 flex-col overflow-hidden bg-[linear-gradient(180deg,#f8fafc_0%,#eef2ff_48%,#f8fafc_100%)]">
      <div className="flex flex-shrink-0 items-center justify-between border-b border-slate-200/80 bg-white/90 px-4 py-3 backdrop-blur">
        <div className="flex min-w-0 items-center gap-3">
          <button
            type="button"
            onClick={(e) => {
              e.preventDefault()
              e.stopPropagation()
              navigateUp(
                navigate,
                courseId ? `/app/interactive-learning/${courseId}` : "/app/interactive-learning",
              )
            }}
            className="relative z-30 flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-500 shadow-sm transition hover:border-slate-300 hover:text-slate-900"
            title="返回课程目录"
            aria-label="返回课程目录"
          >
            <ArrowLeft className="h-5 w-5" />
          </button>
          <div className="min-w-0">
            <h1 className="truncate text-sm font-semibold text-slate-900">{chapter.title}</h1>
            <p className="mt-0.5 flex items-center gap-1.5 text-xs text-slate-500">
              <LockKeyhole className="h-3 w-3" />
              在线查看与练习
            </p>
          </div>
        </div>
        <div className="flex flex-shrink-0 items-center gap-2">
          {isTeacher ? (
            <div className="flex items-center gap-1.5">
              <button
                type="button"
                disabled={!!rewriteMode || reextracting}
                onClick={() => void runReextractTextbook()}
                className="inline-flex items-center gap-1.5 rounded-xl border border-amber-200 bg-amber-50 px-3 py-1.5 text-xs font-semibold text-amber-900 transition hover:bg-amber-100 disabled:cursor-not-allowed disabled:opacity-60"
                title="用增强 PDF/OCR 管线重新提取已上传教材，再重写练习效果更好"
              >
                {reextracting ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <RefreshCw className="h-3.5 w-3.5" />
                )}
                重新提取教材
              </button>
              <button
                type="button"
                disabled={!!rewriteMode || reextracting}
                onClick={() => setRewriteConfirmMode("chapter")}
                className="inline-flex items-center gap-1.5 rounded-xl border border-emerald-200 bg-emerald-50 px-3 py-1.5 text-xs font-semibold text-emerald-800 transition hover:bg-emerald-100 disabled:cursor-not-allowed disabled:opacity-60"
                title="重写本章精讲与练习"
              >
                {rewriteMode === "chapter" ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <RefreshCw className="h-3.5 w-3.5" />
                )}
                重写本章
              </button>
              <button
                type="button"
                disabled={!!rewriteMode || reextracting}
                onClick={() => setRewriteConfirmMode("practice")}
                className="inline-flex items-center gap-1.5 rounded-xl border border-sky-200 bg-sky-50 px-3 py-1.5 text-xs font-semibold text-sky-800 transition hover:bg-sky-100 disabled:cursor-not-allowed disabled:opacity-60"
                title="按增强规则重出课后题（题解/空白符/学段语气），保留精讲"
              >
                {rewriteMode === "practice" ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <Sparkles className="h-3.5 w-3.5" />
                )}
                仅重写练习
              </button>
            </div>
          ) : null}
          <div className="rounded-full bg-slate-900 px-3 py-1 text-xs font-semibold text-white">
            已完成 {completedCount}/{orderedExercises.length}
            {completedCount > 0 ? ` · 正确 ${correctCount}` : ""}
          </div>
        </div>
      </div>

      {(rewriteMessage || rewriteError || quotaFail) && (
        <div
          className={cn(
            "flex-shrink-0 border-b px-4 py-3 text-xs",
            rewriteError || quotaFail
              ? "border-rose-100 bg-rose-50 text-rose-800"
              : "border-emerald-100 bg-emerald-50 text-emerald-800",
          )}
        >
          {quotaFail ? (
            <div className="flex flex-col gap-2 sm:flex-row sm:items-start sm:justify-between">
              <div className="min-w-0 space-y-1">
                <p className="font-semibold">{quotaFail.message}</p>
                <p className="leading-5 text-rose-700/90">
                  这是严格模式重试耗尽后的正常反馈
                  {quotaFail.partialCount > 0
                    ? `（已有 ${quotaFail.partialCount} 道有效题可选用）`
                    : ""}
                  。{quotaFail.hint}
                </p>
                <p className="leading-5 text-rose-700/80">
                  也可先调整章节范围或补充教材后再点「重新生成」。
                </p>
              </div>
              <div className="flex flex-shrink-0 flex-wrap gap-2">
                <button
                  type="button"
                  disabled={!!rewriteMode || acceptingPartial}
                  onClick={() => void runLivingBlock(quotaFail.mode)}
                  className="rounded-lg border border-rose-200 bg-white px-3 py-1.5 text-xs font-semibold text-rose-800 transition hover:bg-rose-100 disabled:opacity-50"
                >
                  重新生成
                </button>
                <button
                  type="button"
                  disabled={
                    !!rewriteMode || acceptingPartial || quotaFail.exercises.length === 0
                  }
                  onClick={() => void acceptPartialExercises()}
                  className="rounded-lg bg-rose-800 px-3 py-1.5 text-xs font-semibold text-white transition hover:bg-rose-900 disabled:opacity-50"
                >
                  {acceptingPartial ? "保存中…" : "使用已生成的题目"}
                </button>
              </div>
            </div>
          ) : (
            rewriteError || rewriteMessage
          )}
        </div>
      )}

      {rewriteMode || reextracting ? (
        <div className="flex-shrink-0 border-b border-sky-100 bg-sky-50 px-4 py-2 text-xs text-sky-800">
          <span className="inline-flex items-center gap-2">
            <Loader2 className="h-3.5 w-3.5 animate-spin" />
            {reextracting
              ? "正在重新提取教材（MinerU 解析大 PDF 可能需 5–15 分钟，请勿关闭本页）…"
              : "活书块生成中，通常需要 30–90 秒，请勿关闭本页…"}
          </span>
        </div>
      ) : null}

      {reviewHint ? (
        <div className="flex flex-shrink-0 items-center justify-between gap-3 border-b border-amber-100 bg-amber-50 px-4 py-2 text-xs text-amber-900">
          <span>{reviewHint}</span>
          <button
            type="button"
            onClick={() => navigatePush(navigate, "/app/mastery-review")}
            className="font-semibold underline-offset-2 hover:underline"
          >
            去复习
          </button>
        </div>
      ) : null}

      <main className="min-h-0 flex-1 overflow-y-auto px-4 py-6 lg:px-8" data-scroll-restore>
        <div className="mx-auto grid max-w-7xl gap-6 xl:grid-cols-[minmax(0,1fr)_22rem]">
          <div className="space-y-6">
            <section
              className={`rounded-2xl border px-4 py-3 text-sm leading-6 shadow-sm ${
                chapter.content_origin?.grounded_on_textbook
                  ? "border-emerald-200 bg-emerald-50 text-emerald-900"
                  : "border-amber-200 bg-amber-50 text-amber-950"
              }`}
            >
              <p className="font-semibold">
                {chapter.content_origin?.grounded_on_textbook
                  ? "已基于上传教材原文生成"
                  : "教材原文提取不足，当前为 AI 按目录编写"}
              </p>
              <p className="mt-1 text-xs leading-5 opacity-90">
                {chapter.content_origin?.label ||
                  "若刚完成 OCR/重写，请强制刷新（Ctrl+F5）后重新进入本章。"}
                {chapter.content_origin?.source_file_name
                  ? ` 文件：${chapter.content_origin.source_file_name}`
                  : ""}
                {typeof chapter.content_origin?.char_count === "number" && chapter.content_origin.char_count > 0
                  ? ` · 已提取约 ${chapter.content_origin.char_count} 字`
                  : ""}
              </p>
            </section>

            <section className="rounded-2xl border border-slate-200/80 bg-white/95 p-6 shadow-sm">
              <MarkdownWithMathLive muted content={chapter.summary || ""} />
            </section>

            <section className="rounded-2xl border border-slate-200/80 bg-white/95 p-6 shadow-sm sm:p-8">
              <MarkdownWithMathLive content={chapter.content || ""} />
            </section>

            <ChapterMathExperiments
              chapterTitle={chapter.title}
              chapterSummary={chapter.summary}
              keyPoints={chapter.key_points}
              courseTitle={courseTitle}
            />

            <section className="space-y-4">
              <div className="overflow-hidden rounded-2xl border border-emerald-100 bg-[linear-gradient(135deg,rgba(16,185,129,0.12),rgba(14,165,233,0.08)_45%,white)] p-5 shadow-sm">
                <div className="flex flex-wrap items-start justify-between gap-4">
                  <div>
                    <div className="flex items-center gap-2">
                      <Sparkles className="h-5 w-5 text-emerald-600" />
                      <h2 className="text-lg font-semibold text-slate-900">章节练习</h2>
                    </div>
                    <p className="mt-2 max-w-2xl text-sm leading-6 text-slate-600">
                      基于本章知识点生成的正式题库：选择题、填空题与简答题混合编排。
                      <span className="font-medium text-emerald-700">提交答案后会显示参考答案与题解。</span>
                    </p>
                  </div>
                  <div className="flex flex-wrap gap-2">
                    {Object.entries(typeCounts).map(([type, count]) => {
                      const meta = TYPE_META[type] || TYPE_META.short_answer
                      return (
                        <span
                          key={type}
                          className={cn("inline-flex items-center rounded-full border px-3 py-1 text-xs font-semibold", meta.accent)}
                        >
                          {meta.label} {count}
                        </span>
                      )
                    })}
                    {([1, 2, 3] as const).map((level) => {
                      const meta = difficultyMeta(level)
                      const count = difficultyCounts[level]
                      if (!count) return null
                      return (
                        <span
                          key={level}
                          className={cn("inline-flex items-center rounded-full border px-3 py-1 text-xs font-semibold", meta.className)}
                        >
                          {meta.label} {count}
                        </span>
                      )
                    })}
                  </div>
                </div>
              </div>

              {orderedExercises.length === 0 ? (
                <div className="rounded-2xl border border-dashed border-slate-200 bg-white px-5 py-10 text-center text-sm text-slate-500">
                  本章暂无练习题。
                  {isTeacher ? "可点击上方「仅重写练习」或「重写本章」生成。" : "请联系教师补充练习。"}
                </div>
              ) : (
                orderedExercises.map((exercise, index) => (
                  <ExerciseBlock
                    key={exercise.id}
                    index={index + 1}
                    exercise={exercise}
                    answer={answers[exercise.id] || ""}
                    submitted={!!submitted[exercise.id]}
                    submitting={submittingId === exercise.id}
                    result={results[exercise.id]}
                    attachments={attachments[exercise.id]}
                    onAnswer={(value) => setAnswers((prev) => ({ ...prev, [exercise.id]: value }))}
                    onSubmit={() => void submitExercise(exercise)}
                    onReset={() => {
                      // 服务端不可重做：仅用于滚动回看本题
                      document.getElementById(`exercise-${exercise.id}`)?.scrollIntoView({ behavior: "smooth" })
                    }}
                    onUpload={(file) => uploadAttachment(exercise, file)}
                  />
                ))
              )}
            </section>
          </div>

          <aside className="space-y-4 xl:sticky xl:top-4 xl:self-start">
            <section className="rounded-2xl border border-slate-200/80 bg-white/95 p-5 shadow-sm">
              <h2 className="text-sm font-semibold text-slate-900">学习目标</h2>
              <div className="mt-4 space-y-3">
                {chapter.learning_objectives.map((objective) => (
                  <div key={objective} className="flex gap-2 text-sm leading-6 text-slate-600">
                    <CheckCircle2 className="mt-0.5 h-4 w-4 flex-shrink-0 text-emerald-600" />
                    {objective}
                  </div>
                ))}
              </div>
            </section>

            <section className="rounded-2xl border border-slate-200/80 bg-white/95 p-5 shadow-sm">
              <h2 className="text-sm font-semibold text-slate-900">核心知识点</h2>
              <div className="mt-4 flex flex-wrap gap-2">
                {chapter.key_points.map((point) => (
                  <span key={point} className="rounded-full bg-emerald-50 px-3 py-1 text-xs font-medium text-emerald-700">
                    {point}
                  </span>
                ))}
              </div>
            </section>

            <section className="rounded-2xl border border-slate-200/80 bg-white/95 p-5 shadow-sm">
              <h2 className="text-sm font-semibold text-slate-900">学习活动</h2>
              <div className="mt-4 space-y-3">
                {chapter.activities.map((activity) => (
                  <p key={activity} className="rounded-xl bg-slate-50 px-3 py-2 text-sm leading-6 text-slate-600">
                    {activity}
                  </p>
                ))}
              </div>
            </section>

            <section className="rounded-2xl border border-slate-200/80 bg-slate-900 p-5 text-white shadow-sm">
              <h2 className="text-sm font-semibold">练习进度</h2>
              <p className="mt-3 text-3xl font-semibold tracking-tight">
                {completedCount}
                <span className="text-base font-medium text-slate-400"> / {orderedExercises.length}</span>
              </p>
              <p className="mt-2 text-xs leading-5 text-slate-300">
                完成全部题目后，回看错题对应知识点，再进入下一章。
              </p>
              <div className="mt-4 h-2 overflow-hidden rounded-full bg-white/10">
                <div
                  className="h-full rounded-full bg-emerald-400 transition-all"
                  style={{
                    width: `${orderedExercises.length ? Math.round((completedCount / orderedExercises.length) * 100) : 0}%`,
                  }}
                />
              </div>
            </section>
          </aside>
        </div>
      </main>

      <ConfirmDialog
        open={rewriteConfirmMode !== null}
        onOpenChange={(open) => {
          if (!open) setRewriteConfirmMode(null)
        }}
        onConfirm={() => {
          const mode = rewriteConfirmMode
          setRewriteConfirmMode(null)
          if (mode) void runLivingBlock(mode)
        }}
        title={rewriteConfirmMode === "chapter" ? "确认重写本章？" : "确认只重写练习？"}
        description={
          rewriteConfirmMode === "chapter"
            ? "将重新生成精讲正文、知识点与练习题，并替换现有内容。\n\n重要：该章学生的错题复习队列会被清空，并通知相关学生用新题再练。"
            : "精讲正文会保留，练习题将被替换。\n\n重要：该章学生的错题复习队列会被清空，并通知相关学生用新题再练。"
        }
        confirmText={rewriteConfirmMode === "chapter" ? "确认重写本章" : "确认重写练习"}
        cancelText="取消"
        variant="destructive"
      />
    </div>
  )
}

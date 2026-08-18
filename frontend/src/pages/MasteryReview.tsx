import { useCallback, useEffect, useMemo, useState } from "react"
import { useNavigate, useSearchParams } from "react-router-dom"
import {
  ArrowLeft,
  CheckCircle2,
  HelpCircle,
  Lightbulb,
  ListChecks,
  Loader2,
  PenLine,
  PenSquare,
  RefreshCw,
  Sparkles,
  XCircle,
} from "lucide-react"

import { MathAnswerInput, MathLiveAnswerPreviewView } from "@/components/exercise/MathAnswerInput"
import { FillBlankStemInput, countFillBlanks, formatFillBlankAnswerKey } from "@/components/exercise/FillBlankStemInput"
import InlineLatex from "@/components/ui/InlineLatex"
import { api, getApiErrorMessage } from "@/lib/api"
import type {
  CourseDetail,
  CourseExercise,
  CourseListResponse,
  CourseReviewItem,
  CourseReviewSubmitResponse,
  CourseReviewsDueResponse,
} from "@/lib/backendTypes"
import { navigateBack } from "@/lib/navigateBack"
import { softWrapAnswer } from "@/lib/plainMath"
import { cn } from "@/lib/utils"

const INTERVAL_LABELS = ["今天", "1 天后", "3 天后", "7 天后", "14 天后", "30 天后"]

const TYPE_META: Record<string, { label: string; accent: string; icon: typeof PenLine }> = {
  mcq: { label: "选择题", accent: "bg-sky-50 text-sky-700 border-sky-100", icon: ListChecks },
  fill_blank: { label: "填空题", accent: "bg-violet-50 text-violet-700 border-violet-100", icon: PenSquare },
  short_answer: { label: "简答题", accent: "bg-amber-50 text-amber-700 border-amber-100", icon: PenLine },
  essay: { label: "论述题", accent: "bg-rose-50 text-rose-700 border-rose-100", icon: HelpCircle },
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

type ChapterOption = {
  chapter_id: string
  chapter_title: string
  course_id: string
  course_title: string
  count: number
  order_index: number
}

function buildChapterOptions(
  items: CourseReviewItem[],
  orderByChapter: Map<string, number>,
): ChapterOption[] {
  const map = new Map<string, ChapterOption>()
  for (const item of items) {
    const key = item.chapter_id
    const existing = map.get(key)
    if (existing) {
      existing.count += 1
      continue
    }
    map.set(key, {
      chapter_id: item.chapter_id,
      chapter_title: item.chapter_title,
      course_id: item.course_id,
      course_title: item.course_title,
      count: 1,
      order_index: orderByChapter.get(item.chapter_id) ?? Number.MAX_SAFE_INTEGER,
    })
  }
  return [...map.values()].sort(
    (a, b) => a.order_index - b.order_index || a.chapter_title.localeCompare(b.chapter_title, "zh"),
  )
}

export default function MasteryReview() {
  const navigate = useNavigate()
  const [searchParams, setSearchParams] = useSearchParams()
  const filterCourseId = searchParams.get("course_id") || ""
  const filterChapterId = searchParams.get("chapter_id") || ""

  const [loading, setLoading] = useState(true)
  const [submitting, setSubmitting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [dueCount, setDueCount] = useState(0)
  const [courseDueCount, setCourseDueCount] = useState(0)
  const [allItems, setAllItems] = useState<CourseReviewItem[]>([])
  const [queue, setQueue] = useState<CourseReviewItem[]>([])
  const [answer, setAnswer] = useState("")
  const [submitted, setSubmitted] = useState(false)
  const [lastResult, setLastResult] = useState<CourseReviewSubmitResponse | null>(null)
  const [chapterOrder, setChapterOrder] = useState<Map<string, number>>(new Map())
  const [activeCourseTitle, setActiveCourseTitle] = useState("")

  const current = queue[0] ?? null
  const exercise = current?.exercise ?? null
  const chapterOptions = useMemo(
    () => buildChapterOptions(allItems, chapterOrder),
    [allItems, chapterOrder],
  )

  const applyQueueFilter = useCallback((items: CourseReviewItem[], chapterId: string) => {
    const next = chapterId ? items.filter((item) => item.chapter_id === chapterId) : items
    setQueue(next)
    setDueCount(next.length)
  }, [])

  // 无课程时写入默认 course_id，保证顶栏切课与本页章节一致
  useEffect(() => {
    let cancelled = false
    api
      .get<CourseListResponse>("/api/courses")
      .then((res) => {
        if (cancelled) return
        const list = (res.data.courses || []).filter((c) => c.status === "published" || c.can_manage)
        if (!list.length) return
        if (filterCourseId && list.some((c) => c.id === filterCourseId)) return
        const next = new URLSearchParams(searchParams)
        next.set("course_id", list[0].id)
        next.delete("chapter_id")
        setSearchParams(next, { replace: true })
      })
      .catch(() => {})
    return () => {
      cancelled = true
    }
  }, [filterCourseId, searchParams, setSearchParams])

  // 拉取当前课程章节顺序
  useEffect(() => {
    if (!filterCourseId) {
      setChapterOrder(new Map())
      setActiveCourseTitle("")
      return
    }
    let cancelled = false
    api
      .get<CourseDetail>(`/api/courses/${filterCourseId}`)
      .then((res) => {
        if (cancelled) return
        setActiveCourseTitle(res.data.title || "")
        const map = new Map<string, number>()
        for (const chapter of res.data.chapters || []) {
          map.set(chapter.id, Number(chapter.order_index ?? 0))
        }
        setChapterOrder(map)
      })
      .catch(() => {
        if (!cancelled) {
          setChapterOrder(new Map())
          setActiveCourseTitle("")
        }
      })
    return () => {
      cancelled = true
    }
  }, [filterCourseId])

  const loadDue = useCallback(async () => {
    if (!filterCourseId) {
      setAllItems([])
      setQueue([])
      setDueCount(0)
      setCourseDueCount(0)
      setLoading(false)
      return
    }
    setLoading(true)
    setError(null)
    setSubmitted(false)
    setAnswer("")
    setLastResult(null)
    try {
      const res = await api.get<CourseReviewsDueResponse>("/api/course-reviews/due", {
        params: { course_id: filterCourseId },
      })
      const items = res.data.items || []
      setAllItems(items)
      setCourseDueCount(res.data.due_count)
    } catch (err) {
      setError(getApiErrorMessage(err))
      setAllItems([])
      setQueue([])
      setDueCount(0)
      setCourseDueCount(0)
    } finally {
      setLoading(false)
    }
  }, [filterCourseId])

  useEffect(() => {
    void loadDue()
  }, [loadDue])

  // 章节切换 / 课程队列刷新后，按选中章节过滤题目
  useEffect(() => {
    if (loading) return
    // 若 URL 里残留了其他课程的 chapter_id，清掉
    if (
      filterChapterId &&
      allItems.length > 0 &&
      !allItems.some((item) => item.chapter_id === filterChapterId)
    ) {
      const next = new URLSearchParams()
      if (filterCourseId) next.set("course_id", filterCourseId)
      setSearchParams(next, { replace: true })
      return
    }
    applyQueueFilter(allItems, filterChapterId)
    setSubmitted(false)
    setAnswer("")
    setLastResult(null)
  }, [allItems, filterChapterId, applyQueueFilter, filterCourseId, loading, setSearchParams])

  const selectChapter = (option: ChapterOption | null) => {
    const next = new URLSearchParams()
    if (filterCourseId) next.set("course_id", filterCourseId)
    if (option) next.set("chapter_id", option.chapter_id)
    setSearchParams(next, { replace: true })
  }

  const typeMeta = useMemo(() => {
    if (!exercise) return TYPE_META.short_answer
    return TYPE_META[exercise.item_type] || TYPE_META.short_answer
  }, [exercise])

  const TypeIcon = typeMeta.icon
  const isChoice = !!exercise && exercise.item_type === "mcq" && !!exercise.options?.length
  const isFillBlank = exercise?.item_type === "fill_blank"
  const fillBlankCount = isFillBlank ? countFillBlanks(exercise?.stem || "") : 0
  const reviewStemClass =
    "text-xl sm:text-[21px] font-semibold leading-[1.7] text-slate-900 whitespace-pre-wrap"

  const handleSubmit = async () => {
    if (!current || !exercise || !answer.trim() || submitting) return
    setSubmitting(true)
    setError(null)
    try {
      const res = await api.post<CourseReviewSubmitResponse>(`/api/course-reviews/${current.id}/submit`, {
        response: answer,
      })
      setLastResult(res.data)
      setSubmitted(true)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSubmitting(false)
    }
  }

  const handleNext = () => {
    if (!current || !lastResult) return
    setAnswer("")
    setSubmitted(false)
    if (lastResult.is_correct) {
      const removedId = current.id
      setQueue((prev) => {
        const rest = prev.slice(1)
        setDueCount(rest.length)
        return rest
      })
      setAllItems((items) => {
        const nextAll = items.filter((item) => item.id !== removedId)
        setCourseDueCount(nextAll.length)
        return nextAll
      })
      setLastResult(null)
      return
    }
    setQueue((prev) => {
      if (prev.length <= 1) return prev
      const [head, ...rest] = prev
      return [...rest, head]
    })
    setLastResult(null)
  }

  /** 暂不答：挪到队尾，稍后再练（不改变间隔） */
  const handleDefer = () => {
    if (submitted || queue.length <= 1) return
    setAnswer("")
    setLastResult(null)
    setQueue((prev) => {
      const [head, ...rest] = prev
      return [...rest, head]
    })
  }

  /** 上一题：队尾挪回队首（稍后再练的反操作） */
  const handlePrevious = () => {
    if (submitted || queue.length <= 1) return
    setAnswer("")
    setLastResult(null)
    setQueue((prev) => {
      const last = prev[prev.length - 1]
      return [last, ...prev.slice(0, -1)]
    })
  }

  const intervalHint = current
    ? INTERVAL_LABELS[Math.min(current.interval_index, INTERVAL_LABELS.length - 1)]
    : ""

  const filterActive = Boolean(filterChapterId)
  const selectedChapterTitle =
    chapterOptions.find((item) => item.chapter_id === filterChapterId)?.chapter_title || ""
  const revealAnswer = lastResult
    ? (isFillBlank
        ? formatFillBlankAnswerKey(lastResult.answer_key, exercise?.stem || "")
        : stringifyAnswer(lastResult.answer_key)) ||
      (lastResult.correct_option_labels || []).join(" / ")
    : ""

  return (
    <div className="mx-auto max-w-3xl space-y-5 px-1 pb-10">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="min-w-0 flex-1">
          <button
            type="button"
            onClick={() => navigateBack(navigate, "/app/stats")}
            className="mb-3 inline-flex items-center gap-1.5 text-sm font-medium text-slate-500 transition hover:text-slate-800"
          >
            <ArrowLeft className="h-4 w-4" />
            返回
          </button>
          <h1 className="text-2xl font-semibold tracking-tight text-slate-900">掌握度复习</h1>
          <p className="mt-1 text-sm text-slate-500">
            {activeCourseTitle
              ? `当前课程：${activeCourseTitle}。顶栏可切换课程；答对拉长间隔，答错立刻重练。`
              : "班级课里答错的题会排到这里再练；顶栏切换课程后只显示该课章节。"}
          </p>
        </div>
        <button
          type="button"
          onClick={() => void loadDue()}
          className="mt-8 inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-600 transition hover:bg-slate-50"
          aria-label="刷新"
          title="刷新队列"
        >
          <RefreshCw className={cn("h-4 w-4", loading && "animate-spin")} />
        </button>
      </div>

      {chapterOptions.length > 0 || courseDueCount > 0 ? (
        <div className="rounded-2xl border border-slate-200/90 bg-white px-3 py-3 shadow-sm">
          <div className="mb-2 flex items-center justify-between gap-2 px-1">
            <p className="text-xs font-semibold uppercase tracking-[0.12em] text-slate-400">切换章节</p>
            <p className="text-xs text-slate-500">
              {filterActive
                ? `本章 ${dueCount} 道 · 本课 ${courseDueCount} 道`
                : `本课共 ${courseDueCount} 道待复习`}
            </p>
          </div>
          <div className="flex gap-2 overflow-x-auto pb-0.5">
            <button
              type="button"
              onClick={() => selectChapter(null)}
              className={cn(
                "shrink-0 rounded-full border px-3.5 py-1.5 text-sm font-semibold transition",
                !filterChapterId
                  ? "border-slate-900 bg-slate-900 text-white"
                  : "border-slate-200 bg-slate-50 text-slate-600 hover:border-slate-300 hover:bg-white",
              )}
            >
              全部
              <span className={cn("ml-1.5 tabular-nums", !filterChapterId ? "text-slate-300" : "text-slate-400")}>
                {courseDueCount}
              </span>
            </button>
            {chapterOptions.map((option) => {
              const active = filterChapterId === option.chapter_id
              return (
                <button
                  key={option.chapter_id}
                  type="button"
                  onClick={() => selectChapter(option)}
                  title={`${option.course_title} / ${option.chapter_title}`}
                  className={cn(
                    "shrink-0 rounded-full border px-3.5 py-1.5 text-sm font-semibold transition",
                    active
                      ? "border-slate-900 bg-slate-900 text-white"
                      : "border-slate-200 bg-slate-50 text-slate-600 hover:border-slate-300 hover:bg-white",
                  )}
                >
                  {option.chapter_title}
                  <span className={cn("ml-1.5 tabular-nums", active ? "text-slate-300" : "text-slate-400")}>
                    {option.count}
                  </span>
                </button>
              )
            })}
          </div>
        </div>
      ) : null}

      {error ? (
        <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-700">{error}</div>
      ) : null}

      {loading ? (
        <div className="flex items-center justify-center gap-2 rounded-2xl border border-dashed border-slate-200 bg-white py-20 text-sm text-slate-500">
          <Loader2 className="h-4 w-4 animate-spin" />
          加载复习队列…
        </div>
      ) : !current || !exercise ? (
        <div className="rounded-2xl border border-emerald-100 bg-[linear-gradient(135deg,rgba(16,185,129,0.1),white)] px-6 py-16 text-center">
          <Sparkles className="mx-auto h-8 w-8 text-emerald-600" />
          <p className="mt-4 text-lg font-semibold text-slate-900">
            {filterActive && courseDueCount > 0
              ? `「${selectedChapterTitle || "当前章节"}」在本课暂无到期复习`
              : filterActive
                ? "当前章节没有到期复习"
                : "本课当前没有到期复习"}
          </p>
          <p className="mt-2 text-sm text-slate-500">
            {filterActive && courseDueCount > 0
              ? "可点上方切换到本课其他章节，或选「全部」；换课程请用顶栏课程切换。"
              : "只有答错的题会入队。若章节练习里确实有错题却仍为空，点刷新后再试。也可在顶栏切换到其他课程。"}
          </p>
          <div className="mt-6 flex flex-wrap items-center justify-center gap-3">
            {filterActive && courseDueCount > 0 ? (
              <button
                type="button"
                onClick={() => selectChapter(null)}
                className="inline-flex h-10 items-center justify-center rounded-xl bg-slate-900 px-5 text-sm font-semibold text-white hover:bg-slate-800"
              >
                查看本课全部到期（{courseDueCount}）
              </button>
            ) : null}
            <button
              type="button"
              onClick={() => navigate("/app/interactive-learning")}
              className={cn(
                "inline-flex h-10 items-center justify-center rounded-xl px-5 text-sm font-semibold",
                filterActive && courseDueCount > 0
                  ? "border border-slate-200 bg-white text-slate-700 hover:bg-slate-50"
                  : "bg-slate-900 text-white hover:bg-slate-800",
              )}
            >
              去班级课程练习
            </button>
          </div>
        </div>
      ) : (
        <article className="overflow-hidden rounded-2xl border border-slate-200/90 bg-white shadow-[0_18px_40px_-28px_rgba(15,23,42,0.45)]">
          <div className="border-b border-slate-100 bg-[linear-gradient(180deg,#f8fafc,white)] px-5 py-4">
            <div className="flex flex-wrap items-center gap-2">
              <span className={cn("inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-[11px] font-semibold", typeMeta.accent)}>
                <TypeIcon className="h-3.5 w-3.5" />
                {typeMeta.label}
              </span>
              <span className="rounded-full border border-slate-200 bg-white px-2.5 py-1 text-[11px] font-semibold text-slate-600">
                间隔档位 · {intervalHint}
              </span>
              {current.review_count > 0 ? (
                <span className="rounded-full border border-slate-200 bg-white px-2.5 py-1 text-[11px] font-semibold text-slate-600">
                  已复习 {current.review_count} 次
                </span>
              ) : null}
              <span className="rounded-full border border-slate-200 bg-white px-2.5 py-1 text-[11px] font-semibold text-slate-600">
                本轮还剩 {queue.length} 道
              </span>
            </div>
            <p className="mt-3 text-sm font-medium text-slate-700">
              {current.course_title}
              <span className="mx-2 text-slate-300">/</span>
              {current.chapter_title}
            </p>
            <p className="mt-1.5 text-xs text-rose-600">班级练习里答错过 · 到期再练</p>
          </div>

          <div className="px-5 py-5">
            {/* 题目始终在「上次错答」上方，并放大字号 */}
            {isFillBlank && fillBlankCount > 0 ? (
              <FillBlankStemInput
                stem={exercise.stem}
                value={answer}
                onChange={setAnswer}
                disabled={submitted}
                stemClassName={reviewStemClass}
              />
            ) : (
              <p className={reviewStemClass}>
                <InlineLatex text={exercise.stem} />
              </p>
            )}

            {current.last_wrong_response && !submitted ? (
              <div className="mt-4 rounded-xl border border-rose-100 bg-rose-50/70 px-3 py-2 text-xs leading-5 text-rose-700/90">
                <span className="font-medium">上次错答：</span>
                <span className="ml-1 inline-block align-middle text-[13px]">
                  <MathLiveAnswerPreviewView value={softWrapAnswer(current.last_wrong_response)} />
                </span>
              </div>
            ) : null}

            {isChoice ? (
              <div className="mt-5 grid gap-2.5">
                {exercise.options!.map((option, optionIndex) => {
                  const label = optionLabel(option, optionIndex)
                  const selected = answer === label
                  const correctLabels = new Set(lastResult?.correct_option_labels || [])
                  const showCorrect = submitted && (option.is_correct || correctLabels.has(label))
                  const showWrong = submitted && selected && !showCorrect
                  return (
                    <button
                      key={`${exercise.id}-${label}`}
                      type="button"
                      onClick={() => !submitted && setAnswer(label)}
                      disabled={submitted}
                      className={cn(
                        "flex items-start gap-3 rounded-2xl border px-4 py-3.5 text-left text-sm transition",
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
                        <InlineLatex text={option.text} />
                      </span>
                    </button>
                  )
                })}
              </div>
            ) : isFillBlank && fillBlankCount > 0 ? null : (
              <div className="mt-5">
                {isFillBlank ? (
                  <FillBlankStemInput
                    stem={exercise.stem}
                    value={answer}
                    onChange={setAnswer}
                    disabled={submitted}
                    inputOnly
                  />
                ) : (
                  <MathAnswerInput
                    value={answer}
                    onChange={setAnswer}
                    disabled={submitted}
                    variant="short"
                    placeholder="分点作答，可输入公式与关键步骤…"
                  />
                )}
              </div>
            )}

            {submitted && lastResult ? (
              <div
                className={cn(
                  "mt-5 rounded-xl border px-4 py-3 text-sm",
                  lastResult.is_correct
                    ? "border-emerald-200 bg-emerald-50 text-emerald-800"
                    : "border-rose-200 bg-rose-50 text-rose-800",
                )}
              >
                <div className="flex items-center gap-2 font-semibold">
                  {lastResult.is_correct ? <CheckCircle2 className="h-4 w-4" /> : <XCircle className="h-4 w-4" />}
                  {lastResult.is_correct
                    ? lastResult.mastered
                      ? "回答正确，本题已掌握"
                      : "回答正确，间隔已拉长"
                    : "回答有误，已安排立即再练"}
                </div>
                {!lastResult.is_correct && revealAnswer ? (
                  <div className="mt-2 leading-6 text-rose-700/90">
                    <p className="font-medium">参考答案</p>
                    <div className="mt-1">
                      <MathLiveAnswerPreviewView value={softWrapAnswer(revealAnswer)} />
                    </div>
                  </div>
                ) : null}
                {lastResult.explanation ? (
                  <div className="mt-2 flex gap-2 leading-6">
                    <Lightbulb className="mt-0.5 h-4 w-4 flex-shrink-0" />
                    <p className="whitespace-pre-wrap">
                      <InlineLatex text={softWrapAnswer(lastResult.explanation)} />
                    </p>
                  </div>
                ) : null}
              </div>
            ) : null}

            <div className="mt-5 flex flex-wrap items-center justify-between gap-3">
              {!submitted ? (
                <>
                  <button
                    type="button"
                    onClick={() => void handleSubmit()}
                    disabled={!answer.trim() || submitting}
                    className="inline-flex h-10 items-center justify-center gap-2 rounded-xl bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800 disabled:cursor-not-allowed disabled:bg-slate-200 disabled:text-slate-400"
                  >
                    {submitting ? <Loader2 className="h-4 w-4 animate-spin" /> : null}
                    提交复习
                  </button>
                  {queue.length > 1 ? (
                    <div className="flex flex-wrap items-center gap-2">
                      <button
                        type="button"
                        onClick={handlePrevious}
                        disabled={submitting}
                        className="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-600 transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900 disabled:cursor-not-allowed disabled:opacity-50"
                        title="回到上一道待练题"
                      >
                        上一题
                      </button>
                      <button
                        type="button"
                        onClick={handleDefer}
                        disabled={submitting}
                        className="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-600 transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900 disabled:cursor-not-allowed disabled:opacity-50"
                        title="本题仍会留在队列里，先练其他到期题"
                      >
                        稍后再练
                      </button>
                    </div>
                  ) : null}
                </>
              ) : (
                <button
                  type="button"
                  onClick={() => {
                    if (lastResult?.is_correct && queue.length <= 1) {
                      void loadDue()
                    } else {
                      handleNext()
                    }
                  }}
                  className="inline-flex h-10 items-center justify-center rounded-xl bg-emerald-600 px-5 text-sm font-semibold text-white transition hover:bg-emerald-500"
                >
                  {lastResult?.is_correct
                    ? queue.length <= 1
                      ? "刷新队列"
                      : "下一题"
                    : queue.length <= 1
                      ? "再练一次"
                      : "下一题（错题稍后重练）"}
                </button>
              )}
            </div>
          </div>
        </article>
      )}
    </div>
  )
}

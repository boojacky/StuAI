import { useEffect, useMemo, useState } from "react"
import { useNavigate, useSearchParams } from "react-router-dom"
import {
  ArrowRight,
  BookOpen,
  Clock,
  Flame,
  Lightbulb,
  Loader2,
  Target,
  Trophy,
} from "lucide-react"
import {
  Bar,
  BarChart,
  CartesianGrid,
  LabelList,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts"

import { api, getApiErrorMessage } from "@/lib/api"
import type {
  AbilityRadarResponse,
  LearningStatsResponse,
  StudentChapterStat,
  StudentChapterStatsResponse,
  WeeklyReport,
} from "@/lib/backendTypes"
import { CourseAbilityRadar } from "@/components/learning/CourseAbilityRadar"
import { navigatePush } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"

function shortChapterLabel(title: string) {
  const trimmed = title.trim()
  if (trimmed.length <= 10) return trimmed
  return `${trimmed.slice(0, 10)}…`
}

function strengthTone(level?: string) {
  if (level === "优势") return "bg-emerald-50 text-emerald-700 border-emerald-100"
  if (level === "薄弱") return "bg-rose-50 text-rose-700 border-rose-100"
  if (level === "一般") return "bg-amber-50 text-amber-800 border-amber-100"
  return "bg-slate-50 text-slate-600 border-slate-200"
}

function shortStudentAdvice(item: StudentChapterStat, tone: "weak" | "strong") {
  if (item.insight) return item.insight
  const focuses = item.weak_focuses || []
  if (tone === "weak") {
    const labels = focuses.slice(0, 2).map((f) => f.label)
    if (labels.length > 0) return `你当前最需要补的是：${labels.join("、")}`
    if ((item.due_count || 0) > 0) return `有 ${item.due_count} 道掌握度复习到期，建议先清掉`
    return "建议回看错题，定位短板后再练"
  }
  const points = (item.key_points || []).slice(0, 2)
  if (points.length > 0) return `可围绕${points.join("、")}做拓展`
  return "掌握较好，可尝试拔高练习"
}

function StudentChapterCard({
  item,
  tone,
  onOpen,
}: {
  item: StudentChapterStat
  tone: "weak" | "strong"
  onOpen?: (item: StudentChapterStat) => void
}) {
  const focuses = item.weak_focuses || []
  const weakChips = focuses.slice(0, 3)
  const extraFocus = Math.max(0, focuses.length - weakChips.length)
  const pointChips =
    tone === "strong"
      ? (item.key_points || []).slice(0, 3)
      : focuses.length > 0
        ? []
        : (item.key_points || []).slice(0, 3)

  return (
    <div className="rounded-xl border border-white/80 bg-white/90 px-3 py-2.5 shadow-sm">
      <div className="flex items-start justify-between gap-2">
        <button
          type="button"
          onClick={() => onOpen?.(item)}
          className="text-left font-semibold text-slate-900 hover:text-sky-700 hover:underline"
        >
          {item.chapter_title}
        </button>
        <span
          className={`shrink-0 rounded-full border px-2 py-0.5 text-[13px] font-semibold ${strengthTone(
            item.strength_level,
          )}`}
        >
          {item.strength_level || "暂无数据"}
        </span>
      </div>
      <p className="mt-1 text-xs text-slate-500">
        正确率 {item.accuracy_rate}% · 错误率 {item.error_rate}% · 对 {item.correct_count} 次 · 错{" "}
        {item.wrong_count} 次
      </p>
      {tone === "weak" && weakChips.length > 0 ? (
        <div className="mt-1.5 flex flex-wrap gap-1.5">
          {weakChips.map((focus) => (
            <span
              key={`${item.chapter_id}-${focus.label}`}
              className="inline-flex items-center gap-1 rounded-full border border-rose-100 bg-rose-50 px-2 py-0.5 text-[13px] font-semibold text-rose-800"
            >
              {focus.label}
              <span className="text-rose-500">错{focus.wrong_count}</span>
            </span>
          ))}
          {extraFocus > 0 ? (
            <span className="rounded-full border border-rose-100 bg-white px-2 py-0.5 text-[13px] text-rose-500">
              +{extraFocus}
            </span>
          ) : null}
        </div>
      ) : pointChips.length > 0 ? (
        <div className="mt-1.5 flex flex-wrap gap-1.5">
          {pointChips.map((point) => (
            <span
              key={`${item.chapter_id}-${point}`}
              className={
                tone === "strong"
                  ? "rounded-full border border-emerald-100 bg-emerald-50 px-2 py-0.5 text-[13px] font-medium text-emerald-800"
                  : "rounded-full border border-slate-200 bg-slate-50 px-2 py-0.5 text-[13px] text-slate-600"
              }
            >
              {point}
            </span>
          ))}
        </div>
      ) : null}
      <p className="mt-1.5 text-xs leading-5 text-slate-600">{shortStudentAdvice(item, tone)}</p>
    </div>
  )
}

function ExpandableStudentChapterList({
  items,
  tone,
  empty,
  onOpen,
}: {
  items: StudentChapterStat[]
  tone: "weak" | "strong"
  empty: React.ReactNode
  onOpen?: (item: StudentChapterStat) => void
}) {
  if (items.length === 0) return <>{empty}</>

  return (
    <div className="max-h-72 space-y-2 overflow-y-auto overscroll-contain pr-1">
      {items.map((item) => (
        <StudentChapterCard key={item.chapter_id} item={item} tone={tone} onOpen={onOpen} />
      ))}
    </div>
  )
}

/** 短缓存：返回本页时先用旧数据撑开高度，避免滚动还原被压成 0 */
type StatsPageCache = {
  userId: string
  weekly: WeeklyReport | null
  stats: LearningStatsResponse | null
  reviewDueCount: number
  reviewQueuedCount: number
  reviewMasteredCount: number
  radarScore: number | null
  chapterStats: StudentChapterStatsResponse | null
}
let statsPageCache: StatsPageCache | null = null

export default function Stats() {
  const navigate = useNavigate()
  const [searchParams, setSearchParams] = useSearchParams()
  const profile = useAuthStore((s) => s.profile)
  const cached = profile?.user_id && statsPageCache?.userId === profile.user_id ? statsPageCache : null
  const [loading, setLoading] = useState(!cached)
  const [error, setError] = useState<string | null>(null)

  const [weekly, setWeekly] = useState<WeeklyReport | null>(cached?.weekly ?? null)
  const [radarScore, setRadarScore] = useState<number | null>(cached?.radarScore ?? null)
  const [stats, setStats] = useState<LearningStatsResponse | null>(cached?.stats ?? null)
  const [reviewDueCount, setReviewDueCount] = useState(cached?.reviewDueCount ?? 0)
  const [reviewQueuedCount, setReviewQueuedCount] = useState(cached?.reviewQueuedCount ?? 0)
  const [reviewMasteredCount, setReviewMasteredCount] = useState(cached?.reviewMasteredCount ?? 0)
  const [refreshTick, setRefreshTick] = useState(0)
  const courseFromUrl = searchParams.get("course") || ""
  const [chapterStats, setChapterStats] = useState<StudentChapterStatsResponse | null>(
    cached?.chapterStats ?? null,
  )
  const [chapterLoading, setChapterLoading] = useState(false)
  const [chapterError, setChapterError] = useState<string | null>(null)

  const className = profile?.class_name || "未分班"
  const selectedCourseId = courseFromUrl || chapterStats?.course_id || ""

  useEffect(() => {
    const onVisible = () => {
      if (document.visibilityState === "visible") setRefreshTick((n) => n + 1)
    }
    document.addEventListener("visibilitychange", onVisible)
    return () => document.removeEventListener("visibilitychange", onVisible)
  }, [])

  useEffect(() => {
    if (!profile?.user_id) return

    let cancelled = false
    if (!statsPageCache || statsPageCache.userId !== profile.user_id) {
      setLoading(true)
    }
    setError(null)

    Promise.all([
      api.get<WeeklyReport>(`/api/reporting/weekly/${profile.user_id}`),
      api.get<LearningStatsResponse>(`/api/reporting/stats/${profile.user_id}`),
      api.get<{ due_count: number; queued_count?: number; mastered_count?: number }>("/api/course-reviews/summary").catch(() => ({
        data: { due_count: 0, queued_count: 0, mastered_count: 0 },
      })),
    ])
      .then(([wRes, sRes, reviewRes]) => {
        if (cancelled) return
        setWeekly(wRes.data)
        setStats(sRes.data)
        setReviewDueCount(reviewRes.data.due_count || 0)
        setReviewQueuedCount(reviewRes.data.queued_count || 0)
        setReviewMasteredCount(reviewRes.data.mastered_count || 0)
        statsPageCache = {
          userId: profile.user_id,
          weekly: wRes.data,
          stats: sRes.data,
          reviewDueCount: reviewRes.data.due_count || 0,
          reviewQueuedCount: reviewRes.data.queued_count || 0,
          reviewMasteredCount: reviewRes.data.mastered_count || 0,
          radarScore: statsPageCache?.userId === profile.user_id ? statsPageCache.radarScore : null,
          chapterStats: statsPageCache?.userId === profile.user_id ? statsPageCache.chapterStats : null,
        }
      })
      .catch((err) => {
        if (!cancelled) setError(getApiErrorMessage(err))
      })
      .finally(() => {
        if (!cancelled) setLoading(false)
      })

    return () => { cancelled = true }
  }, [profile?.user_id, refreshTick])

  useEffect(() => {
    if (!profile?.user_id) return
    let cancelled = false
    // 已有内容时静默换课，避免高度塌缩把滚动压回顶部
    const soft = Boolean(chapterStats)
    if (!soft) setChapterLoading(true)
    setChapterError(null)
    const params: Record<string, string> = {}
    if (courseFromUrl) params.course_id = courseFromUrl
    api
      .get<StudentChapterStatsResponse>(`/api/reporting/chapter-stats/${profile.user_id}`, { params })
      .then((res) => {
        if (cancelled) return
        setChapterStats(res.data)
        // 顶栏尚未写入 course 时，用接口默认课补上
        if (res.data.course_id && !courseFromUrl) {
          setSearchParams(
            (prev) => {
              const next = new URLSearchParams(prev)
              next.set("course", res.data.course_id!)
              return next
            },
            { replace: true },
          )
        }
        if (statsPageCache?.userId === profile.user_id) {
          statsPageCache = { ...statsPageCache, chapterStats: res.data }
        }
      })
      .catch((err) => {
        if (!cancelled) {
          if (!soft) setChapterStats(null)
          setChapterError(getApiErrorMessage(err, "章节学情加载失败"))
        }
      })
      .finally(() => {
        if (!cancelled) setChapterLoading(false)
      })
    return () => {
      cancelled = true
    }
    // chapterStats 故意不进依赖：仅用于判断是否静默刷新
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [profile?.user_id, courseFromUrl, refreshTick, setSearchParams])

  const totalHours = useMemo(() => {
    if (!stats) return "--"
    return (stats.total_study_minutes / 60).toFixed(1)
  }, [stats])

  const weaknessCount = useMemo(() => {
    if (!weekly) return 0
    return Object.keys(weekly.weaknesses ?? {}).length
  }, [weekly])

  const weeklyMinutes = useMemo(() => {
    if (!stats?.weekly_activity?.length) return 0
    return stats.weekly_activity.reduce((sum, m) => sum + (m || 0), 0)
  }, [stats])

  const chapterChartData = useMemo(
    () =>
      (chapterStats?.chapters || []).map((item) => ({
        id: item.chapter_id,
        label: shortChapterLabel(item.chapter_title),
        fullTitle: item.chapter_title,
        accuracy_rate: item.accuracy_rate,
        error_rate: item.error_rate,
        attempts: item.attempts,
      })),
    [chapterStats?.chapters],
  )

  const courseChapters = useMemo(() => chapterStats?.chapters || [], [chapterStats?.chapters])

  const weakChapters = useMemo(
    () =>
      [...courseChapters]
        .filter(
          (item) =>
            item.strength_level === "薄弱" || (item.attempts > 0 && item.error_rate >= 40),
        )
        .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0)),
    [courseChapters],
  )

  const strongChapters = useMemo(
    () =>
      [...courseChapters]
        .filter(
          (item) =>
            item.strength_level === "优势" || (item.attempts >= 3 && item.accuracy_rate >= 80),
        )
        .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0))
        .slice(0, 3),
    [courseChapters],
  )

  const betterChapters = useMemo(() => {
    if (strongChapters.length > 0) return strongChapters
    const isWeakLike = (item: StudentChapterStat) =>
      item.strength_level === "薄弱" || (item.attempts > 0 && item.error_rate >= 40)

    const preferred = [...courseChapters]
      .filter(
        (item) =>
          item.attempts >= 2 &&
          item.accuracy_rate >= 55 &&
          item.strength_level !== "薄弱" &&
          item.strength_level !== "暂无数据" &&
          !isWeakLike(item),
      )
      .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0))
      .slice(0, 3)
    if (preferred.length > 0) return preferred

    return [...courseChapters]
      .filter(
        (item) =>
          item.attempts > 0 &&
          item.strength_level !== "薄弱" &&
          item.strength_level !== "暂无数据" &&
          !isWeakLike(item),
      )
      .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0))
      .slice(0, 3)
  }, [courseChapters, strongChapters])

  const rightPanelIsRelative = strongChapters.length === 0 && betterChapters.length > 0
  const hasPracticeSample = useMemo(
    () => courseChapters.some((item) => item.attempts > 0),
    [courseChapters],
  )

  const accuracyPct = stats ? Math.round(stats.accuracy_rate * 100) : null

  const handleRadarLoaded = (radar: AbilityRadarResponse) => {
    setRadarScore(radar.overall_score)
    if (radar.course_id && radar.course_id !== courseFromUrl) {
      setSearchParams(
        (prev) => {
          const next = new URLSearchParams(prev)
          next.set("course", radar.course_id!)
          return next
        },
        { replace: true },
      )
    }
    if (profile?.user_id && statsPageCache?.userId === profile.user_id) {
      statsPageCache = { ...statsPageCache, radarScore: radar.overall_score }
    }
  }

  const setSelectedCourse = (courseId: string) => {
    if (!courseId || courseId === courseFromUrl) return
    setSearchParams(
      (prev) => {
        const next = new URLSearchParams(prev)
        next.set("course", courseId)
        return next
      },
      { replace: true },
    )
  }

  const openChapterReview = (item: StudentChapterStat) => {
    const cid = selectedCourseId
    if (!cid) {
      navigatePush(navigate, "/app/mastery-review")
      return
    }
    const params = new URLSearchParams({ course_id: cid, chapter_id: item.chapter_id })
    navigatePush(navigate, `/app/mastery-review?${params.toString()}`)
  }

  const goMasteryReview = () => {
    if (selectedCourseId) {
      navigatePush(navigate, `/app/mastery-review?course_id=${encodeURIComponent(selectedCourseId)}`)
      return
    }
    navigatePush(navigate, "/app/mastery-review")
  }

  const reviewLead = useMemo(() => {
    if (loading) {
      return { eyebrow: "加载中", headline: "正在汇总学情", narrative: "请稍候。" }
    }
    if (error) {
      return { eyebrow: "加载失败", headline: "暂时无法获取学情", narrative: "可稍后重试，或先继续班级课程练习。" }
    }
    if (!stats) {
      return {
        eyebrow: "暂无数据",
        headline: "完成练习后生成学情",
        narrative: "教师端「班级学情」看班级聚合，你在这里看个人反馈。",
      }
    }
    if ((accuracyPct ?? 0) >= 85 && weaknessCount <= 1) {
      return {
        eyebrow: "掌握良好",
        headline: "正确率稳定，可以继续推进课程",
        narrative: "薄弱点较少，适合进入下一章节或提高练习难度。",
      }
    }
    if (weaknessCount >= 3) {
      return {
        eyebrow: "需要巩固",
        headline: "有几处薄弱点，建议先复习再推进",
        narrative: "优先处理错题与薄弱知识点，再回到班级课程。",
      }
    }
    if (weeklyMinutes < 120) {
      return {
        eyebrow: "投入偏少",
        headline: "本周学习时长较少",
        narrative: "多完成几组班级课程练习，学情会更准确。",
      }
    }
    return {
      eyebrow: "状态良好",
      headline: "保持当前节奏即可",
      narrative: "继续班级课程练习，关注正确率与薄弱点变化。",
    }
  }, [accuracyPct, error, loading, stats, weaknessCount, weeklyMinutes])

  return (
    <div className="space-y-6 pb-10">
      <section className="relative overflow-hidden rounded-[1.75rem] border border-slate-200/80 bg-white shadow-[0_24px_80px_rgba(15,23,42,0.06)]">
        <div
          aria-hidden
          className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top_left,rgba(59,130,246,0.12),transparent_34%),radial-gradient(circle_at_top_right,rgba(16,185,129,0.10),transparent_30%),linear-gradient(180deg,#ffffff,#f8fafc)]"
        />
        <div className="relative grid gap-8 p-7 lg:grid-cols-[minmax(0,1.4fr)_minmax(260px,0.7fr)] lg:p-9">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-sky-700/80">StuAI · 我的学情</p>
            <p className="mt-1 text-sm text-slate-500">当前班级：{className} · 对应教师端「班级学情」</p>
            <div className="mt-5 inline-flex items-center gap-2 rounded-full border border-sky-100 bg-sky-50 px-3 py-1 text-xs font-semibold text-sky-700">
              <Lightbulb className="h-3.5 w-3.5" />
              {reviewLead.eyebrow}
            </div>
            <h1 className="mt-4 max-w-xl text-3xl font-semibold tracking-tight text-slate-900 lg:text-4xl">
              {reviewLead.headline}
            </h1>
            <p className="mt-3 max-w-xl text-sm leading-7 text-slate-500">{reviewLead.narrative}</p>
            <div className="mt-7 flex flex-wrap gap-3">
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/interactive-learning")}
                className="inline-flex h-11 items-center gap-2 rounded-full bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800"
              >
                <BookOpen className="h-4 w-4" />
                回到班级课程
              </button>
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/community")}
                className="inline-flex h-11 items-center gap-2 rounded-full border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                去社区提问
                <ArrowRight className="h-4 w-4" />
              </button>
            </div>
          </div>

          <div className="grid gap-3 sm:grid-cols-3 lg:grid-cols-1">
            <div className="rounded-2xl border border-slate-200/80 bg-white/90 p-4">
              <p className="text-[11px] font-semibold uppercase tracking-[0.16em] text-slate-400">正确率</p>
              <p className="mt-2 text-3xl font-semibold text-slate-900">
                {accuracyPct !== null ? `${accuracyPct}%` : "--"}
              </p>
            </div>
            <div className="rounded-2xl border border-slate-200/80 bg-white/90 p-4">
              <p className="text-[11px] font-semibold uppercase tracking-[0.16em] text-slate-400">本周投入</p>
              <p className="mt-2 text-3xl font-semibold text-slate-900">{weeklyMinutes}<span className="ml-1 text-sm font-medium text-slate-400">min</span></p>
            </div>
            <div className="rounded-2xl border border-slate-200/80 bg-white/90 p-4">
              <p className="text-[11px] font-semibold uppercase tracking-[0.16em] text-slate-400">薄弱点</p>
              <p className="mt-2 text-3xl font-semibold text-slate-900">{weaknessCount}</p>
            </div>
          </div>
        </div>
      </section>

      {loading && (
        <div className="flex items-center gap-2 text-sm text-slate-500">
          <Loader2 className="h-4 w-4 animate-spin text-emerald-600" />
          正在整理学情数据…
        </div>
      )}
      {error && (
        <div className="rounded-2xl border border-rose-200/80 bg-rose-50/70 px-5 py-4 text-sm text-rose-700">
          {error}
        </div>
      )}

      <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {[
          { label: "累计时长", value: totalHours, unit: "h", icon: Clock, tint: "text-emerald-700 bg-emerald-50" },
          { label: "完成练习", value: stats?.completed_exercises ?? "--", unit: "", icon: Target, tint: "text-sky-700 bg-sky-50" },
          { label: "连续天数", value: stats?.streak_days ?? "--", unit: "天", icon: Flame, tint: "text-amber-700 bg-amber-50" },
          { label: "综合评分", value: radarScore ?? "--", unit: "", icon: Trophy, tint: "text-violet-700 bg-violet-50" },
        ].map((item) => (
          <div
            key={item.label}
            className="rounded-[1.35rem] border border-slate-200/80 bg-white p-5 shadow-[0_12px_32px_rgba(15,23,42,0.04)]"
          >
            <div className="flex items-center justify-between">
              <p className="text-[11px] font-semibold uppercase tracking-[0.18em] text-slate-400">{item.label}</p>
              <span className={`flex h-9 w-9 items-center justify-center rounded-xl ${item.tint}`}>
                <item.icon className="h-4 w-4" />
              </span>
            </div>
            <p className="mt-4 text-3xl font-semibold tracking-tight text-slate-900">
              {item.value}
              {item.unit ? <span className="ml-1 text-sm font-medium text-slate-400">{item.unit}</span> : null}
            </p>
          </div>
        ))}
      </section>

      <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">章节学情</p>
          <h2 className="mt-2 text-lg font-semibold text-slate-900">我的章节优势与薄弱点</h2>
          <p className="mt-1 max-w-2xl text-sm text-slate-500">
            {className}
            {chapterStats?.course_title ? ` · ${chapterStats.course_title}` : ""}
            。只看你个人的作答；建议针对你最常错的致命知识点。点击章节可去掌握度复习。
          </p>
        </div>

        {chapterError ? (
          <div className="mt-5 rounded-2xl border border-rose-200 bg-rose-50/70 px-4 py-10 text-center text-sm text-rose-700">
            {chapterError}
          </div>
        ) : courseChapters.length === 0 ? (
          <div className="mt-5 rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-sm text-slate-500">
            {chapterLoading ? "正在分析章节强弱…" : "暂无章节数据，完成班级课程练习后会出现。"}
          </div>
        ) : (
          <div className="mt-5 grid gap-4 lg:grid-cols-2 lg:items-start">
            <div className="rounded-2xl border border-rose-100 bg-rose-50/40 p-4">
              <p className="text-xs font-semibold uppercase tracking-[0.14em] text-rose-700/80">薄弱点</p>
              <h3 className="mt-1 text-base font-semibold text-slate-900">
                {weakChapters.length > 0
                  ? "错误率偏高、需优先巩固"
                  : hasPracticeSample
                    ? "暂无突出薄弱章节"
                    : "尚无练习样本"}
              </h3>
              <div className="mt-3">
                <ExpandableStudentChapterList
                  items={weakChapters}
                  tone="weak"
                  onOpen={openChapterReview}
                  empty={
                    <p className="rounded-xl border border-dashed border-rose-100 bg-white/70 px-3 py-4 text-sm text-slate-500">
                      {hasPracticeSample
                        ? "已有练习，但尚未出现明显薄弱章节。"
                        : "你尚未作答，暂不判定错误率高低。"}
                    </p>
                  }
                />
              </div>
            </div>
            <div className="rounded-2xl border border-emerald-100 bg-emerald-50/40 p-4">
              <p className="text-xs font-semibold uppercase tracking-[0.14em] text-emerald-700/80">
                {betterChapters.length === 0
                  ? "优势"
                  : rightPanelIsRelative
                    ? "相对较好"
                    : "优势"}
              </p>
              <h3 className="mt-1 text-base font-semibold text-slate-900">
                {betterChapters.length > 0
                  ? rightPanelIsRelative
                    ? "正确率相对更高，可先巩固再拔高"
                    : "正确率较高、可尝试拓展"
                  : hasPracticeSample
                    ? "暂无明显优势章节"
                    : "尚无练习样本"}
              </h3>
              <div className="mt-3">
                <ExpandableStudentChapterList
                  items={betterChapters}
                  tone="strong"
                  onOpen={openChapterReview}
                  empty={
                    <p className="rounded-xl border border-dashed border-emerald-100 bg-white/70 px-3 py-4 text-sm text-slate-500">
                      {hasPracticeSample
                        ? "已有练习，但尚未形成可拓展的优势章节。"
                        : "你尚未作答，暂不判定正确率高低。"}
                    </p>
                  }
                />
              </div>
            </div>
          </div>
        )}
      </section>

      <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
        <div>
          <h2 className="text-lg font-semibold text-slate-900">章节正确率 / 错误率</h2>
          <div className="mt-1 flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between">
            <p className="text-sm text-slate-500">
              {className}
              {chapterStats?.course_title ? ` · ${chapterStats.course_title}` : ""}
              （按章节对比，便于定位薄弱知识点；与下方能力画像同一课程）
            </p>
            <div className="flex shrink-0 items-center gap-4 text-xs font-semibold text-slate-600">
              <span className="inline-flex items-center gap-1.5">
                <span className="h-2.5 w-2.5 rounded-sm bg-emerald-600" aria-hidden />
                正确率
              </span>
              <span className="inline-flex items-center gap-1.5">
                <span className="h-2.5 w-2.5 rounded-sm bg-rose-600" aria-hidden />
                错误率
              </span>
            </div>
          </div>
        </div>
        <div className="mt-6 h-80">
          {chapterError ? (
            <div className="flex h-full items-center justify-center rounded-2xl border border-rose-200 bg-rose-50/70 text-sm text-rose-700">
              {chapterError}
            </div>
          ) : chapterLoading && !chapterChartData.length ? (
            <div className="flex h-full items-center justify-center rounded-2xl border border-dashed border-slate-200 bg-slate-50 text-sm text-slate-500">
              正在加载章节数据…
            </div>
          ) : chapterChartData.length === 0 ? (
            <div className="flex h-full items-center justify-center rounded-2xl border border-dashed border-slate-200 bg-slate-50 text-sm text-slate-500">
              暂无章节作答数据，完成班级课程练习后会出现
            </div>
          ) : (
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={chapterChartData} margin={{ top: 24, right: 12, left: 0, bottom: 8 }}>
                <CartesianGrid stroke="rgba(15,23,42,0.06)" vertical={false} />
                <XAxis
                  dataKey="label"
                  tick={{ fill: "#94a3b8", fontSize: 12 }}
                  axisLine={false}
                  tickLine={false}
                  interval={0}
                  angle={chapterChartData.length > 8 ? -18 : 0}
                  textAnchor={chapterChartData.length > 8 ? "end" : "middle"}
                  height={chapterChartData.length > 8 ? 52 : 30}
                />
                <YAxis
                  domain={[0, 100]}
                  tick={{ fill: "#94a3b8", fontSize: 12 }}
                  axisLine={false}
                  tickLine={false}
                  unit="%"
                />
                <Tooltip
                  formatter={(value: number, name: string) => [`${value}%`, name]}
                  labelFormatter={(_, payload) => {
                    const row = payload?.[0]?.payload as { fullTitle?: string; attempts?: number } | undefined
                    if (!row?.fullTitle) return ""
                    return row.attempts ? `${row.fullTitle} · 作答 ${row.attempts} 次` : row.fullTitle
                  }}
                  contentStyle={{
                    borderRadius: 12,
                    border: "1px solid rgba(15,23,42,0.08)",
                    boxShadow: "0 8px 24px rgba(15,23,42,0.08)",
                  }}
                />
                <Bar dataKey="accuracy_rate" name="正确率" fill="#059669" radius={[6, 6, 0, 0]} maxBarSize={36}>
                  <LabelList
                    dataKey="accuracy_rate"
                    position="top"
                    formatter={(value: number) => `${value}%`}
                    style={{ fill: "#047857", fontSize: 10, fontWeight: 600 }}
                  />
                </Bar>
                <Bar dataKey="error_rate" name="错误率" fill="#e11d48" radius={[6, 6, 0, 0]} maxBarSize={36}>
                  <LabelList
                    dataKey="error_rate"
                    position="top"
                    formatter={(value: number) => `${value}%`}
                    style={{ fill: "#be123c", fontSize: 10, fontWeight: 600 }}
                  />
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          )}
        </div>
      </section>

      <section className="space-y-5">
        <div className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
          <h2 className="text-lg font-semibold text-slate-900">能力画像</h2>
          <p className="mt-1 text-sm text-slate-500">与顶栏所选课程对齐；多门课时可在顶栏切换</p>
          <div className="mt-4">
            {profile?.user_id ? (
              <CourseAbilityRadar
                userId={profile.user_id}
                initialCourseId={selectedCourseId || null}
                onLoaded={handleRadarLoaded}
                onCourseChange={setSelectedCourse}
                refreshKey={refreshTick}
                hideCourseSelect
                compact
              />
            ) : (
              <div className="rounded-xl border border-dashed border-slate-200 bg-slate-50/70 py-12 text-center text-sm text-slate-500">
                登录后查看能力画像
              </div>
            )}
          </div>
        </div>

        <div
          id="stats-mastery-review"
          className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]"
        >
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">掌握度复习</h2>
              <p className="mt-1 text-sm text-slate-500">
                与顶栏所选课程对齐；点此进入该课到期错题。
                {reviewDueCount > 0 ? `（全部课程合计 ${reviewDueCount} 道到期）` : "暂无到期项。"}
              </p>
            </div>
            <button
              type="button"
              onClick={goMasteryReview}
              className="inline-flex h-10 items-center gap-2 rounded-xl bg-slate-900 px-4 text-sm font-semibold text-white transition hover:bg-slate-800"
            >
              {reviewDueCount > 0 ? "去复习" : "查看队列"}
              <ArrowRight className="h-4 w-4" />
            </button>
          </div>
          {reviewDueCount > 0 ? (
            <div className="mt-5 flex items-center gap-3 rounded-xl border border-amber-100 bg-amber-50/80 px-4 py-4">
              <Target className="h-5 w-5 text-amber-600" />
              <p className="text-sm text-slate-700">
                答对会拉长复习间隔，答错会立刻回到今日队列。
              </p>
            </div>
          ) : (
            <div className="mt-5 flex items-center gap-3 rounded-xl border border-emerald-100 bg-emerald-50/70 px-4 py-4">
              <Trophy className="h-5 w-5 text-emerald-600" />
              <p className="text-sm text-slate-700">当前到期队列清空。章节练习答错后会自动入队。</p>
            </div>
          )}
          <div className="mt-4 grid grid-cols-3 gap-2 text-center sm:max-w-lg">
            <div className="rounded-xl border border-slate-100 bg-slate-50/80 px-2 py-3">
              <div className="text-lg font-semibold text-slate-900">{reviewDueCount}</div>
              <div className="mt-0.5 text-[11px] text-slate-500">今日到期</div>
            </div>
            <div className="rounded-xl border border-slate-100 bg-slate-50/80 px-2 py-3">
              <div className="text-lg font-semibold text-slate-900">{reviewQueuedCount}</div>
              <div className="mt-0.5 text-[11px] text-slate-500">队列中</div>
            </div>
            <div className="rounded-xl border border-slate-100 bg-slate-50/80 px-2 py-3">
              <div className="text-lg font-semibold text-slate-900">{reviewMasteredCount}</div>
              <div className="mt-0.5 text-[11px] text-slate-500">已掌握</div>
            </div>
          </div>
          <div className="mt-5 border-t border-slate-100 pt-5">
            <h3 className="text-sm font-semibold text-slate-800">本周薄弱点摘要</h3>
            <p className="mt-1 text-xs text-slate-500">
              {weaknessCount > 0 ? `本周有 ${weaknessCount} 个薄弱点` : "暂未发现明显薄弱点"}
            </p>
            {weekly && Object.keys(weekly.weaknesses ?? {}).length > 0 ? (
              <div className="mt-3 grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
                {Object.entries(weekly.weaknesses).slice(0, 3).map(([k, v]) => (
                  <div key={k} className="rounded-xl border border-slate-200/80 bg-slate-50/60 px-3 py-2.5">
                    <p className="text-sm font-semibold text-slate-900">{k}</p>
                    <p className="mt-0.5 line-clamp-2 text-xs leading-5 text-slate-500">{String(v)}</p>
                  </div>
                ))}
              </div>
            ) : null}
          </div>
        </div>
      </section>

      <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
        <h2 className="text-lg font-semibold text-slate-900">下一步建议</h2>
        <p className="mt-1 text-sm text-slate-500">基于本周练习给出的行动提示</p>
        <div className="mt-5 grid gap-2.5 sm:grid-cols-2">
          {weekly?.recommendations?.length ? (
            weekly.recommendations.slice(0, 4).map((r, idx) => (
              <div key={idx} className="flex items-start gap-3 rounded-xl bg-slate-50/70 px-4 py-3">
                <span className="mt-0.5 font-mono text-[11px] font-medium text-slate-400">
                  {String(idx + 1).padStart(2, "0")}
                </span>
                <p className="text-sm leading-6 text-slate-700">{r}</p>
              </div>
            ))
          ) : (
            <div className="rounded-xl border border-dashed border-slate-200 bg-slate-50/70 px-4 py-10 text-center text-sm text-slate-500 sm:col-span-2">
              完成更多练习后，这里会出现针对性建议
            </div>
          )}
        </div>
      </section>
    </div>
  )
}

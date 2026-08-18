import { useEffect, useMemo, useState } from "react"
import {
  Area,
  AreaChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts"

import { api, getApiErrorMessage } from "@/lib/api"
import type {
  AbilityRadarResponse,
  DailyDetailResponse,
  LearningStatsResponse,
  ReviewWeakChapter,
  WeeklyReport,
} from "@/lib/backendTypes"
import { CourseAbilityRadar, type CourseOption } from "@/components/learning/CourseAbilityRadar"

type StudentLearningPanelProps = {
  userId: string
  nickname?: string
  courses?: CourseOption[]
  initialCourseId?: string | null
  reviewSummary?: {
    due_count: number
    queued_count: number
    mastered_count: number
    weak_chapters?: ReviewWeakChapter[]
  } | null
}

const TOOLTIP_STYLE: React.CSSProperties = {
  background: "rgba(255,255,255,0.96)",
  border: "1px solid rgba(15,23,42,0.08)",
  borderRadius: "12px",
  padding: "10px 14px",
  boxShadow: "0 6px 20px rgba(15,23,42,0.06)",
  fontSize: "12px",
}

export function StudentLearningPanel({
  userId,
  courses,
  initialCourseId = null,
  reviewSummary = null,
}: StudentLearningPanelProps) {
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [weekly, setWeekly] = useState<WeeklyReport | null>(null)
  const [daily, setDaily] = useState<DailyDetailResponse | null>(null)
  const [stats, setStats] = useState<LearningStatsResponse | null>(null)
  const [radarScore, setRadarScore] = useState<number | null>(null)

  useEffect(() => {
    if (!userId) return
    let cancelled = false
    setLoading(true)
    setError(null)

    Promise.all([
      api.get<WeeklyReport>(`/api/reporting/weekly/${userId}`),
      api.get<DailyDetailResponse>(`/api/reporting/daily-detail/${userId}`),
      api.get<LearningStatsResponse>(`/api/reporting/stats/${userId}`),
    ])
      .then(([wRes, dRes, sRes]) => {
        if (cancelled) return
        setWeekly(wRes.data)
        setDaily(dRes.data)
        setStats(sRes.data)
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
  }, [userId])

  const accuracyPct = stats ? Math.round(stats.accuracy_rate * 100) : null
  const totalHours = stats ? (stats.total_study_minutes / 60).toFixed(1) : "--"
  const weeklyMinutes = useMemo(() => {
    if (!stats?.weekly_activity?.length) return 0
    return stats.weekly_activity.reduce((sum, m) => sum + (m || 0), 0)
  }, [stats])
  const weaknessCount = useMemo(() => Object.keys(weekly?.weaknesses ?? {}).length, [weekly])

  const trendData = useMemo(() => {
    if (!daily?.items?.length) return []
    return daily.items.map((item) => ({
      date: item.date.slice(5),
      做题数: item.exercises_count,
      正确数: item.correct_count,
    }))
  }, [daily])

  if (loading) {
    return <div className="py-12 text-center text-sm text-slate-500">正在加载该生学情…</div>
  }

  if (error) {
    return (
      <div className="rounded-xl border border-rose-100 bg-rose-50 px-4 py-8 text-center text-sm text-rose-700">
        {error}
      </div>
    )
  }

  return (
    <div className="max-h-[70vh] space-y-5 overflow-y-auto pr-1">
      {reviewSummary ? (
        <div className="rounded-xl border border-amber-100 bg-amber-50/60 px-4 py-4">
          <p className="text-xs font-semibold uppercase tracking-[0.14em] text-amber-800/80">掌握度复习</p>
          <div className="mt-3 grid gap-2 sm:grid-cols-3">
            <div className="rounded-lg bg-white/80 px-3 py-2.5">
              <p className="text-[11px] text-slate-500">待复习</p>
              <p className="mt-1 text-xl font-semibold text-amber-700">{reviewSummary.due_count}</p>
            </div>
            <div className="rounded-lg bg-white/80 px-3 py-2.5">
              <p className="text-[11px] text-slate-500">队列中</p>
              <p className="mt-1 text-xl font-semibold text-slate-900">{reviewSummary.queued_count}</p>
            </div>
            <div className="rounded-lg bg-white/80 px-3 py-2.5">
              <p className="text-[11px] text-slate-500">已掌握</p>
              <p className="mt-1 text-xl font-semibold text-emerald-700">{reviewSummary.mastered_count}</p>
            </div>
          </div>
          {(reviewSummary.weak_chapters?.length || 0) > 0 ? (
            <div className="mt-3 flex flex-wrap gap-2">
              {reviewSummary.weak_chapters!.map((item) => (
                <span
                  key={item.chapter_id}
                  className="inline-flex items-center gap-1 rounded-full border border-amber-200 bg-white px-2.5 py-1 text-[11px] font-semibold text-amber-900"
                >
                  {item.chapter_title}
                  <span className="text-amber-600">{item.open_count}</span>
                </span>
              ))}
            </div>
          ) : null}
        </div>
      ) : null}

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {[
          { label: "正确率", value: accuracyPct !== null ? `${accuracyPct}%` : "--" },
          { label: "完成练习", value: String(stats?.completed_exercises ?? "--") },
          { label: "累计时长", value: `${totalHours} h` },
          { label: "本周投入", value: `${weeklyMinutes} min` },
          { label: "连续天数", value: String(stats?.streak_days ?? "--") },
          { label: "薄弱点", value: String(weaknessCount) },
          { label: "综合评分", value: radarScore !== null ? String(radarScore) : "--" },
          { label: "练习总数", value: String(stats?.total_exercises ?? "--") },
        ].map((item) => (
          <div key={item.label} className="rounded-xl border border-slate-100 bg-slate-50/80 px-3 py-3">
            <p className="text-[11px] font-semibold uppercase tracking-[0.14em] text-slate-400">{item.label}</p>
            <p className="mt-1.5 text-xl font-semibold text-slate-900">{item.value}</p>
          </div>
        ))}
      </div>

      {/* 趋势单独一行，避免被右侧更高的能力画像撑出大片空白 */}
      <div className="rounded-xl border border-slate-100 bg-white p-4">
        <h3 className="text-sm font-semibold text-slate-900">近两周练习趋势</h3>
        {trendData.length > 0 ? (
          <div className="mt-3 h-44">
            <ResponsiveContainer width="100%" height="100%" debounce={1}>
              <AreaChart data={trendData} margin={{ top: 8, right: 8, left: -16, bottom: 0 }}>
                <CartesianGrid stroke="rgba(15,23,42,0.06)" vertical={false} />
                <XAxis dataKey="date" tick={{ fill: "#94a3b8", fontSize: 11 }} axisLine={false} tickLine={false} />
                <YAxis allowDecimals={false} tick={{ fill: "#94a3b8", fontSize: 11 }} axisLine={false} tickLine={false} />
                <Tooltip contentStyle={TOOLTIP_STYLE} />
                <Area type="monotone" dataKey="做题数" stroke="#10b981" fill="#10b98133" strokeWidth={1.75} />
                <Area type="monotone" dataKey="正确数" stroke="#4b7b9c" fill="#4b7b9c22" strokeWidth={1.75} />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        ) : (
          <div className="mt-3 rounded-lg border border-dashed border-slate-200 bg-slate-50 py-10 text-center text-xs text-slate-500">
            暂无练习轨迹
          </div>
        )}
      </div>

      <div className="rounded-xl border border-slate-100 bg-white p-4">
        <h3 className="text-sm font-semibold text-slate-900">能力画像</h3>
        <p className="mt-1 text-xs text-slate-500">按单门课程切换查看（教师端仅展示，不跳转学生复习队列）</p>
        <div className="mt-3">
          <CourseAbilityRadar
            userId={userId}
            courses={courses}
            initialCourseId={initialCourseId}
            compact
            showReviewLinks={false}
            onLoaded={(radar: AbilityRadarResponse) => setRadarScore(radar.overall_score)}
          />
        </div>
      </div>

      <div className="grid gap-4 lg:grid-cols-2 lg:items-start">
        <div className="rounded-xl border border-slate-100 bg-white p-4">
          <h3 className="text-sm font-semibold text-slate-900">薄弱点</h3>
          {weaknessCount > 0 ? (
            <div className="mt-3 space-y-2">
              {Object.entries(weekly?.weaknesses ?? {})
                .slice(0, 5)
                .map(([k, v]) => (
                  <div key={k} className="rounded-lg border border-slate-100 bg-slate-50 px-3 py-2.5">
                    <p className="text-sm font-medium text-slate-900">{k}</p>
                    <p className="mt-1 line-clamp-2 text-xs leading-5 text-slate-500">{String(v)}</p>
                  </div>
                ))}
            </div>
          ) : (
            <p className="mt-3 text-sm text-slate-500">暂未发现明显薄弱点</p>
          )}
        </div>

        <div className="rounded-xl border border-slate-100 bg-white p-4">
          <h3 className="text-sm font-semibold text-slate-900">学习建议</h3>
          {weekly?.recommendations?.length ? (
            <div className="mt-3 space-y-2">
              {weekly.recommendations.slice(0, 5).map((item, idx) => (
                <div key={idx} className="flex gap-2 rounded-lg bg-slate-50 px-3 py-2.5 text-sm text-slate-700">
                  <span className="font-mono text-[11px] text-slate-400">{String(idx + 1).padStart(2, "0")}</span>
                  <span className="leading-6">{item}</span>
                </div>
              ))}
            </div>
          ) : (
            <p className="mt-3 text-sm text-slate-500">完成更多练习后会出现针对性建议</p>
          )}

          {weekly?.highlights?.length ? (
            <div className="mt-4">
              <h4 className="text-xs font-semibold uppercase tracking-[0.14em] text-slate-400">本周亮点</h4>
              <ul className="mt-2 space-y-1.5">
                {weekly.highlights.slice(0, 4).map((item, idx) => (
                  <li key={idx} className="text-sm leading-6 text-slate-600">
                    · {item}
                  </li>
                ))}
              </ul>
            </div>
          ) : null}
        </div>
      </div>
    </div>
  )
}

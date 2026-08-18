import { useEffect, useMemo, useState } from "react"
import { useNavigate } from "react-router-dom"
import {
  PolarAngleAxis,
  PolarGrid,
  PolarRadiusAxis,
  Radar,
  RadarChart,
  ResponsiveContainer,
} from "recharts"

import { api, getApiErrorMessage } from "@/lib/api"
import type { AbilityRadarResponse } from "@/lib/backendTypes"
import { navigatePush } from "@/lib/navigateBack"

const CHART = {
  muted: "#94a3b8",
  grid: "rgba(15,23,42,0.06)",
  sage: "#10b981",
}

export type CourseOption = {
  course_id: string
  title: string
}

type CourseAbilityRadarProps = {
  userId: string
  /** 外部课程列表（如班级学情已有）；不传则用雷达接口返回的 available_courses */
  courses?: CourseOption[]
  initialCourseId?: string | null
  compact?: boolean
  onLoaded?: (radar: AbilityRadarResponse) => void
  /** 切换窗口回到前台时刷新，保证实时进度 */
  refreshKey?: number | string
  /** 是否展示薄弱章节 → 掌握度复习入口 */
  showReviewLinks?: boolean
  /** 隐藏课程下拉（由顶栏切换课程时使用） */
  hideCourseSelect?: boolean
  /** 当前查看课程变化时回调（学情页「去复习」需对齐） */
  onCourseChange?: (courseId: string) => void
}

function shortRadarLabel(raw: string) {
  const text = (raw || "")
    .replace(/^第[零一二三四五六七八九十百千\d]+章\s*[、.．:：\-—]?\s*/u, "")
    .replace(/^Chapter\s*\d+\s*[:：.\-]?\s*/i, "")
    .trim()
  const label = text || raw
  return label.length > 8 ? `${label.slice(0, 8)}…` : label
}

export function CourseAbilityRadar({
  userId,
  courses,
  initialCourseId = null,
  compact = false,
  onLoaded,
  refreshKey,
  showReviewLinks = true,
  hideCourseSelect = false,
  onCourseChange,
}: CourseAbilityRadarProps) {
  const navigate = useNavigate()
  const [courseId, setCourseId] = useState(initialCourseId || "")
  const [radar, setRadar] = useState<AbilityRadarResponse | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    setCourseId(initialCourseId || "")
  }, [initialCourseId, userId])

  useEffect(() => {
    if (!userId) return
    let cancelled = false
    setLoading(true)
    setError(null)

    const params: Record<string, string> = {}
    if (courseId) params.course_id = courseId

    api
      .get<AbilityRadarResponse>(`/api/reporting/radar/${userId}`, { params })
      .then((res) => {
        if (cancelled) return
        setRadar(res.data)
        onLoaded?.(res.data)
        const resolvedId = courseId || res.data.course_id || ""
        if (resolvedId) onCourseChange?.(resolvedId)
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
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [userId, courseId, refreshKey])

  const options = useMemo(() => {
    if (courses && courses.length > 0) return courses
    return (radar?.available_courses || []).map((c) => ({
      course_id: c.course_id,
      title: c.title,
    }))
  }, [courses, radar?.available_courses])

  const selectedId = courseId || radar?.course_id || options[0]?.course_id || ""

  const radarData = useMemo(() => {
    if (!radar?.data?.length) return []
    return radar.data.map((d) => ({
      category: shortRadarLabel(d.category),
      fullCategory: d.category,
      score: d.score,
      chapter_id: d.chapter_id,
    }))
  }, [radar])

  const weakDims = useMemo(() => {
    if (!radar?.data?.length) return []
    return radar.data
      .filter((d) => d.has_attempts && d.score < 60)
      .slice()
      .sort((a, b) => a.score - b.score)
      .slice(0, 4)
  }, [radar])

  const goReview = (chapterId?: string | null) => {
    const cid = selectedId || radar?.course_id
    if (!cid) {
      navigatePush(navigate, "/app/mastery-review")
      return
    }
    const params = new URLSearchParams({ course_id: cid })
    if (chapterId) params.set("chapter_id", chapterId)
    navigatePush(navigate, `/app/mastery-review?${params.toString()}`)
  }

  return (
    <div className={compact ? "space-y-3" : "space-y-4"}>
      {!hideCourseSelect && options.length > 0 && (
        <label className="block space-y-1.5">
          <span className="text-[11px] font-semibold uppercase tracking-[0.14em] text-slate-400">
            查看课程
          </span>
          <select
            value={selectedId}
            onChange={(event) => {
              const next = event.target.value
              setCourseId(next)
              onCourseChange?.(next)
            }}
            className="w-full rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-sm font-medium text-slate-800 outline-none transition focus:border-sky-300 focus:ring-4 focus:ring-sky-100"
          >
            {options.map((course) => (
              <option key={course.course_id} value={course.course_id}>
                {course.title}
              </option>
            ))}
          </select>
        </label>
      )}

      <p className="text-sm text-slate-500">
        {loading ? "正在加载能力画像…" : error || radar?.summary || "各维度表现"}
      </p>

      {loading ? (
        <div className="rounded-xl border border-dashed border-slate-200 bg-slate-50/70 py-14 text-center text-sm text-slate-500">
          加载中…
        </div>
      ) : error ? (
        <div className="rounded-xl border border-rose-100 bg-rose-50 py-10 text-center text-sm text-rose-700">
          {error}
        </div>
      ) : radarData.length > 0 ? (
        <>
          <div className={compact ? "h-52 w-full" : "h-56 w-full"}>
            <ResponsiveContainer width="100%" height="100%" debounce={1}>
              <RadarChart data={radarData} outerRadius="75%">
                <PolarGrid stroke={CHART.grid} />
                <PolarAngleAxis dataKey="category" tick={{ fill: CHART.muted, fontSize: 11 }} />
                <PolarRadiusAxis angle={30} domain={[0, 100]} tick={false} axisLine={false} />
                <Radar
                  name="能力值"
                  dataKey="score"
                  stroke={CHART.sage}
                  fill={CHART.sage}
                  fillOpacity={0.18}
                  strokeWidth={1.75}
                />
              </RadarChart>
            </ResponsiveContainer>
          </div>
          <div className="grid grid-cols-2 divide-x divide-slate-100 border-t border-slate-100 pt-4 text-center">
            <div>
              <div className="text-2xl font-semibold text-slate-900">{radar?.overall_score ?? 0}</div>
              <div className="mt-0.5 text-[11px] text-slate-400">综合评分</div>
            </div>
            <div>
              <div className="text-2xl font-semibold text-slate-900">{radar?.level ?? "--"}</div>
              <div className="mt-0.5 text-[11px] text-slate-400">当前等级</div>
            </div>
          </div>

          {weakDims.length > 0 ? (
            <div className="rounded-xl border border-amber-100 bg-amber-50/70 px-3 py-3">
              <p className="text-xs font-semibold text-amber-900">
                {showReviewLinks ? "薄弱章节 · 只看该章错题" : "薄弱章节（正确率偏低）"}
              </p>
              <p className="mt-1 text-[11px] leading-relaxed text-amber-800/80">
                {showReviewLinks
                  ? "点章节名进入该章筛选；看全部到期请用下方「掌握度复习 → 去复习」。"
                  : "仅展示该生能力画像中的薄弱章，不会跳转复习队列（复习题属于学生本人）。"}
              </p>
              <div className="mt-2 flex flex-wrap gap-2">
                {weakDims.map((dim) =>
                  showReviewLinks ? (
                    <button
                      key={`${dim.category}-${dim.chapter_id || dim.score}`}
                      type="button"
                      onClick={() => goReview(dim.chapter_id)}
                      className="inline-flex items-center gap-1.5 rounded-lg border border-amber-200 bg-white px-2.5 py-1.5 text-xs font-semibold text-amber-900 transition hover:bg-amber-50"
                    >
                      {shortRadarLabel(dim.category)}
                      <span className="font-medium text-amber-700/80">{dim.score}分</span>
                    </button>
                  ) : (
                    <span
                      key={`${dim.category}-${dim.chapter_id || dim.score}`}
                      className="inline-flex items-center gap-1.5 rounded-lg border border-amber-200 bg-white px-2.5 py-1.5 text-xs font-semibold text-amber-900"
                    >
                      {shortRadarLabel(dim.category)}
                      <span className="font-medium text-amber-700/80">{dim.score}分</span>
                    </span>
                  ),
                )}
              </div>
            </div>
          ) : null}
        </>
      ) : (
        <div className="rounded-xl border border-dashed border-slate-200 bg-slate-50/70 py-14 text-center text-sm text-slate-500">
          暂无章节维度，请先发布带章节的班级课程
        </div>
      )}
    </div>
  )
}

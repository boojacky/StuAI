import { useCallback, useEffect, useState } from "react"
import { useNavigate } from "react-router-dom"
import { BookOpen, Clock, FileText, LockKeyhole, RefreshCw, Unlock } from "lucide-react"

import { api, getApiErrorMessage } from "@/lib/api"
import type { CourseListResponse, CourseSummary } from "@/lib/backendTypes"
import { navigatePush } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"

function statusLabel(course: CourseSummary, isTeacher: boolean) {
  if (course.status === "published") return isTeacher ? "学生端可见" : "可学习"
  return "未发布"
}

export default function InteractiveLearning() {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const [courses, setCourses] = useState<CourseSummary[]>([])
  const [loading, setLoading] = useState(true)
  const [syncing, setSyncing] = useState(false)
  const [togglingId, setTogglingId] = useState<string | null>(null)
  const [lastSyncedAt, setLastSyncedAt] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const isTeacherAccount = profile?.role === "teacher" || profile?.role === "admin"
  const className = profile?.class_name || "未分班"

  const syncCourses = useCallback(async (showInitialLoader = false) => {
    if (showInitialLoader) {
      setLoading(true)
    } else {
      setSyncing(true)
    }
    setError(null)

    try {
      const response = await api.get<CourseListResponse>("/api/courses")
      setCourses(response.data.courses)
      setLastSyncedAt(new Date().toLocaleTimeString("zh-CN", {
        hour12: false,
        hour: "2-digit",
        minute: "2-digit",
        second: "2-digit",
      }))
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      if (showInitialLoader) {
        setLoading(false)
      }
      setSyncing(false)
    }
  }, [])

  useEffect(() => {
    void syncCourses(true)
    const intervalId = window.setInterval(() => void syncCourses(false), 5000)
    const handleFocus = () => void syncCourses(false)
    const handleVisibilityChange = () => {
      if (!document.hidden) void syncCourses(false)
    }

    window.addEventListener("focus", handleFocus)
    document.addEventListener("visibilitychange", handleVisibilityChange)

    return () => {
      window.clearInterval(intervalId)
      window.removeEventListener("focus", handleFocus)
      document.removeEventListener("visibilitychange", handleVisibilityChange)
    }
  }, [syncCourses])

  const toggleDownloadable = async (event: React.MouseEvent, course: CourseSummary) => {
    event.preventDefault()
    event.stopPropagation()
    if (!isTeacherAccount || togglingId) return

    const nextValue = !course.downloadable
    if (nextValue) {
      const confirmed = window.confirm("确定开锁吗？开锁后学生端将不再受只读限制。")
      if (!confirmed) return
    } else {
      const confirmed = window.confirm("确定改回只读吗？")
      if (!confirmed) return
    }

    setTogglingId(course.id)
    setError(null)
    try {
      const response = await api.patch<CourseSummary>(`/api/courses/${course.id}/downloadable`, {
        downloadable: nextValue,
      })
      setCourses((prev) => prev.map((item) => (item.id === course.id ? response.data : item)))
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setTogglingId(null)
    }
  }

  return (
    <div className="space-y-6 pb-10">
      <section className="relative overflow-hidden rounded-[1.75rem] border border-slate-200/80 bg-white p-7 shadow-[0_24px_80px_rgba(15,23,42,0.06)] lg:p-9">
        <div
          aria-hidden
          className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top_left,rgba(16,185,129,0.10),transparent_36%),linear-gradient(180deg,#ffffff,#f8fafc)]"
        />
        <div className="relative flex flex-col gap-5 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-emerald-700/80">
              {isTeacherAccount ? "StuAI · 课程管理" : "StuAI · 班级课程"}
            </p>
            <h1 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900">
              {isTeacherAccount ? "课程管理" : "班级课程"}
            </h1>
            <p className="mt-2 max-w-2xl text-sm leading-7 text-slate-500">
              {isTeacherAccount
                ? "先看学生端会看到的已发布课程。需要上传、生成或发布时，点击「管理我的课程」。"
                : `当前班级：${className}。教师发布后会在此实时同步，在线学习并完成练习。`}
            </p>
            {!loading && (
              <div className="mt-4 flex flex-wrap gap-2 text-xs font-semibold">
                <span className="rounded-full bg-slate-100 px-3 py-1.5 text-slate-600">
                  共 {courses.length} 门
                </span>
                {lastSyncedAt && (
                  <span className="rounded-full bg-emerald-50 px-3 py-1.5 text-emerald-700">
                    已同步 {lastSyncedAt}
                  </span>
                )}
              </div>
            )}
          </div>

          <div className="flex flex-wrap gap-2">
            <button
              type="button"
              onClick={() => void syncCourses(false)}
              className="inline-flex h-11 items-center justify-center gap-2 rounded-full border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-600 transition hover:bg-slate-50"
              title="立即同步课程"
            >
              <RefreshCw className={`h-4 w-4 ${syncing ? "animate-spin" : ""}`} />
              {syncing ? "同步中" : "立即同步"}
            </button>
            {isTeacherAccount && (
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/teacher/courses")}
                className="inline-flex h-11 items-center justify-center gap-2 rounded-full bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800"
              >
                <FileText className="h-4 w-4" />
                管理我的课程
              </button>
            )}
          </div>
        </div>
      </section>

      {error && (
        <div className="rounded-2xl border border-red-100 bg-red-50 px-4 py-3 text-sm text-red-600">
          {error}
        </div>
      )}

      {loading ? (
        <div className="flex h-72 flex-col items-center justify-center gap-4 rounded-[1.75rem] border border-dashed border-slate-200 bg-white">
          <div className="h-10 w-10 animate-spin rounded-full border-4 border-slate-100 border-t-slate-900" />
          <p className="text-sm font-medium text-slate-500">正在同步课程…</p>
        </div>
      ) : courses.length === 0 ? (
        <div className="flex h-72 flex-col items-center justify-center gap-3 rounded-[1.75rem] border border-dashed border-slate-200 bg-white text-center">
          <BookOpen className="h-12 w-12 text-slate-300" />
          <p className="text-base font-semibold text-slate-800">暂无可学习课程</p>
          <p className="max-w-sm text-sm text-slate-500">
            {isTeacherAccount
              ? "去「管理我的课程」上传并发布后，会出现在这里。"
              : "教师在课程管理发布后，学生端会实时看到。"}
          </p>
        </div>
      ) : (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {courses.map((course) => {
            const isLocked = !course.downloadable
            return (
              <button
                key={course.id}
                type="button"
                onClick={() => navigatePush(navigate, `/app/interactive-learning/${course.id}`)}
                className="group flex min-h-[15rem] flex-col justify-between rounded-[1.5rem] border border-slate-200/80 bg-white p-6 text-left shadow-[0_12px_32px_rgba(15,23,42,0.04)] transition-all hover:-translate-y-0.5 hover:border-slate-300 hover:shadow-lg"
              >
                <div className="space-y-4">
                  <div className="flex items-start justify-between gap-4">
                    <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600">
                      <BookOpen className="h-5 w-5" />
                    </div>
                    <span className={`rounded-full px-2.5 py-1 text-xs font-semibold ${
                      course.status === "published" ? "bg-emerald-50 text-emerald-600" : "bg-amber-50 text-amber-600"
                    }`}>
                      {statusLabel(course, isTeacherAccount)}
                    </span>
                  </div>

                  <div>
                    <h2 className="line-clamp-2 text-lg font-semibold text-slate-900 group-hover:text-emerald-700">
                      {course.title}
                    </h2>
                    <p className="mt-2 line-clamp-2 text-sm leading-6 text-slate-500">
                      {course.description || "教师上传材料后由 AI 生成的标准化课程。"}
                    </p>
                  </div>
                </div>

                <div className="mt-5 grid grid-cols-3 gap-2 border-t border-slate-100 pt-4 text-xs text-slate-500">
                  <span className="inline-flex items-center gap-1.5">
                    <FileText className="h-3.5 w-3.5" />
                    {course.chapter_count} 章
                  </span>
                  <span className="inline-flex items-center gap-1.5">
                    <Clock className="h-3.5 w-3.5" />
                    {course.exercise_count} 题
                  </span>
                  {isTeacherAccount ? (
                    <span
                      role="button"
                      tabIndex={0}
                      onClick={(event) => void toggleDownloadable(event, course)}
                      onKeyDown={(event) => {
                        if (event.key === "Enter" || event.key === " ") {
                          void toggleDownloadable(event as unknown as React.MouseEvent, course)
                        }
                      }}
                      title={isLocked ? "点击开锁" : "点击改回只读"}
                      className={`inline-flex items-center gap-1.5 rounded-full px-2 py-1 font-semibold transition ${
                        isLocked
                          ? "bg-slate-100 text-slate-600 hover:bg-slate-200"
                          : "bg-emerald-50 text-emerald-700 hover:bg-emerald-100"
                      } ${togglingId === course.id ? "opacity-60" : ""}`}
                    >
                      {isLocked ? <LockKeyhole className="h-3.5 w-3.5" /> : <Unlock className="h-3.5 w-3.5" />}
                      {togglingId === course.id ? "处理中" : isLocked ? "只读" : "已开锁"}
                    </span>
                  ) : (
                    <span className="inline-flex items-center gap-1.5">
                      {isLocked ? <LockKeyhole className="h-3.5 w-3.5" /> : <Unlock className="h-3.5 w-3.5" />}
                      {isLocked ? "只读" : "已开锁"}
                    </span>
                  )}
                </div>
              </button>
            )
          })}
        </div>
      )}
    </div>
  )
}

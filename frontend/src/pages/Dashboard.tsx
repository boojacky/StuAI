import { useEffect, useMemo, useRef, useState } from "react"
import { useNavigate } from "react-router-dom"
import {
  ArrowRight,
  BookOpen,
  BarChart3,
  CheckCircle2,
  Clock3,
  MessagesSquare,
  Sparkles,
  Users,
} from "lucide-react"

import { Icon } from "@/components/ui/Icon"
import { api, getApiErrorMessage } from "@/lib/api"
import type {
  CourseListResponse,
  CourseSummary,
  DashboardDataResponse,
  LLMConfigListResponse,
  SystemLLMStatusResponse,
} from "@/lib/backendTypes"
import { useAuthStore } from "@/stores/auth"
import TeacherOverview from "@/pages/TeacherOverview"
import { navigatePush } from "@/lib/navigateBack"

export default function Dashboard() {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)

  const [dashboardData, setDashboardData] = useState<DashboardDataResponse | null>(null)
  const [courses, setCourses] = useState<CourseSummary[]>([])
  const [reviewDueCount, setReviewDueCount] = useState(0)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [showApiError, setShowApiError] = useState(false)
  const [apiStatusMessage, setApiStatusMessage] = useState("")
  const apiErrorTimerRef = useRef<number | null>(null)

  const isTeacherAccount = profile?.role === "teacher" || profile?.role === "admin"
  const name = profile?.portrait?.nickname || "同学"
  const className = profile?.class_name || "未分班"

  const apiStatusTitle = useMemo(() => {
    if (!apiStatusMessage) return "AI 服务连接失败"
    if (apiStatusMessage.includes("系统 LLM 未启用或未配置 API Key")) {
      return "未找到可用 LLM 配置"
    }
    return "AI 服务连接失败"
  }, [apiStatusMessage])

  useEffect(() => {
    if (isTeacherAccount) return
    if (!profile?.user_id) return

    let cancelled = false
    setLoading(true)
    setError(null)

    Promise.all([
      api.get<DashboardDataResponse>(`/api/reporting/dashboard/${profile.user_id}`),
      api.get<CourseListResponse>("/api/courses"),
      api.get<{ due_count: number }>("/api/course-reviews/summary").catch(() => ({ data: { due_count: 0 } })),
    ])
      .then(([dashRes, courseRes, reviewRes]) => {
        if (cancelled) return
        setDashboardData(dashRes.data)
        // 只展示教师发布的班级课程，避免旧学科数据混入
        setCourses(courseRes.data.courses.filter((c) => c.status === "published"))
        setReviewDueCount(reviewRes.data.due_count || 0)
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
  }, [profile?.user_id, isTeacherAccount])

  useEffect(() => {
    if (!profile?.user_id || isTeacherAccount) return

    const scheduleHideApiError = () => {
      if (apiErrorTimerRef.current) {
        window.clearTimeout(apiErrorTimerRef.current)
      }
      apiErrorTimerRef.current = window.setTimeout(() => {
        setShowApiError(false)
        apiErrorTimerRef.current = null
      }, 5000)
    }

    const checkApiStatus = async () => {
      try {
        const res = await api.get<SystemLLMStatusResponse>("/api/llm-config/status")
        if (!res.data.connected) {
          const personalConfigs = await api.get<LLMConfigListResponse>("/api/llm-config/")
          const hasActivePersonalConfig = personalConfigs.data.configs.some((config) => config.is_active)
          if (hasActivePersonalConfig) {
            setShowApiError(false)
            setApiStatusMessage("")
            return
          }

          setApiStatusMessage(`${res.data.message}；当前账号也没有启用中的个人 LLM 配置`)
          setShowApiError(true)
          scheduleHideApiError()
        }
      } catch {
        setApiStatusMessage("无法连接到服务器")
        setShowApiError(true)
        scheduleHideApiError()
      }
    }

    void checkApiStatus()

    return () => {
      if (apiErrorTimerRef.current) {
        window.clearTimeout(apiErrorTimerRef.current)
        apiErrorTimerRef.current = null
      }
    }
  }, [profile?.user_id, isTeacherAccount])

  const completedExercises = dashboardData?.stats?.completed_exercises || 0
  const streakDays = dashboardData?.stats?.streak_days || 0
  const accuracyRate = Math.round((dashboardData?.stats?.accuracy_rate || 0) * 100)
  const totalStudyHours = ((dashboardData?.stats?.total_study_minutes || 0) / 60).toFixed(1)

  const todayFocus = useMemo(() => {
    const items: Array<{ title: string; desc: string; action: () => void; tone: string }> = []

    if (reviewDueCount > 0) {
      items.unshift({
        title: `掌握度复习 · ${reviewDueCount} 道到期`,
        desc: "错题间隔复习，答对拉长间隔，答错立刻再练",
        action: () => navigatePush(navigate, "/app/mastery-review"),
        tone: "border-amber-200 bg-amber-50/70",
      })
    }

    if (courses.length > 0) {
      const first = courses[0]
      items.push({
        title: `继续学习《${first.title}》`,
        desc: "进入班级课程，学习教师发布的章节与练习",
        action: () => navigatePush(navigate, `/app/interactive-learning/${first.id}`),
        tone: "border-emerald-200 bg-emerald-50/70",
      })
    } else {
      items.push({
        title: className === "未分班" ? "尚未分班，请先申请加入班级" : "教师尚未发布课程",
        desc: className === "未分班"
          ? "点击前往申请入班，选择老师和班级后提交，老师批准后即可学习班课"
          : "教师在课程管理发布后，这里会实时出现",
        action: () => navigatePush(navigate, className === "未分班" ? "/app/join-class" : "/app/interactive-learning"),
        tone: "border-amber-200 bg-amber-50/70",
      })
    }

    if (completedExercises > 0) {
      items.push({
        title: "查看我的学情",
        desc: `已完成 ${completedExercises} 题 · 正确率 ${accuracyRate}%`,
        action: () => navigatePush(navigate, "/app/stats"),
        tone: "border-sky-200 bg-sky-50/70",
      })
    }

    items.push({
      title: "有问题去学习社区",
      desc: "提问、讨论，与教师端同一社区实时同步",
      action: () => navigatePush(navigate, "/app/community"),
      tone: "border-violet-200 bg-violet-50/70",
    })

    return items.slice(0, 3)
  }, [accuracyRate, className, completedExercises, courses, navigate, reviewDueCount])

  if (isTeacherAccount) {
    return <TeacherOverview />
  }

  return (
    <div className="space-y-6 pb-10">
      {showApiError && (
        <div className="fixed top-4 right-4 z-50 animate-slide-in-from-top">
          <div className="flex max-w-sm items-center gap-3 rounded-2xl bg-red-500 px-4 py-3 text-white shadow-lg">
            <Icon icon="solar:danger-triangle-bold-duotone" className="h-6 w-6 flex-shrink-0" />
            <div className="flex-1">
              <p className="text-sm font-medium">{apiStatusTitle}</p>
              <p className="mt-0.5 text-xs text-red-100">
                {apiStatusTitle === apiStatusMessage
                  ? "主页使用的是系统默认 LLM 配置，可在服务器配置中启用或补充 API Key"
                  : (apiStatusMessage || "请检查网络或 API 配置")}
              </p>
            </div>
            <button onClick={() => setShowApiError(false)} className="text-red-200 transition-colors hover:text-white">
              ×
            </button>
          </div>
        </div>
      )}

      <section
        data-testid="dashboard-focus-hero"
        className="relative overflow-hidden rounded-[1.75rem] border border-slate-200/80 bg-white shadow-[0_24px_80px_rgba(15,23,42,0.06)]"
      >
        <div
          aria-hidden
          className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top_left,rgba(16,185,129,0.12),transparent_34%),radial-gradient(circle_at_top_right,rgba(59,130,246,0.10),transparent_30%),linear-gradient(180deg,#ffffff,#f8fafc)]"
        />
        <div className="relative grid gap-8 p-7 lg:grid-cols-[minmax(0,1.35fr)_minmax(280px,0.75fr)] lg:p-9">
          <div>
            <div className="flex items-center gap-3">
              <img src="/stuai-icon.png?v=2" alt="" className="h-11 w-11 object-contain" />
              <div>
                <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-sky-700/80">StuAI · 学习主页</p>
                <p className="mt-1 text-sm text-slate-500">当前班级：{className}</p>
              </div>
            </div>
            <h1 className="mt-6 text-3xl font-semibold tracking-tight text-slate-900 lg:text-4xl">
              你好，{name}
            </h1>
            <p className="mt-3 max-w-xl text-sm leading-7 text-slate-500">
              教师发布课程后会实时出现在这里。先学班课、再看学情，有问题去社区。
            </p>
            <div className="mt-7 flex flex-wrap gap-3">
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/interactive-learning")}
                className="inline-flex h-11 items-center gap-2 rounded-full bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800"
              >
                <BookOpen className="h-4 w-4" />
                班级课程
                {courses.length > 0 ? (
                  <span className="rounded-full bg-white/15 px-2 py-0.5 text-[11px]">{courses.length} 门</span>
                ) : null}
              </button>
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/stats")}
                className="inline-flex h-11 items-center gap-2 rounded-full border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <BarChart3 className="h-4 w-4" />
                我的学情
              </button>
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/join-class")}
                className="inline-flex h-11 items-center gap-2 rounded-full border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <Users className="h-4 w-4" />
                {className === "未分班" ? "申请入班" : "申请换班"}
                {className === "未分班" ? (
                  <span className="rounded-full bg-amber-50 px-2 py-0.5 text-[11px] text-amber-700">未分班</span>
                ) : (
                  <span className="rounded-full bg-sky-50 px-2 py-0.5 text-[11px] text-sky-700">{className}</span>
                )}
              </button>
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/community")}
                className="inline-flex h-11 items-center gap-2 rounded-full border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <MessagesSquare className="h-4 w-4" />
                学习社区
              </button>
            </div>
          </div>

          <div className="rounded-[1.35rem] border border-slate-200/80 bg-white/80 p-5 backdrop-blur-sm">
            <div className="flex items-center gap-2">
              <Sparkles className="h-4 w-4 text-emerald-600" />
              <h2 className="text-sm font-semibold text-slate-900">今日待办</h2>
            </div>
            <div className="mt-4 space-y-3">
              {loading ? (
                <div className="rounded-2xl border border-dashed border-slate-200 px-4 py-8 text-center text-sm text-slate-400">
                  正在汇总…
                </div>
              ) : (
                todayFocus.map((item) => (
                  <button
                    key={item.title}
                    type="button"
                    onClick={item.action}
                    className={`flex w-full items-start justify-between gap-3 rounded-2xl border px-4 py-3 text-left transition hover:brightness-[0.99] ${item.tone}`}
                  >
                    <div>
                      <p className="text-sm font-semibold text-slate-900">{item.title}</p>
                      <p className="mt-1 text-xs leading-5 text-slate-600">{item.desc}</p>
                    </div>
                    <ArrowRight className="mt-0.5 h-4 w-4 shrink-0 text-slate-400" />
                  </button>
                ))
              )}
            </div>
          </div>
        </div>
      </section>

      {error && (
        <div className="rounded-2xl border border-rose-100 bg-rose-50 px-4 py-3 text-sm text-rose-700">
          {error}
          <button
            type="button"
            className="ml-3 font-semibold underline"
            onClick={() => window.location.reload()}
          >
            重试
          </button>
        </div>
      )}

      <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {[
          {
            label: "班级课程",
            value: loading ? "—" : courses.length,
            hint: courses.length > 0 ? "教师已发布，可直接学习" : "等待教师发布",
            icon: BookOpen,
            tint: "text-emerald-700 bg-emerald-50",
          },
          {
            label: "已完成练习",
            value: loading ? "—" : completedExercises,
            hint: accuracyRate > 0 ? `正确率 ${accuracyRate}%` : "开始练习后会有反馈",
            icon: CheckCircle2,
            tint: "text-sky-700 bg-sky-50",
          },
          {
            label: "连续学习",
            value: loading ? "—" : streakDays,
            hint: streakDays > 0 ? "天" : "今天很适合重新起步",
            icon: Clock3,
            tint: "text-amber-700 bg-amber-50",
          },
          {
            label: "累计投入",
            value: loading ? "—" : `${totalStudyHours}h`,
            hint: "保持节奏比一次冲刺更重要",
            icon: BarChart3,
            tint: "text-violet-700 bg-violet-50",
          },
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
            <p className="mt-4 text-3xl font-semibold tracking-tight text-slate-900">{item.value}</p>
            <p className="mt-2 text-xs leading-5 text-slate-500">{item.hint}</p>
          </div>
        ))}
      </section>

      <section className="rounded-[1.75rem] border border-slate-200/80 bg-white p-6 shadow-[0_18px_60px_rgba(15,23,42,0.05)] lg:p-7">
        <div className="flex flex-wrap items-end justify-between gap-3">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-slate-400">实时同步</p>
            <h2 className="mt-2 text-xl font-semibold tracking-tight text-slate-900">教师发布的课程</h2>
            <p className="mt-1 text-sm text-slate-500">与教师端课程管理实时对应，发布后立即可见</p>
          </div>
          <button
            type="button"
            onClick={() => navigatePush(navigate, "/app/interactive-learning")}
            className="inline-flex items-center gap-1.5 text-sm font-semibold text-slate-700 transition hover:text-slate-900"
          >
            查看全部
            <ArrowRight className="h-4 w-4" />
          </button>
        </div>

        {loading ? (
          <div className="mt-6 rounded-2xl border border-dashed border-slate-200 px-4 py-12 text-center text-sm text-slate-400">
            正在同步课程…
          </div>
        ) : courses.length === 0 ? (
          <div className="mt-6 rounded-2xl border border-dashed border-slate-200 bg-slate-50/70 px-4 py-12 text-center">
            <BookOpen className="mx-auto h-10 w-10 text-slate-300" />
            <p className="mt-3 text-sm font-semibold text-slate-700">暂无已发布课程</p>
            <p className="mt-1 text-xs text-slate-500">教师在课程管理发布后，这里会自动更新</p>
          </div>
        ) : (
          <div className="mt-6 grid gap-4 md:grid-cols-2 xl:grid-cols-3">
            {courses.slice(0, 3).map((course) => (
              <button
                key={course.id}
                type="button"
                onClick={() => navigatePush(navigate, `/app/interactive-learning/${course.id}`)}
                className="group flex flex-col rounded-2xl border border-slate-200 bg-slate-50/50 p-5 text-left transition hover:border-slate-300 hover:bg-white hover:shadow-md"
              >
                <div className="flex items-start justify-between gap-3">
                  <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600">
                    <BookOpen className="h-5 w-5" />
                  </span>
                  <span className="rounded-full bg-emerald-50 px-2.5 py-1 text-[11px] font-semibold text-emerald-700">
                    {course.downloadable ? "已开锁" : "只读"}
                  </span>
                </div>
                <h3 className="mt-4 line-clamp-2 text-base font-semibold text-slate-900 group-hover:text-emerald-700">
                  {course.title}
                </h3>
                <p className="mt-2 line-clamp-2 text-xs leading-5 text-slate-500">
                  {course.description || "AI 排版课程 · 在线学习与练习"}
                </p>
                <div className="mt-4 flex items-center gap-3 text-[11px] text-slate-500">
                  <span>{course.chapter_count} 章</span>
                  <span>{course.exercise_count} 题</span>
                </div>
              </button>
            ))}
          </div>
        )}
      </section>
    </div>
  )
}

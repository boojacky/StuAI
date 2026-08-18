import { useEffect, useMemo, useState } from "react"
import { useNavigate } from "react-router-dom"
import {
  AlertTriangle,
  ArrowRight,
  BookOpen,
  CheckCircle2,
  Clock3,
  MessagesSquare,
  PenLine,
  Sparkles,
  Users,
} from "lucide-react"

import { api, getApiErrorMessage } from "@/lib/api"
import { navigatePush } from "@/lib/navigateBack"
import type { AttentionStudentsResponse, ClassStudentRow, TeacherOverviewResponse } from "@/lib/backendTypes"
import { useAuthStore } from "@/stores/auth"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"

function statusTone(status: string) {
  if (status === "需关注") return "bg-amber-50 text-amber-700 ring-1 ring-amber-100"
  if (status === "未开始") return "bg-slate-100 text-slate-600 ring-1 ring-slate-200"
  if (status === "活跃") return "bg-emerald-50 text-emerald-700 ring-1 ring-emerald-100"
  return "bg-sky-50 text-sky-700 ring-1 ring-sky-100"
}

function formatRelative(value?: string | null) {
  if (!value) return "暂无活跃记录"
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return "暂无活跃记录"
  const diff = Date.now() - date.getTime()
  const hours = Math.floor(diff / 3600000)
  if (hours < 1) return "刚刚活跃"
  if (hours < 24) return `${hours} 小时前`
  const days = Math.floor(hours / 24)
  if (days < 7) return `${days} 天前`
  return date.toLocaleDateString("zh-CN", { month: "numeric", day: "numeric" })
}

const ATTENTION_PREVIEW = 4

export default function TeacherOverview() {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const [data, setData] = useState<TeacherOverviewResponse | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [attentionModalOpen, setAttentionModalOpen] = useState(false)
  const [fullAttention, setFullAttention] = useState<ClassStudentRow[]>([])
  const [fullAttentionLoading, setFullAttentionLoading] = useState(false)
  const [fullAttentionError, setFullAttentionError] = useState<string | null>(null)

  useEffect(() => {
    let cancelled = false
    setLoading(true)
    setError(null)
    api
      .get<TeacherOverviewResponse>("/api/teacher/overview")
      .then((res) => {
        if (!cancelled) setData(res.data)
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
  }, [])

  const name = profile?.portrait?.nickname || "老师"
  const draftCount = data?.course_draft ?? 0
  const attentionStudents = data?.attention_students || []
  const attentionCount = data?.attention_total ?? attentionStudents.length
  const joinPending = data?.pending_class_join ?? 0
  const visibleAttention = attentionStudents.slice(0, ATTENTION_PREVIEW)

  const openAttentionModal = () => {
    setAttentionModalOpen(true)
    setFullAttentionError(null)
    setFullAttentionLoading(true)
    api
      .get<AttentionStudentsResponse>("/api/teacher/attention-students")
      .then((res) => {
        setFullAttention(res.data.students || [])
      })
      .catch((err) => {
        setFullAttention([])
        setFullAttentionError(getApiErrorMessage(err, "加载需要关注名单失败"))
      })
      .finally(() => setFullAttentionLoading(false))
  }

  const todayFocus = useMemo(() => {
    if (!data) return []
    const items: Array<{ title: string; desc: string; action: () => void; tone: string }> = []
    if ((data.pending_class_join ?? 0) > 0) {
      items.push({
        title: `${data.pending_class_join} 条入班申请待审批`,
        desc: "可逐条或批量通过 / 拒绝",
        action: () => navigatePush(navigate, "/app/class-join-requests"),
        tone: "border-violet-200 bg-violet-50/70",
      })
    }
    if (data.course_draft > 0) {
      items.push({
        title: `还有 ${data.course_draft} 门草稿待发布`,
        desc: "确认章节与练习后发布到班级",
        action: () => navigatePush(navigate, "/app/teacher/courses"),
        tone: "border-amber-200 bg-amber-50/70",
      })
    }
    if ((data.attention_total ?? data.attention_students.length) > 0) {
      items.push({
        title: `${data.attention_total ?? data.attention_students.length} 名学生需要关注`,
        desc: "长期未练或正确率偏低",
        action: () => openAttentionModal(),
        tone: "border-rose-200 bg-rose-50/70",
      })
    }
    if (data.pending_community_posts > 0) {
      items.push({
        title: `社区近 7 日有 ${data.pending_community_posts} 条新帖`,
        desc: "可以去答疑或发课程提示",
        action: () => navigatePush(navigate, "/app/community"),
        tone: "border-sky-200 bg-sky-50/70",
      })
    }
    if (items.length === 0) {
      items.push({
        title: "今日暂无紧急事项",
        desc: "可以继续完善课程，或巡看班级学情",
        action: () => navigatePush(navigate, "/app/interactive-learning"),
        tone: "border-emerald-200 bg-emerald-50/70",
      })
    }
    return items.slice(0, 3)
  }, [data, navigate])

  return (
    <div className="space-y-6 pb-10">
      {/* Hero */}
      <section className="relative overflow-hidden rounded-[1.75rem] border border-slate-200/80 bg-white shadow-[0_24px_80px_rgba(15,23,42,0.06)]">
        <div
          aria-hidden
          className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top_left,rgba(16,185,129,0.12),transparent_34%),radial-gradient(circle_at_top_right,rgba(59,130,246,0.10),transparent_30%),linear-gradient(180deg,#ffffff,#f8fafc)]"
        />
        <div className="relative grid gap-8 p-7 lg:grid-cols-[minmax(0,1.35fr)_minmax(280px,0.75fr)] lg:p-9">
          <div>
            <div className="flex items-center gap-3">
              <img src="/stuai-icon.png?v=2" alt="" className="h-11 w-11 object-contain" />
              <div>
                <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-emerald-700/80">StuAI · 教学总览</p>
                <p className="mt-1 text-sm text-slate-500">教师工作台</p>
              </div>
            </div>
            <h1 className="mt-6 text-3xl font-semibold tracking-tight text-slate-900 lg:text-4xl">
              你好，{name}
            </h1>
            <p className="mt-3 max-w-xl text-sm leading-7 text-slate-500">
              一眼看清课程、班级和学生状态。先处理今日待办，再进入工坊或学情深挖。
            </p>
            <div className="mt-7 flex flex-wrap gap-3">
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/interactive-learning")}
                className="inline-flex h-11 items-center gap-2 rounded-full bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800"
              >
                <PenLine className="h-4 w-4" />
                课程管理
                {draftCount > 0 ? (
                  <span className="rounded-full bg-white/15 px-2 py-0.5 text-[11px]">{draftCount} 草稿</span>
                ) : null}
              </button>
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/class-insights")}
                className="inline-flex h-11 items-center gap-2 rounded-full border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <Users className="h-4 w-4" />
                班级学情
                {attentionCount > 0 ? (
                  <span className="rounded-full bg-amber-50 px-2 py-0.5 text-[11px] text-amber-700">{attentionCount} 关注</span>
                ) : null}
              </button>
              <button
                type="button"
                onClick={() => navigatePush(navigate, "/app/class-join-requests")}
                className="inline-flex h-11 items-center gap-2 rounded-full border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <Users className="h-4 w-4" />
                入班审批
                {joinPending > 0 ? (
                  <span className="rounded-full bg-violet-50 px-2 py-0.5 text-[11px] text-violet-700">{joinPending}</span>
                ) : null}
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

      {/* Metrics */}
      <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {[
          {
            label: "课程",
            value: data?.course_total ?? "—",
            hint: data ? `已发布 ${data.course_published} · 草稿 ${data.course_draft}` : "加载中",
            icon: BookOpen,
            tint: "text-emerald-700 bg-emerald-50",
          },
          {
            label: "覆盖班级",
            value: data?.class_count ?? "—",
            hint: data ? `在籍学生 ${data.student_count}` : "加载中",
            icon: Users,
            tint: "text-sky-700 bg-sky-50",
          },
          {
            label: "近 7 日活跃",
            value: data?.active_students_7d ?? "—",
            hint: data ? `练习 ${data.attempts_7d} 次` : "加载中",
            icon: Clock3,
            tint: "text-violet-700 bg-violet-50",
          },
          {
            label: "近 7 日正确率",
            value: data ? `${data.avg_accuracy_7d}%` : "—",
            hint: data ? `社区新帖 ${data.pending_community_posts}` : "加载中",
            icon: CheckCircle2,
            tint: "text-amber-700 bg-amber-50",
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
            <p className="mt-2 text-sm text-slate-500">{item.hint}</p>
          </div>
        ))}
      </section>

      {/* Main panels */}
      <section className="grid gap-6 xl:grid-cols-[1.2fr_0.8fr]">
        <div className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
          <div className="flex items-center justify-between gap-3">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">最近课程</h2>
              <p className="mt-1 text-sm text-slate-500">草稿优先处理，发布后学生即可学习</p>
            </div>
            <button
              type="button"
              onClick={() => navigatePush(navigate, "/app/interactive-learning")}
              className="inline-flex items-center gap-1 text-sm font-semibold text-emerald-700 hover:text-emerald-800"
            >
              全部 <ArrowRight className="h-4 w-4" />
            </button>
          </div>
          <div className="mt-5 space-y-3">
            {loading ? (
              <div className="rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-sm text-slate-400">
                正在加载课程…
              </div>
            ) : !data || data.recent_courses.length === 0 ? (
              <div className="rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center">
                <BookOpen className="mx-auto h-8 w-8 text-slate-300" />
                <p className="mt-3 text-sm text-slate-500">还没有课程</p>
                <button
                  type="button"
                  onClick={() => navigatePush(navigate, "/app/teacher/courses")}
                  className="mt-4 inline-flex h-10 items-center gap-2 rounded-full bg-slate-900 px-4 text-sm font-semibold text-white"
                >
                  去管理课程上传
                </button>
              </div>
            ) : (
              data.recent_courses.map((course) => (
                <button
                  key={course.id}
                  type="button"
                  onClick={() => navigatePush(navigate, course.status === "published" ? "/app/interactive-learning" : "/app/teacher/courses")}
                  className="flex w-full items-center justify-between gap-4 rounded-2xl border border-slate-100 bg-slate-50/80 px-4 py-3.5 text-left transition hover:border-slate-200 hover:bg-white"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <BookOpen className="h-4 w-4 shrink-0 text-slate-400" />
                      <p className="truncate text-sm font-semibold text-slate-900">{course.title}</p>
                    </div>
                    <p className="mt-1.5 text-xs text-slate-500">
                      {course.chapter_count} 章 · {course.exercise_count} 题
                      {course.class_scope.length ? ` · ${course.class_scope.join("、")}` : " · 全班开放"}
                    </p>
                  </div>
                  <span
                    className={`shrink-0 rounded-full px-2.5 py-1 text-[11px] font-semibold ${
                      course.status === "published"
                        ? "bg-emerald-50 text-emerald-700"
                        : "bg-amber-50 text-amber-700"
                    }`}
                  >
                    {course.status === "published" ? "已发布" : "草稿"}
                  </span>
                </button>
              ))
            )}
          </div>
        </div>

        <div className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <AlertTriangle className="h-4 w-4 text-amber-600" />
              <h2 className="text-lg font-semibold text-slate-900">需要关注</h2>
              {attentionCount > 0 ? (
                <span className="rounded-full bg-amber-50 px-2 py-0.5 text-xs font-semibold text-amber-700">
                  {attentionCount}
                </span>
              ) : null}
            </div>
          </div>
          <p className="mt-1 text-sm text-slate-500">长期未练或正确率偏低的学生</p>
          <div className="mt-5 space-y-3">
            {loading ? (
              <div className="rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-sm text-slate-400">
                正在分析…
              </div>
            ) : attentionCount === 0 ? (
              <div className="rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-sm text-slate-500">
                暂无需要特别关注的学生
              </div>
            ) : (
              <div className="space-y-3">
                {visibleAttention.map((student) => (
                  <div
                    key={student.user_id}
                    className="flex items-center justify-between gap-3 rounded-2xl border border-slate-100 px-3 py-3"
                  >
                    <div className="min-w-0">
                      <p className="truncate text-sm font-semibold text-slate-900">{student.nickname}</p>
                      <p className="mt-0.5 text-xs text-slate-500">
                        {student.class_name || "未分班"} · 练习 {student.exercise_count} · 正确率{" "}
                        {student.accuracy_rate}%
                      </p>
                      <p className="mt-1 text-[11px] text-slate-400">
                        {formatRelative(student.last_active_at)}
                      </p>
                    </div>
                    <span
                      className={`shrink-0 rounded-full px-2.5 py-1 text-[13px] font-semibold ${statusTone(
                        student.status,
                      )}`}
                    >
                      {student.status}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
          <button
            type="button"
            onClick={openAttentionModal}
            className="mt-5 inline-flex w-full items-center justify-center gap-2 rounded-xl border border-slate-200 bg-slate-50 py-2.5 text-sm font-semibold text-slate-700 transition hover:bg-white"
          >
            打开班级学情查看全部
            <ArrowRight className="h-4 w-4" />
          </button>
        </div>
      </section>

      {/* Class grid */}
      <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
        <div className="flex items-end justify-between gap-3">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">班级速览</h2>
            <p className="mt-1 text-sm text-slate-500">点击班级进入该班学情</p>
          </div>
        </div>
        <div className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5">
          {loading ? (
            Array.from({ length: 5 }).map((_, index) => (
              <div key={index} className="h-24 animate-pulse rounded-2xl bg-slate-100" />
            ))
          ) : !data || data.classes.length === 0 ? (
            <div className="col-span-full rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-sm text-slate-500">
              还没有覆盖班级。在课程管理发布课程并选择开放班级后会出现在这里。
            </div>
          ) : (
            data.classes.map((item) => {
              const rate = item.student_count > 0 ? Math.round((item.active_7d / item.student_count) * 100) : 0
              return (
                <button
                  key={item.class_name}
                  type="button"
                  onClick={() => navigatePush(navigate, `/app/class-insights?class=${encodeURIComponent(item.class_name)}`)}
                  className="rounded-2xl border border-slate-100 bg-slate-50/80 px-4 py-4 text-left transition hover:border-emerald-200 hover:bg-emerald-50/50"
                >
                  <div className="flex items-center justify-between">
                    <p className="text-base font-semibold text-slate-900">{item.class_name}</p>
                    <span className="text-[11px] font-semibold text-emerald-700">{rate}%</span>
                  </div>
                  <p className="mt-2 text-xs text-slate-500">
                    {item.student_count} 人 · 近 7 日活跃 {item.active_7d}
                  </p>
                  <div className="mt-3 h-1.5 overflow-hidden rounded-full bg-white">
                    <div className="h-full rounded-full bg-emerald-500" style={{ width: `${rate}%` }} />
                  </div>
                </button>
              )
            })
          )}
        </div>
      </section>

      <Dialog
        open={attentionModalOpen}
        onOpenChange={(open) => {
          setAttentionModalOpen(open)
          if (!open) {
            setFullAttentionError(null)
          }
        }}
      >
        <DialogContent className="flex max-h-[85vh] max-w-lg flex-col overflow-hidden sm:rounded-2xl">
          <DialogHeader>
            <DialogTitle className="flex items-center gap-2">
              <AlertTriangle className="h-4 w-4 text-amber-600" />
              需要关注
              {!fullAttentionLoading && fullAttention.length > 0 ? (
                <span className="rounded-full bg-amber-50 px-2 py-0.5 text-xs font-semibold text-amber-700">
                  {fullAttention.length}
                </span>
              ) : null}
            </DialogTitle>
            <DialogDescription>长期未练或正确率偏低的学生 · 完整名单可上下滚动</DialogDescription>
          </DialogHeader>

          <div className="min-h-0 flex-1 space-y-3 overflow-y-auto pr-1">
            {fullAttentionLoading ? (
              <p className="px-2 py-10 text-center text-sm text-slate-500">加载中…</p>
            ) : fullAttentionError ? (
              <p className="px-2 py-10 text-center text-sm text-rose-600">{fullAttentionError}</p>
            ) : fullAttention.length === 0 ? (
              <p className="px-2 py-10 text-center text-sm text-slate-500">暂无需要特别关注的学生</p>
            ) : (
              fullAttention.map((student) => (
                <div
                  key={student.user_id}
                  className="flex items-center justify-between gap-3 rounded-2xl border border-slate-100 px-3 py-3"
                >
                  <div className="min-w-0">
                    <p className="truncate text-sm font-semibold text-slate-900">{student.nickname}</p>
                    <p className="mt-0.5 text-xs text-slate-500">
                      {student.class_name || "未分班"} · 练习 {student.exercise_count} · 正确率{" "}
                      {student.accuracy_rate}%
                    </p>
                    <p className="mt-1 text-[11px] text-slate-400">
                      {formatRelative(student.last_active_at)}
                    </p>
                  </div>
                  <span
                    className={`shrink-0 rounded-full px-2.5 py-1 text-[13px] font-semibold ${statusTone(
                      student.status,
                    )}`}
                  >
                    {student.status}
                  </span>
                </div>
              ))
            )}
          </div>
        </DialogContent>
      </Dialog>
    </div>
  )
}

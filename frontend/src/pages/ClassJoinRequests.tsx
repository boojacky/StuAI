import { useCallback, useEffect, useMemo, useState } from "react"
import { useNavigate } from "react-router-dom"
import { ArrowLeft, Check, Users, X } from "lucide-react"

import { api, getApiErrorMessage } from "@/lib/api"
import type { ClassJoinApplicationItem, ClassJoinApplicationListResponse } from "@/lib/backendTypes"
import { navigateBack } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"

export default function ClassJoinRequests() {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"

  const [statusFilter, setStatusFilter] = useState<"pending" | "all" | "approved" | "rejected">("pending")
  const [items, setItems] = useState<ClassJoinApplicationItem[]>([])
  const [pendingCount, setPendingCount] = useState(0)
  const [selected, setSelected] = useState<Set<string>>(new Set())
  const [loading, setLoading] = useState(true)
  const [submitting, setSubmitting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [rejectReason, setRejectReason] = useState("")

  const load = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const res = await api.get<ClassJoinApplicationListResponse>("/api/class-join/applications", {
        params: { status: statusFilter },
      })
      setItems(res.data.items)
      setPendingCount(res.data.pending_count)
      setSelected(new Set())
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setLoading(false)
    }
  }, [statusFilter])

  useEffect(() => {
    if (!isTeacher) return
    void load()
  }, [isTeacher, load])

  const pendingItems = useMemo(
    () => items.filter((item) => item.status === "pending"),
    [items],
  )

  const toggle = (id: string) => {
    setSelected((prev) => {
      const next = new Set(prev)
      if (next.has(id)) next.delete(id)
      else next.add(id)
      return next
    })
  }

  const toggleAllPending = () => {
    if (selected.size === pendingItems.length) {
      setSelected(new Set())
      return
    }
    setSelected(new Set(pendingItems.map((item) => item.id)))
  }

  const review = async (action: "approve" | "reject", ids?: string[]) => {
    const applicationIds = ids ?? Array.from(selected)
    if (applicationIds.length === 0) return
    setSubmitting(true)
    setError(null)
    try {
      await api.post("/api/class-join/applications/review", {
        application_ids: applicationIds,
        action,
        reject_reason: action === "reject" ? rejectReason || null : null,
      })
      setRejectReason("")
      await load()
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSubmitting(false)
    }
  }

  if (!isTeacher) {
    return (
      <div className="rounded-2xl border border-amber-100 bg-amber-50 px-4 py-6 text-sm text-amber-800">
        仅教师端可审批入班申请。
      </div>
    )
  }

  return (
    <div className="space-y-6 pb-10">
      <section className="rounded-[1.75rem] border border-slate-200/80 bg-white p-7 shadow-[0_24px_80px_rgba(15,23,42,0.06)] lg:p-9">
        <button
          type="button"
          onClick={() => navigateBack(navigate, "/app/dashboard")}
          className="mb-4 inline-flex items-center gap-1.5 text-sm font-medium text-slate-500 hover:text-slate-800"
        >
          <ArrowLeft className="h-4 w-4" />
          返回教学总览
        </button>
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-emerald-700/80">StuAI · 入班审批</p>
            <h1 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900">入班申请</h1>
            <p className="mt-2 max-w-2xl text-sm leading-7 text-slate-500">
              只显示学生向你提交的入班/换班申请。可逐条或勾选后批量通过、拒绝。
            </p>
            <div className="mt-4 inline-flex items-center gap-2 rounded-full bg-amber-50 px-3 py-1.5 text-xs font-semibold text-amber-700">
              <Users className="h-3.5 w-3.5" />
              待审批 {pendingCount} 条
            </div>
          </div>
          <div className="flex flex-wrap gap-2">
            {(["pending", "all", "approved", "rejected"] as const).map((key) => (
              <button
                key={key}
                type="button"
                onClick={() => setStatusFilter(key)}
                className={`rounded-full border px-3.5 py-2 text-xs font-semibold transition ${
                  statusFilter === key
                    ? "border-slate-800 bg-slate-800 text-white"
                    : "border-slate-200 bg-white text-slate-500 hover:bg-slate-50"
                }`}
              >
                {{ pending: "待审批", all: "全部", approved: "已通过", rejected: "已拒绝" }[key]}
              </button>
            ))}
          </div>
        </div>
      </section>

      {error && (
        <div className="rounded-2xl border border-rose-100 bg-rose-50 px-4 py-3 text-sm text-rose-700">{error}</div>
      )}

      {statusFilter === "pending" || pendingItems.length > 0 ? (
        <div className="flex flex-wrap items-center gap-3 rounded-[1.35rem] border border-slate-200/80 bg-white p-4">
          <button
            type="button"
            onClick={toggleAllPending}
            className="rounded-full border border-slate-200 px-3 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-50"
          >
            {selected.size === pendingItems.length && pendingItems.length > 0 ? "取消全选" : "全选待审批"}
          </button>
          <span className="text-xs text-slate-500">已选 {selected.size} 条</span>
          <div className="ml-auto flex flex-wrap gap-2">
            <button
              type="button"
              disabled={selected.size === 0 || submitting}
              onClick={() => void review("approve")}
              className="inline-flex h-9 items-center gap-1.5 rounded-full bg-emerald-600 px-4 text-xs font-semibold text-white disabled:opacity-50"
            >
              <Check className="h-3.5 w-3.5" />
              批量通过
            </button>
            <input
              value={rejectReason}
              onChange={(e) => setRejectReason(e.target.value)}
              placeholder="拒绝原因（可选）"
              className="h-9 w-44 rounded-full border border-slate-200 px-3 text-xs outline-none focus:border-slate-400"
            />
            <button
              type="button"
              disabled={selected.size === 0 || submitting}
              onClick={() => void review("reject")}
              className="inline-flex h-9 items-center gap-1.5 rounded-full border border-rose-200 bg-rose-50 px-4 text-xs font-semibold text-rose-700 disabled:opacity-50"
            >
              <X className="h-3.5 w-3.5" />
              批量拒绝
            </button>
          </div>
        </div>
      ) : null}

      <section className="space-y-3">
        {loading ? (
          <div className="rounded-[1.5rem] border border-dashed border-slate-200 bg-white px-4 py-16 text-center text-sm text-slate-400">
            加载中…
          </div>
        ) : items.length === 0 ? (
          <div className="rounded-[1.5rem] border border-dashed border-slate-200 bg-white px-4 py-16 text-center text-sm text-slate-500">
            暂无申请
          </div>
        ) : (
          items.map((item) => {
            const isPending = item.status === "pending"
            const checked = selected.has(item.id)
            return (
              <div
                key={item.id}
                className="flex flex-col gap-4 rounded-[1.35rem] border border-slate-200/80 bg-white p-5 shadow-[0_12px_32px_rgba(15,23,42,0.04)] sm:flex-row sm:items-center"
              >
                <div className="flex flex-1 items-start gap-3">
                  {isPending ? (
                    <input
                      type="checkbox"
                      checked={checked}
                      onChange={() => toggle(item.id)}
                      className="mt-1 h-4 w-4 rounded border-slate-300"
                    />
                  ) : (
                    <span className="mt-1 h-4 w-4" />
                  )}
                  <div>
                    <div className="flex flex-wrap items-center gap-2">
                      <p className="text-base font-semibold text-slate-900">{item.student_nickname || "学生"}</p>
                      <span className={`rounded-full px-2.5 py-0.5 text-[11px] font-semibold ${
                        item.status === "pending"
                          ? "bg-amber-50 text-amber-700"
                          : item.status === "approved"
                            ? "bg-emerald-50 text-emerald-700"
                            : item.status === "rejected"
                              ? "bg-rose-50 text-rose-700"
                              : "bg-slate-100 text-slate-600"
                      }`}>
                        {{ pending: "待审批", approved: "已通过", rejected: "已拒绝", cancelled: "已撤销" }[item.status] || item.status}
                      </span>
                    </div>
                    <p className="mt-1 text-sm text-slate-600">
                      申请加入 <span className="font-semibold text-slate-900">{item.class_name}</span>
                      {item.current_class_name ? ` · 当前：${item.current_class_name}` : " · 当前未分班"}
                    </p>
                    {item.message && <p className="mt-1 text-xs text-slate-500">留言：{item.message}</p>}
                    {item.reject_reason && <p className="mt-1 text-xs text-rose-600">拒绝原因：{item.reject_reason}</p>}
                    <p className="mt-2 text-[11px] text-slate-400">
                      {item.student_email || item.student_user_id.slice(0, 8)} · {new Date(item.created_at).toLocaleString("zh-CN")}
                    </p>
                  </div>
                </div>
                {isPending && (
                  <div className="flex shrink-0 gap-2 sm:pl-4">
                    <button
                      type="button"
                      disabled={submitting}
                      onClick={() => void review("approve", [item.id])}
                      className="inline-flex h-9 items-center gap-1 rounded-full bg-slate-900 px-4 text-xs font-semibold text-white disabled:opacity-50"
                    >
                      <Check className="h-3.5 w-3.5" />
                      通过
                    </button>
                    <button
                      type="button"
                      disabled={submitting}
                      onClick={() => void review("reject", [item.id])}
                      className="inline-flex h-9 items-center gap-1 rounded-full border border-slate-200 px-4 text-xs font-semibold text-slate-600 disabled:opacity-50"
                    >
                      <X className="h-3.5 w-3.5" />
                      拒绝
                    </button>
                  </div>
                )}
              </div>
            )
          })
        )}
      </section>
    </div>
  )
}

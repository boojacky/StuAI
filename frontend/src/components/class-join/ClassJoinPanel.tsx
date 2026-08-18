import { useCallback, useEffect, useMemo, useState } from "react"
import { toast } from "sonner"

import { api, getApiErrorMessage } from "@/lib/api"
import type { ClassJoinMineResponse, ClassJoinTeacherOption, ProfileResponse } from "@/lib/backendTypes"
import { CLASS_OPTIONS } from "@/lib/classOptions"
import { useAuthStore } from "@/stores/auth"

type Props = {
  /** page: 独立页大表单；embedded: 个人中心精简状态 */
  variant?: "page" | "embedded"
  onApplied?: () => void
}

export default function ClassJoinPanel({ variant = "page", onApplied }: Props) {
  const profile = useAuthStore((s) => s.profile)
  const setProfile = useAuthStore((s) => s.setProfile)
  const [data, setData] = useState<ClassJoinMineResponse | null>(null)
  const [selectedClass, setSelectedClass] = useState("")
  const [selectedTeacherId, setSelectedTeacherId] = useState<string>("")
  const [message, setMessage] = useState("")
  const [loading, setLoading] = useState(true)
  const [submitting, setSubmitting] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const refreshProfile = useCallback(async () => {
    try {
      const res = await api.get<ProfileResponse>("/api/profile")
      setProfile(res.data)
    } catch {
      // ignore
    }
  }, [setProfile])

  const load = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const res = await api.get<ClassJoinMineResponse>("/api/class-join/mine")
      setData(res.data)
      if (res.data.current_class_name) {
        await refreshProfile()
      }
      const options = res.data.class_options?.length ? res.data.class_options : CLASS_OPTIONS
      const prefer = options.find((c) => c !== res.data.current_class_name) || options[0] || ""
      setSelectedClass(prefer)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setLoading(false)
    }
  }, [refreshProfile])

  useEffect(() => {
    void load()
  }, [load])

  const allTeachers: ClassJoinTeacherOption[] = data?.teachers || []
  const currentClass = data?.current_class_name || profile?.class_name || null
  const options = data?.class_options?.length ? data.class_options : CLASS_OPTIONS

  // 只显示管辖了当前所选班级的老师
  const teachersForClass = useMemo(() => {
    if (!selectedClass) return []
    return allTeachers.filter((t) => (t.managed_classes || []).includes(selectedClass))
  }, [allTeachers, selectedClass])

  useEffect(() => {
    if (teachersForClass.length === 0) {
      setSelectedTeacherId("")
      return
    }
    setSelectedTeacherId((prev) =>
      teachersForClass.some((t) => t.user_id === prev) ? prev : teachersForClass[0].user_id,
    )
  }, [teachersForClass])

  const apply = async () => {
    if (!selectedClass || !selectedTeacherId) return
    setSubmitting(true)
    setError(null)
    try {
      await api.post("/api/class-join/applications", {
        class_name: selectedClass,
        teacher_id: selectedTeacherId,
        message: message.trim() || null,
      })
      toast.success("已提交给所选老师，等待审批")
      setMessage("")
      await load()
      onApplied?.()
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSubmitting(false)
    }
  }

  const cancel = async () => {
    if (!data?.pending) return
    setSubmitting(true)
    try {
      await api.post(`/api/class-join/applications/${data.pending.id}/cancel`)
      toast.success("已撤销申请")
      await load()
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSubmitting(false)
    }
  }

  if (variant === "embedded") {
    return (
      <div className="rounded-2xl border border-sky-100 bg-sky-50/70 px-4 py-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <p className="text-sm font-semibold text-slate-900">
              {data?.pending
                ? `待审批：向「${data.pending.target_teacher_nickname || "老师"}」申请「${data.pending.class_name}」`
                : currentClass
                  ? `所在班级：${currentClass}`
                  : "尚未分班"}
            </p>
            <p className="mt-1 text-xs text-slate-500">
              {data?.pending
                ? "等待老师处理，期间不可再提交新申请"
                : currentClass
                  ? "换班请到申请入班页提交"
                  : "请到申请入班页选择班级和老师"}
            </p>
          </div>
          {data?.pending ? (
            <button
              type="button"
              disabled={submitting}
              onClick={() => void cancel()}
              className="inline-flex h-9 items-center rounded-full border border-amber-200 bg-white px-4 text-xs font-semibold text-amber-800 disabled:opacity-50"
            >
              撤销申请
            </button>
          ) : null}
        </div>
      </div>
    )
  }

  return (
    <div className="space-y-5">
      {error && (
        <div className="rounded-xl border border-rose-100 bg-rose-50 px-3 py-2 text-sm text-rose-700">{error}</div>
      )}

      {loading ? (
        <div className="rounded-xl border border-dashed border-slate-200 px-3 py-12 text-center text-sm text-slate-400">
          加载中…
        </div>
      ) : data?.pending ? (
        <div className="rounded-2xl border border-amber-100 bg-amber-50/80 px-5 py-5">
          <p className="text-base font-semibold text-amber-900">
            待审批：向「{data.pending.target_teacher_nickname || "老师"}」申请加入「{data.pending.class_name}」
          </p>
          <p className="mt-2 text-sm text-amber-800/80">
            同一时间只能有一条待审批申请。该老师处理前不可再申请。
          </p>
          {data.pending.message && (
            <p className="mt-2 text-sm text-amber-800">留言：{data.pending.message}</p>
          )}
          <button
            type="button"
            disabled={submitting}
            onClick={() => void cancel()}
            className="mt-4 inline-flex h-10 items-center rounded-full border border-amber-200 bg-white px-5 text-sm font-semibold text-amber-800 disabled:opacity-50"
          >
            撤销申请
          </button>
        </div>
      ) : currentClass ? (
        <div className="rounded-2xl border border-emerald-100 bg-emerald-50/70 px-5 py-5">
          <p className="text-base font-semibold text-emerald-900">已在「{currentClass}」</p>
          <p className="mt-2 text-sm text-emerald-800/80">如需换班，先选班级，再选该班的老师后提交。</p>
        </div>
      ) : null}

      {!loading && !data?.pending && (
        allTeachers.length === 0 ? (
          <div className="rounded-xl border border-dashed border-slate-200 bg-slate-50/70 px-4 py-10 text-center text-sm text-slate-500">
            暂无已设置管辖班级的老师，请稍后再申请。
          </div>
        ) : (
          <div className="rounded-2xl border border-slate-200/80 bg-white p-5 shadow-[0_12px_32px_rgba(15,23,42,0.04)] sm:p-6">
            <div className="grid gap-5 lg:grid-cols-[1fr_1fr_auto] lg:items-end">
              <div className="space-y-2">
                <span className="text-xs font-semibold text-slate-500">1. 选择班级</span>
                <div className="flex flex-wrap gap-2">
                  {options.map((item) => (
                    <button
                      key={item}
                      type="button"
                      onClick={() => setSelectedClass(item)}
                      disabled={item === currentClass}
                      className={`h-9 min-w-[3rem] rounded-xl border px-3 text-xs font-medium transition disabled:opacity-40 ${
                        selectedClass === item
                          ? "border-sky-300 bg-sky-50 text-sky-800"
                          : "border-slate-200 bg-white text-slate-500 hover:bg-slate-50"
                      }`}
                    >
                      {item}
                    </button>
                  ))}
                </div>
              </div>

              <label className="block space-y-2">
                <span className="text-xs font-semibold text-slate-500">2. 选择该班老师</span>
                {teachersForClass.length === 0 ? (
                  <div className="flex h-11 items-center rounded-xl border border-dashed border-slate-200 px-3 text-sm text-slate-400">
                    该班暂无老师
                  </div>
                ) : (
                  <select
                    value={selectedTeacherId}
                    onChange={(e) => setSelectedTeacherId(e.target.value)}
                    className="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm text-slate-800 outline-none focus:border-slate-400"
                  >
                    {teachersForClass.map((teacher) => (
                      <option key={teacher.user_id} value={teacher.user_id}>
                        {teacher.nickname || "老师"}
                        {teacher.email ? ` · ${teacher.email}` : ""}
                      </option>
                    ))}
                  </select>
                )}
              </label>

              <button
                type="button"
                disabled={
                  submitting
                  || !selectedClass
                  || !selectedTeacherId
                  || selectedClass === currentClass
                  || teachersForClass.length === 0
                }
                onClick={() => void apply()}
                className="inline-flex h-11 items-center justify-center rounded-full bg-slate-900 px-6 text-sm font-semibold text-white disabled:opacity-50 lg:mb-0"
              >
                {currentClass ? "申请换班" : "提交申请"}
              </button>
            </div>

            <textarea
              value={message}
              onChange={(e) => setMessage(e.target.value)}
              placeholder="给老师的留言（可选）"
              rows={2}
              className="mt-4 w-full rounded-xl border border-slate-200 px-3 py-2 text-sm outline-none focus:border-slate-400"
            />
          </div>
        )
      )}

      {!!data?.history?.length && (
        <div className="rounded-2xl border border-slate-100 bg-slate-50/60 px-4 py-3">
          <p className="text-xs font-semibold text-slate-500">最近申请</p>
          <ul className="mt-2 space-y-2.5">
            {data.history.slice(0, 4).map((item) => {
              const statusLabel = {
                approved: "已通过",
                rejected: "已拒绝",
                cancelled: "已撤销",
                pending: "待审批",
              }[item.status] || item.status
              return (
                <li key={item.id} className="text-xs text-slate-600">
                  <div className="flex items-center justify-between gap-2">
                    <span className="truncate">
                      {item.class_name}
                      {item.target_teacher_nickname ? ` · ${item.target_teacher_nickname}` : ""}
                      {" · "}
                      <span className={item.status === "rejected" ? "font-semibold text-rose-600" : undefined}>
                        {statusLabel}
                      </span>
                    </span>
                    <span className="shrink-0 text-slate-400">
                      {new Date(item.created_at).toLocaleDateString("zh-CN")}
                    </span>
                  </div>
                  {item.status === "rejected" && item.reject_reason ? (
                    <p className="mt-1 rounded-lg border border-rose-100 bg-rose-50/80 px-2.5 py-1.5 text-[11px] leading-5 text-rose-700">
                      拒绝原因：{item.reject_reason}
                    </p>
                  ) : null}
                </li>
              )
            })}
          </ul>
        </div>
      )}
    </div>
  )
}

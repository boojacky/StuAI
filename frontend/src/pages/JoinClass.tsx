import { useNavigate } from "react-router-dom"
import { ArrowLeft } from "lucide-react"

import ClassJoinPanel from "@/components/class-join/ClassJoinPanel"
import { navigateBack } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"

export default function JoinClass() {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"

  if (isTeacher) {
    return (
      <div className="rounded-2xl border border-amber-100 bg-amber-50 px-4 py-6 text-sm text-amber-800">
        入班申请仅对学生端开放。老师请到「入班审批」处理申请。
      </div>
    )
  }

  return (
    <div className="mx-auto max-w-3xl space-y-6 pb-10">
      <section className="rounded-[1.75rem] border border-slate-200/80 bg-white p-7 shadow-[0_24px_80px_rgba(15,23,42,0.06)]">
        <button
          type="button"
          onClick={() => navigateBack(navigate)}
          className="mb-4 inline-flex items-center gap-1.5 text-sm font-medium text-slate-500 hover:text-slate-800"
        >
          <ArrowLeft className="h-4 w-4" />
          返回
        </button>
        <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-sky-700/80">StuAI · 申请入班</p>
        <h1 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900">申请加入班级</h1>
        <p className="mt-2 max-w-xl text-sm leading-7 text-slate-500">
          选择一位老师和班级提交申请。只有该老师会收到通知，批准后即可学习对应班课。
        </p>
      </section>

      <ClassJoinPanel variant="page" />
    </div>
  )
}

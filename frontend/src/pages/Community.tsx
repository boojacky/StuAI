import { PenSquare } from "lucide-react"
import { useState } from "react"

import LearningCommunity from "@/components/dashboard/LearningCommunity"
import { useAuthStore } from "@/stores/auth"

export default function Community() {
  const profile = useAuthStore((s) => s.profile)
  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"
  const [composerOpenSignal, setComposerOpenSignal] = useState(0)

  return (
    <div className="space-y-6 pb-10">
      <section className="relative overflow-hidden rounded-[1.75rem] border border-slate-200/80 bg-white p-7 shadow-[0_24px_80px_rgba(15,23,42,0.06)] lg:p-9">
        <div
          aria-hidden
          className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top_left,rgba(168,85,247,0.10),transparent_36%),linear-gradient(180deg,#ffffff,#f8fafc)]"
        />
        <div className="relative flex flex-col gap-5 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-violet-700/80">
              {isTeacher ? "StuAI · 学习社区 · 教师" : "StuAI · 学习社区"}
            </p>
            <h1 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900">
              {isTeacher ? "答疑与班级讨论" : "学习社区"}
            </h1>
            <p className="mt-2 max-w-2xl text-sm leading-7 text-slate-500">
              {isTeacher
                ? "查看学生提问、分享课程提示。师生共用同一帖子流，实时同步。"
                : "课程疑问、学习心得集中在这里。教师端会同步看到你的提问。"}
            </p>
            <div className="mt-4 flex flex-wrap gap-2 text-xs font-semibold">
              {isTeacher ? (
                <>
                  <span className="rounded-full bg-emerald-50 px-3 py-1.5 text-emerald-700">优先回复提问</span>
                  <span className="rounded-full bg-sky-50 px-3 py-1.5 text-sky-700">可发课程提示</span>
                </>
              ) : (
                <>
                  <span className="rounded-full bg-sky-50 px-3 py-1.5 text-sky-700">班级答疑</span>
                  <span className="rounded-full bg-violet-50 px-3 py-1.5 text-violet-700">与教师端同步</span>
                </>
              )}
            </div>
          </div>

          {profile?.user_id && (
            <button
              type="button"
              onClick={() => setComposerOpenSignal((n) => n + 1)}
              className="inline-flex h-11 items-center gap-2 rounded-full bg-slate-900 px-5 text-sm font-semibold text-white transition hover:bg-slate-800"
            >
              <PenSquare className="h-4 w-4" />
              {isTeacher ? "发课程提示" : "发帖提问"}
            </button>
          )}
        </div>
      </section>

      <LearningCommunity composerOpenSignal={composerOpenSignal} compactHeader />
    </div>
  )
}

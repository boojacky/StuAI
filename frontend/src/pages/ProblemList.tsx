import { useNavigate } from "react-router-dom"
import { Sparkles, ArrowRight, BookOpen } from "lucide-react"

import { SubjectGate } from "@/components/navigation/SubjectGate"
import { SubPageHeader } from "@/components/navigation/SubPageHeader"
import { useSubjectStore } from "@/stores/subject"

/**
 * 原静态题库列表已改为 AI 智能刷题入口。
 * 题目按当前学习进度生成，自动去重，支持持续刷题。
 */
export default function ProblemList() {
  const navigate = useNavigate()
  const getCurrentSubject = useSubjectStore((s) => s.getCurrentSubject)
  const subject = getCurrentSubject()

  return (
    <SubjectGate featureName="AI 智能刷题">
      <div className="min-h-screen bg-surface p-4 md:p-6 font-sans overflow-x-hidden">
        <div className="mx-auto w-full max-w-3xl space-y-8">
          <SubPageHeader
            title="AI 智能刷题"
            subtitle="不再使用固定题库。系统会按你当前学到的知识点用 AI 出新题，学到哪刷到哪。"
          />

          <div className="rounded-2xl border border-slate-200/80 bg-white p-8 shadow-sm dark:border-slate-800 dark:bg-slate-900/50">
            <div className="mb-6 inline-flex h-14 w-14 items-center justify-center rounded-2xl bg-[oklch(97%_0.018_165)] text-[oklch(36%_0.08_165)] dark:bg-[oklch(22%_0.035_165)] dark:text-[oklch(82%_0.08_165)]">
              <Sparkles className="h-7 w-7" strokeWidth={1.6} />
            </div>

            <h2 className="text-xl font-semibold tracking-tight text-slate-900 dark:text-slate-100">
              按学习进度出题
            </h2>
            <p className="mt-2 text-[14px] leading-relaxed text-slate-600 dark:text-slate-400">
              {subject
                ? `当前学科：${subject.name}。点击下方开始后，AI 会围绕你路线里「正在学 / 未完成」的任务生成一批新题，并自动避开近期做过的题干。`
                : "请先选择学科。开始后 AI 会按你的学习进度生成题目。"}
            </p>

            <ul className="mt-6 space-y-2 text-[13px] text-slate-600 dark:text-slate-400">
              <li className="flex items-start gap-2">
                <BookOpen className="mt-0.5 h-4 w-4 shrink-0 text-[oklch(45%_0.1_165)]" strokeWidth={1.8} />
                主题贴合当前课程任务，不生成无关题型
              </li>
              <li className="flex items-start gap-2">
                <Sparkles className="mt-0.5 h-4 w-4 shrink-0 text-[oklch(45%_0.1_165)]" strokeWidth={1.8} />
                每次生成新题，支持「再练一批」持续刷题
              </li>
            </ul>

            <button
              type="button"
              onClick={() => navigate("/app/question-bank")}
              className="mt-8 inline-flex h-12 w-full items-center justify-center gap-2 rounded-xl bg-slate-900 px-5 text-[14px] font-semibold text-white transition hover:bg-slate-800 dark:bg-slate-100 dark:text-slate-900 sm:w-auto"
            >
              前往题库 · AI 智能刷题
              <ArrowRight className="h-4 w-4" strokeWidth={1.8} />
            </button>
          </div>
        </div>
      </div>
    </SubjectGate>
  )
}

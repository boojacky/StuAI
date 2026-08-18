import { useMemo, useState } from "react"
import { Beaker, ExternalLink, Sparkles } from "lucide-react"

import { MathvizExperimentDialog } from "@/components/learning/MathvizExperimentDialog"
import {
  matchMathvizExperiments,
  type MathvizExperiment,
} from "@/lib/mathvizCatalog"
import { cn } from "@/lib/utils"

type ChapterMathExperimentsProps = {
  chapterTitle?: string | null
  chapterSummary?: string | null
  keyPoints?: string[] | null
  courseTitle?: string | null
  className?: string
}

export function ChapterMathExperiments({
  chapterTitle,
  chapterSummary,
  keyPoints,
  courseTitle,
  className,
}: ChapterMathExperimentsProps) {
  const experiments = useMemo(
    () =>
      matchMathvizExperiments({
        title: chapterTitle,
        summary: chapterSummary,
        keyPoints,
        courseTitle,
        max: 3,
      }),
    [chapterTitle, chapterSummary, keyPoints, courseTitle],
  )

  const [active, setActive] = useState<MathvizExperiment | null>(null)

  if (experiments.length === 0) return null

  return (
    <>
      <section
        className={cn(
          "overflow-hidden rounded-2xl border border-sky-100 bg-[linear-gradient(135deg,rgba(14,165,233,0.10),rgba(16,185,129,0.06)_50%,white)] p-5 shadow-sm",
          className,
        )}
      >
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <div className="flex items-center gap-2">
              <Beaker className="h-5 w-5 text-sky-600" />
              <h2 className="text-lg font-semibold text-slate-900">精选可视化实验</h2>
            </div>
            <p className="mt-2 max-w-2xl text-sm leading-6 text-slate-600">
              看完精讲后，用交互实验把概念「动起来」，再去做下面的练习。
            </p>
          </div>
          <span className="inline-flex items-center gap-1 rounded-full border border-sky-100 bg-white/80 px-2.5 py-1 text-[11px] font-semibold text-sky-700">
            <Sparkles className="h-3.5 w-3.5" />
            mathviz 精选
          </span>
        </div>

        <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {experiments.map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => setActive(item)}
              className="group flex flex-col rounded-xl border border-slate-200/80 bg-white/95 p-4 text-left shadow-sm transition hover:border-sky-200 hover:shadow-md"
            >
              <div className="flex items-start justify-between gap-2">
                <p className="text-sm font-semibold text-slate-900 group-hover:text-sky-800">
                  {item.title}
                </p>
                <span className="shrink-0 rounded-md bg-slate-50 px-1.5 py-0.5 text-[10px] font-medium text-slate-500">
                  {item.ageRange}
                </span>
              </div>
              <p className="mt-2 flex-1 text-xs leading-5 text-slate-500">{item.description}</p>
              <span className="mt-3 inline-flex items-center gap-1 text-xs font-semibold text-sky-700">
                打开实验
                <ExternalLink className="h-3.5 w-3.5" />
              </span>
            </button>
          ))}
        </div>
      </section>

      <MathvizExperimentDialog experiment={active} onClose={() => setActive(null)} />
    </>
  )
}

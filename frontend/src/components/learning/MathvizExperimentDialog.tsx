import { ExternalLink, X } from "lucide-react"

import {
  mathvizExperimentUrl,
  type MathvizExperiment,
} from "@/lib/mathvizCatalog"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"

type MathvizExperimentDialogProps = {
  experiment: MathvizExperiment | null
  onClose: () => void
}

/** 章节页 / MathLab 共用的 mathviz iframe 弹窗 */
export function MathvizExperimentDialog({
  experiment,
  onClose,
}: MathvizExperimentDialogProps) {
  return (
    <Dialog open={!!experiment} onOpenChange={(open) => !open && onClose()}>
      <DialogContent className="flex h-[min(92vh,900px)] max-h-[92vh] w-[min(96vw,1100px)] max-w-[1100px] flex-col gap-0 overflow-hidden p-0 sm:max-w-[1100px] sm:rounded-2xl">
        <DialogHeader className="shrink-0 flex-row items-center justify-between space-y-0 border-b border-slate-100 px-4 py-3 pr-12 text-left">
          <div className="min-w-0">
            <DialogTitle className="truncate text-base">
              {experiment?.title || "可视化实验"}
            </DialogTitle>
            <DialogDescription className="mt-0.5 truncate text-xs">
              {experiment?.description || "交互式数学实验"}
            </DialogDescription>
          </div>
          {experiment ? (
            <a
              href={mathvizExperimentUrl(experiment.path)}
              target="_blank"
              rel="noreferrer"
              className="inline-flex shrink-0 items-center gap-1 rounded-lg border border-slate-200 px-2.5 py-1.5 text-xs font-semibold text-slate-600 transition hover:bg-slate-50"
            >
              新窗口打开
              <ExternalLink className="h-3.5 w-3.5" />
            </a>
          ) : null}
        </DialogHeader>
        <div className="relative min-h-0 flex-1 overflow-hidden bg-slate-50">
          {experiment ? (
            <iframe
              title={experiment.title}
              src={mathvizExperimentUrl(experiment.path)}
              className="absolute inset-0 h-full w-full border-0"
              allow="fullscreen"
              scrolling="no"
            />
          ) : null}
          <button
            type="button"
            className="absolute right-3 top-3 hidden rounded-full bg-white/90 p-1.5 text-slate-500 shadow sm:hidden"
            onClick={onClose}
            aria-label="关闭"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
      </DialogContent>
    </Dialog>
  )
}

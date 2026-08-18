import { useNavigate } from "react-router-dom"
import { ArrowLeft } from "lucide-react"

import { navigateBack } from "@/lib/navigateBack"

interface SubPageHeaderProps {
  title: string
  subtitle?: string
}

/**
 * 子页面头部导航组件
 * 用于 AI 学习路线、题库练习、动态题库等子页面
 * 包含返回按钮和当前科目显示
 */
export function SubPageHeader({ title, subtitle }: SubPageHeaderProps) {
  const navigate = useNavigate()

  return (
    <div className="flex flex-col md:flex-row justify-between items-start md:items-center gap-4 mb-6">
      <div className="flex items-center gap-4">
        <button
          type="button"
          onClick={() => navigateBack(navigate)}
          className="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-xl border border-slate-200 bg-white shadow-sm transition-all hover:border-primary/50 hover:shadow-md dark:border-slate-700 dark:bg-slate-800"
        >
          <ArrowLeft className="h-5 w-5 text-slate-600 dark:text-slate-300" />
        </button>
        <div>
          <h1 className="text-2xl font-bold text-slate-800 dark:text-white">{title}</h1>
          {subtitle && <p className="text-sm text-slate-500">{subtitle}</p>}
        </div>
      </div>
    </div>
  )
}

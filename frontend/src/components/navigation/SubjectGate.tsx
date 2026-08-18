import type { ReactNode } from "react"

interface SubjectGateProps {
  children: ReactNode
  featureName?: string
}

/**
 * 旧「学科入门评估」门控已废弃。
 * 平台改为班级课程 + AI 出题，这里直接放行以保留页面排版。
 */
export function SubjectGate({ children }: SubjectGateProps) {
  return <>{children}</>
}

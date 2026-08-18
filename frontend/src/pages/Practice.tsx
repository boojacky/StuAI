import { Navigate, useParams } from "react-router-dom"

/**
 * 旧版静态 /practice/:topic 已下线，统一跳转到 AI 智能题库刷题。
 */
export default function Practice() {
  const { topic } = useParams()
  const params = new URLSearchParams()
  if (topic && topic !== "daily") {
    params.set("search", topic)
  }
  const qs = params.toString()
  return <Navigate to={qs ? `/app/question-bank?${qs}` : "/app/question-bank"} replace />
}

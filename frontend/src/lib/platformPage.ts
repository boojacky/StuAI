/**
 * 路由 → 页面标识（page_key）映射。
 *
 * 供 AI 助手判断用户当前在哪个页面，从而针对该页面做介绍。
 * page_key 需与后端 backend/app/core/platform_guide.py 的 PAGE_CATALOG 保持一致。
 */

export function pageKeyForPath(pathname: string): string | undefined {
  const p = (pathname || "").replace(/\/+$/, "") || "/"

  if (p.startsWith("/app/dashboard")) return "dashboard"
  if (p.startsWith("/app/community")) return "community"
  if (p.startsWith("/app/question-bank")) return "question_bank"
  if (p.startsWith("/app/stats")) return "stats"
  if (p.startsWith("/app/profile")) return "profile"
  if (p.startsWith("/app/class-insights")) return "class_insights"
  if (p.startsWith("/app/join-class")) return "join_class"
  if (p.startsWith("/app/class-join-requests")) return "class_insights"
  if (p.startsWith("/app/concept-learning")) return "concept"
  if (p.startsWith("/app/interactive-classroom")) return "classroom"
  if (p.startsWith("/practice")) return "practice"
  if (p.startsWith("/app/teacher/courses")) return "courses"

  // /app/interactive-learning        → 课程列表
  // /app/interactive-learning/:cid   → 课程详情
  // /app/interactive-learning/:cid/:chid → 章节学习
  if (p.startsWith("/app/interactive-learning")) {
    const segments = p.split("/").filter(Boolean)
    const idx = segments.indexOf("interactive-learning")
    const rest = segments.slice(idx + 1)
    if (rest.length >= 2) return "chapter"
    if (rest.length === 1) return "course_detail"
    return "courses"
  }

  return undefined
}

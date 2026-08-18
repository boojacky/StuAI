/** 社区昵称旁展示的称号（与后端 User.role 对应） */
export function formatCommunityRoleTitle(role?: string | null): string {
  const raw = String(role || "").trim().toLowerCase()
  if (!raw) return "学习者"
  if (raw === "teacher" || raw === "教师") return "教师"
  if (raw === "admin" || raw === "管理员") return "管理员"
  if (raw === "student" || raw === "学生") return "学生"
  // 兼容旧接口一律返回「学习者」的情况：若 nickname 侧无法区分则保留原文
  if (raw === "学习者") return "学习者"
  return role || "学习者"
}

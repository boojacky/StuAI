import { createJSONStorage } from "zustand/middleware"

/**
 * 每标签页独立会话：学生端 / 教师端可在同浏览器两个标签分别登录，互不覆盖。
 * （localStorage 会在同 origin 所有标签间共享，导致刷新后角色串台。）
 */
export const sessionJSONStorage = createJSONStorage(() => sessionStorage)

/** 清理旧版 localStorage 中的用户态，避免脏数据继续污染 */
export function purgeLegacySharedAuthStorage() {
  if (typeof localStorage === "undefined") return
  const keys = [
    "auth-store-v3",
    "notification-store-v3",
    "subject-store",
    "chat-store-v3",
    "learning-path-store-v4",
  ]
  for (const key of keys) {
    try {
      localStorage.removeItem(key)
    } catch {
      // ignore
    }
  }
}

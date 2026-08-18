/** 主内容区滚动记忆（自定义 overflow 容器，需自行恢复） */

const PREFIX = "stuai:main-scroll:"
const PENDING_KEY = "stuai:pending-scroll-restore"

type PendingRestore = {
  pathKey: string
  scrollTop: number
}

export function locationScrollKey(pathname: string, search = "") {
  return `${pathname}${search}`
}

/** 学情类页面仅切换 course 查询参数时，不应滚回顶部 */
export function isCourseOnlyQueryChange(
  pathname: string,
  prevSearch: string,
  nextSearch: string,
) {
  const onInsights =
    pathname.startsWith("/app/class-insights") || pathname.startsWith("/app/stats")
  if (!onInsights) return false
  const prev = new URLSearchParams(prevSearch)
  const next = new URLSearchParams(nextSearch)
  // 班级学情还需 class 不变；学生学情没有 class
  if (pathname.startsWith("/app/class-insights") && prev.get("class") !== next.get("class")) {
    return false
  }
  return prev.get("course") !== next.get("course")
}

/** @deprecated 使用 isCourseOnlyQueryChange */
export function isClassInsightsCourseOnlyChange(
  pathname: string,
  prevSearch: string,
  nextSearch: string,
) {
  return isCourseOnlyQueryChange(pathname, prevSearch, nextSearch)
}

function storageKey(key: string) {
  return `${PREFIX}${key}`
}

/** 当前应记忆的滚动容器：子页 data-scroll-restore 优先，否则主布局 main */
export function getMainScrollEl() {
  const marked = Array.from(document.querySelectorAll<HTMLElement>("[data-scroll-restore]"))
  for (const el of marked) {
    if (el.clientHeight > 0) return el
  }
  return document.querySelector<HTMLElement>("[data-main-scroll]")
}

export function saveMainScroll(key: string, scrollTop: number) {
  try {
    sessionStorage.setItem(storageKey(key), String(Math.max(0, Math.round(scrollTop))))
  } catch {
    // ignore
  }
}

export function readMainScroll(...keys: string[]) {
  for (const key of keys) {
    try {
      const raw = sessionStorage.getItem(storageKey(key))
      if (raw == null) continue
      const value = Number(raw)
      if (Number.isFinite(value) && value >= 0) return value
    } catch {
      // ignore
    }
  }
  return undefined
}

/** 跳转前记下当前页滚动 */
export function rememberMainScroll(pathname?: string, search?: string) {
  const el = getMainScrollEl()
  if (!el) return
  const path = pathname ?? window.location.pathname
  const query = search ?? (pathname ? "" : window.location.search)
  const pathKey = locationScrollKey(path, query)
  const scrollTop = Math.max(0, Math.round(el.scrollTop))
  saveMainScroll(pathKey, scrollTop)
  try {
    // 已有「上一页」pending 且不是当前页时，不要被同页再跳覆盖（例如复习页切课）
    const raw = sessionStorage.getItem(PENDING_KEY)
    if (raw) {
      const existing = JSON.parse(raw) as PendingRestore
      if (
        existing?.pathKey
        && existing.pathKey !== pathKey
        && Number.isFinite(existing.scrollTop)
        && existing.scrollTop > 0
      ) {
        return
      }
    }
    const pending: PendingRestore = { pathKey, scrollTop }
    sessionStorage.setItem(PENDING_KEY, JSON.stringify(pending))
  } catch {
    // ignore
  }
}

export function readPendingRestore(pathKey: string) {
  try {
    const raw = sessionStorage.getItem(PENDING_KEY)
    if (!raw) return undefined
    const pending = JSON.parse(raw) as PendingRestore
    if (pending?.pathKey === pathKey && Number.isFinite(pending.scrollTop) && pending.scrollTop >= 0) {
      return pending.scrollTop
    }
  } catch {
    // ignore
  }
  return undefined
}

export function clearPendingRestore(pathKey?: string) {
  try {
    if (!pathKey) {
      sessionStorage.removeItem(PENDING_KEY)
      return
    }
    const raw = sessionStorage.getItem(PENDING_KEY)
    if (!raw) return
    const pending = JSON.parse(raw) as PendingRestore
    if (pending?.pathKey === pathKey) sessionStorage.removeItem(PENDING_KEY)
  } catch {
    // ignore
  }
}

export function applyMainScroll(scrollTop: number) {
  const el = getMainScrollEl()
  if (!el) return false
  const target = Math.max(0, scrollTop)
  el.scrollTop = target
  // 内容尚未撑开时会被浏览器压成更小值
  return Math.abs(el.scrollTop - target) <= 2 || el.scrollHeight - el.clientHeight >= target - 2
}

/** 内容壳：观察它的尺寸变化（scroll 容器自身 clientHeight 往往不变） */
export function getScrollContentEl(scrollEl?: HTMLElement | null) {
  const el = scrollEl ?? getMainScrollEl()
  if (!el) return null
  const shell = el.querySelector<HTMLElement>("[data-testid='main-content-shell']")
  if (shell) return shell
  return (el.firstElementChild as HTMLElement | null) ?? el
}

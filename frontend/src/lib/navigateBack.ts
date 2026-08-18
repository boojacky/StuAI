import type { NavigateFunction } from "react-router-dom"

import { rememberMainScroll } from "@/lib/mainScrollMemory"

type HistoryState = {
  idx?: number
} | null

/**
 * 返回上一页并保留滚动位置。
 * 仅当 React Router 站内历史可后退时用 POP（navigate(-1)）；
 * 否则落到 fallback（避免 history.length 误判导致跳出 SPA / 回到登录再被踢回）。
 */
export function navigateBack(navigate: NavigateFunction, fallback = "/app/dashboard") {
  const idx = (window.history.state as HistoryState)?.idx
  if (typeof idx === "number" && idx > 0) {
    navigate(-1)
    return
  }
  navigate(fallback, { state: { keepScroll: true } })
}

/** 进入子页面前先记下当前滚动，返回时才能还原 */
export function navigatePush(navigate: NavigateFunction, to: string) {
  rememberMainScroll()
  navigate(to)
}

/**
 * 有明确上级路径时用这个（如「返回课程目录」）。
 * 一律直达 parentPath，不用 history.back——
 * 避免历史栈上一页仍是本章时出现「点了没反应」。
 */
export function navigateUp(navigate: NavigateFunction, parentPath: string) {
  navigate(parentPath, { state: { keepScroll: true } })
}

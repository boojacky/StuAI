import { useEffect, useRef, useState } from "react"

type StreamingTypewriterProps = {
  text: string
  isStreaming?: boolean
  /** 每个字符的间隔（毫秒） */
  charIntervalMs?: number
  className?: string
  /** 流式时追加在文本末尾的光标 */
  showCursor?: boolean
}

/**
 * 将文本按一字一字的方式可视化输出。
 * 目标文本增长时会继续追赶；流结束后立即展示完整内容（不截断）。
 */
export default function StreamingTypewriter({
  text,
  isStreaming = false,
  charIntervalMs = 18,
  className,
  showCursor = true,
}: StreamingTypewriterProps) {
  const [visibleCount, setVisibleCount] = useState(() => (isStreaming ? 0 : text.length))
  const targetRef = useRef(text)
  targetRef.current = text

  useEffect(() => {
    if (!isStreaming) {
      setVisibleCount(text.length)
      return
    }

    const timer = window.setInterval(() => {
      setVisibleCount((prev) => {
        const targetLen = targetRef.current.length
        if (prev >= targetLen) return prev
        return prev + 1
      })
    }, charIntervalMs)

    return () => window.clearInterval(timer)
  }, [isStreaming, charIntervalMs, text])

  useEffect(() => {
    // 非流式场景（如历史消息）直接完整展示
    if (!isStreaming) {
      setVisibleCount(text.length)
    }
  }, [text, isStreaming])

  const visibleText = text.slice(0, Math.min(visibleCount, text.length))
  const catchingUp = isStreaming && visibleCount < text.length

  return (
    <span className={className}>
      {visibleText}
      {showCursor && (isStreaming || catchingUp) && (
        <span className="ml-0.5 inline-block h-3.5 w-[2px] animate-pulse rounded-full bg-sky-500/80 align-middle" />
      )}
    </span>
  )
}

import { useEffect, useMemo, useState } from "react"
import { ChevronDown, Download, FileText, Loader2 } from "lucide-react"

import { api, getApiErrorMessage } from "@/lib/api"

type TextbookPreviewModalProps = {
  open: boolean
  onClose: () => void
  courseId: string
  title: string
  fileName?: string | null
  mimeType?: string | null
  canDownload: boolean
}

type PreviewKind = "pdf" | "image" | "text" | "office" | "unknown"

function resolvePreviewKind(fileName?: string | null, mimeType?: string | null): PreviewKind {
  const name = (fileName || "").toLowerCase()
  const mime = (mimeType || "").toLowerCase()
  if (mime.includes("pdf") || name.endsWith(".pdf")) return "pdf"
  if (mime.startsWith("image/") || /\.(png|jpe?g|gif|webp|bmp|svg)$/.test(name)) return "image"
  if (
    mime.startsWith("text/") ||
    mime.includes("json") ||
    mime.includes("xml") ||
    /\.(txt|md|markdown|csv|json|html?|xml)$/.test(name)
  ) {
    return "text"
  }
  if (
    mime.includes("officedocument") ||
    mime.includes("msword") ||
    mime.includes("ms-powerpoint") ||
    mime.includes("ms-excel") ||
    /\.(docx?|pptx?|xlsx?)$/.test(name)
  ) {
    return "office"
  }
  return "unknown"
}

export default function TextbookPreviewModal({
  open,
  onClose,
  courseId,
  title,
  fileName,
  mimeType,
  canDownload,
}: TextbookPreviewModalProps) {
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [objectUrl, setObjectUrl] = useState<string | null>(null)
  const [textContent, setTextContent] = useState<string | null>(null)
  const [downloading, setDownloading] = useState(false)

  const kind = useMemo(() => resolvePreviewKind(fileName, mimeType), [fileName, mimeType])

  useEffect(() => {
    if (!open) return

    let cancelled = false
    let createdUrl: string | null = null

    const load = async () => {
      setLoading(true)
      setError(null)
      setTextContent(null)
      setObjectUrl(null)

      if (kind === "office") {
        setLoading(false)
        return
      }

      try {
        const response = await api.get(`/api/courses/${courseId}/textbook/preview`, {
          responseType: "blob",
        })
        if (cancelled) return

        const blob: Blob = response.data
        const contentType = String(response.headers["content-type"] || mimeType || blob.type || "")

        if (
          kind === "text" ||
          contentType.startsWith("text/") ||
          contentType.includes("json") ||
          contentType.includes("xml")
        ) {
          const text = await blob.text()
          if (!cancelled) setTextContent(text)
        } else {
          createdUrl = URL.createObjectURL(blob)
          if (!cancelled) setObjectUrl(createdUrl)
        }
      } catch (err) {
        if (!cancelled) setError(getApiErrorMessage(err))
      } finally {
        if (!cancelled) setLoading(false)
      }
    }

    void load()

    return () => {
      cancelled = true
      if (createdUrl) URL.revokeObjectURL(createdUrl)
    }
  }, [open, courseId, kind, mimeType])

  useEffect(() => {
    if (!open) return
    const previous = document.body.style.overflow
    document.body.style.overflow = "hidden"
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") onClose()
    }
    window.addEventListener("keydown", onKeyDown)
    return () => {
      document.body.style.overflow = previous
      window.removeEventListener("keydown", onKeyDown)
    }
  }, [open, onClose])

  const handleDownload = async () => {
    if (!canDownload || downloading) return
    setDownloading(true)
    try {
      const response = await api.get(`/api/courses/${courseId}/textbook/download`, {
        responseType: "blob",
      })
      const blob: Blob = response.data
      const url = URL.createObjectURL(blob)
      const anchor = document.createElement("a")
      anchor.href = url
      anchor.download = fileName || `${title}.pdf`
      document.body.appendChild(anchor)
      anchor.click()
      anchor.remove()
      URL.revokeObjectURL(url)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setDownloading(false)
    }
  }

  if (!open) return null

  const iframeSrc =
    kind === "pdf" && objectUrl
      ? `${objectUrl}#toolbar=0&navpanes=0`
      : objectUrl

  return (
    <div className="fixed inset-0 z-[120] flex flex-col bg-[#2f3338]">
      <header className="flex h-14 flex-shrink-0 items-center justify-between gap-3 border-b border-black/20 bg-[#3a3f45] px-4 text-white">
        <button
          type="button"
          onClick={onClose}
          className="inline-flex h-9 w-9 items-center justify-center rounded-lg text-white/80 transition hover:bg-white/10 hover:text-white"
          title="关闭预览"
          aria-label="关闭预览"
        >
          <ChevronDown className="h-5 w-5" />
        </button>
        <h2 className="min-w-0 flex-1 truncate text-center text-sm font-medium tracking-wide">预览</h2>
        {canDownload ? (
          <button
            type="button"
            onClick={() => void handleDownload()}
            disabled={downloading}
            className="inline-flex h-9 items-center gap-1.5 rounded-lg bg-[#4a5058] px-3 text-sm font-medium text-white transition hover:bg-[#565d66] disabled:opacity-60"
          >
            {downloading ? <Loader2 className="h-4 w-4 animate-spin" /> : <Download className="h-4 w-4" />}
            下载
          </button>
        ) : (
          <span className="w-[4.5rem]" aria-hidden />
        )}
      </header>

      <div className="relative min-h-0 flex-1 overflow-hidden bg-[#52565c]">
        {loading && (
          <div className="absolute inset-0 z-10 flex items-center justify-center bg-[#52565c]">
            <div className="flex items-center gap-3 text-sm text-white/80">
              <Loader2 className="h-5 w-5 animate-spin" />
              正在加载教材原文...
            </div>
          </div>
        )}

        {error && !loading && (
          <div className="flex h-full flex-col items-center justify-center gap-3 px-6 text-center">
            <FileText className="h-12 w-12 text-white/30" />
            <p className="text-sm text-white/80">{error}</p>
            <button
              type="button"
              onClick={onClose}
              className="rounded-lg bg-white/10 px-4 py-2 text-sm text-white transition hover:bg-white/15"
            >
              关闭
            </button>
          </div>
        )}

        {!loading && !error && kind === "office" && (
          <div className="flex h-full flex-col items-center justify-center gap-3 px-6 text-center">
            <FileText className="h-12 w-12 text-white/30" />
            <p className="text-sm font-medium text-white/90">暂不支持 Office 原版排版预览</p>
            <p className="max-w-md text-sm leading-6 text-white/60">
              当前文件为 {fileName || "Office 文档"}。请在下方章节中学习 AI 按教材生成的内容
              {canDownload ? "，或使用右上角下载后本地打开。" : "。"}
            </p>
          </div>
        )}

        {!loading && !error && kind === "text" && textContent != null && (
          <div className="h-full overflow-y-auto px-4 py-6">
            <div className="mx-auto max-w-3xl rounded-sm bg-white px-8 py-10 shadow-lg">
              <p className="mb-4 text-xs font-medium uppercase tracking-[0.18em] text-slate-400">教材原文</p>
              <pre className="whitespace-pre-wrap break-words font-sans text-sm leading-7 text-slate-800">
                {textContent}
              </pre>
            </div>
          </div>
        )}

        {!loading && !error && kind === "image" && objectUrl && (
          <div className="flex h-full items-start justify-center overflow-y-auto p-6">
            <img src={objectUrl} alt={fileName || title} className="max-w-full rounded-sm bg-white shadow-lg" />
          </div>
        )}

        {!loading && !error && (kind === "pdf" || kind === "unknown") && objectUrl && (
          <iframe
            title={fileName || title}
            src={iframeSrc || undefined}
            className="h-full w-full border-0 bg-[#52565c]"
          />
        )}
      </div>
    </div>
  )
}

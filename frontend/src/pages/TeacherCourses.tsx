import { ChangeEvent, FormEvent, useCallback, useEffect, useMemo, useRef, useState } from "react"
import { useNavigate } from "react-router-dom"
import {
  AlertCircle,
  BookOpen,
  CheckCircle2,
  Eye,
  FileText,
  FileUp,
  FolderUp,
  LockKeyhole,
  Presentation,
  RefreshCw,
  Send,
  Square,
  Trash2,
  UploadCloud,
} from "lucide-react"

import { api, getApiErrorMessage } from "@/lib/api"
import { generateCourseInteractiveClassrooms, cancelCourseInteractiveClassrooms, listCourseClassrooms } from "@/lib/interactiveClassroom"
import type {
  CourseImportTask,
  CourseKnowledgeGraph,
  CourseKnowledgeGraphNode,
  CourseListResponse,
  CourseRewriteTask,
  CourseSummary,
  CourseUploadPolicy,
  ProfileResponse,
} from "@/lib/backendTypes"
import { navigateBack, navigatePush } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"

import { CLASS_OPTIONS } from "@/lib/classOptions"
const FALLBACK_EXTENSIONS = [".txt", ".md", ".markdown", ".csv", ".json", ".html", ".htm", ".xml", ".pdf", ".docx", ".pptx", ".xlsx"]
const UPLOAD_TIMEOUT_MS = 180000
const REWRITE_TASK_STORAGE_KEY = "course-rewrite-task-v1"

type StoredRewriteTask = { taskId: string; courseId: string }

function readStoredRewriteTask(): StoredRewriteTask | null {
  try {
    const raw = sessionStorage.getItem(REWRITE_TASK_STORAGE_KEY)
    if (!raw) return null
    const parsed = JSON.parse(raw) as StoredRewriteTask
    if (!parsed?.taskId || !parsed?.courseId) return null
    return parsed
  } catch {
    return null
  }
}

function writeStoredRewriteTask(task: StoredRewriteTask | null) {
  try {
    if (!task) sessionStorage.removeItem(REWRITE_TASK_STORAGE_KEY)
    else sessionStorage.setItem(REWRITE_TASK_STORAGE_KEY, JSON.stringify(task))
  } catch {
    // ignore
  }
}

function formatBytes(bytes: number) {
  if (!bytes) return "0 B"
  const units = ["B", "KB", "MB", "GB"]
  const index = Math.min(Math.floor(Math.log(bytes) / Math.log(1024)), units.length - 1)
  return `${(bytes / 1024 ** index).toFixed(index === 0 ? 0 : 1)} ${units[index]}`
}

function getRelativePath(file: File) {
  return (file as File & { webkitRelativePath?: string }).webkitRelativePath || file.name
}

function getExtension(file: File) {
  const match = file.name.toLowerCase().match(/\.[^.]+$/)
  return match?.[0] || ""
}

function taskStatusLabel(status: string) {
  if (status === "completed") return "已生成"
  if (status === "failed") return "生成失败"
  if (status === "processing") return "生成中"
  return "排队中"
}

const IMPORT_STAGES = [
  { key: "parse", label: "解析教材" },
  { key: "layout", label: "章节与练习" },
  { key: "knowledge_graph", label: "知识图谱" },
  { key: "done", label: "完成" },
] as const

function stageRank(stage?: string | null) {
  const order = ["queued", "parse", "layout", "knowledge_graph", "classroom", "done", "failed"]
  const idx = order.indexOf(stage || "queued")
  return idx >= 0 ? idx : 0
}

function stageTone(current?: string | null, target?: string) {
  const cur = stageRank(current)
  const tgt = stageRank(target)
  if (current === "failed" && target !== "done") return "failed"
  if (cur > tgt || current === "done") return "done"
  if (cur === tgt) return "active"
  return "pending"
}

/** 已有课堂会话未就绪时需续补（无课堂不算阻塞，可直接发布） */
function needsClassroomBackfill(course: CourseSummary) {
  const total = course.classroom_total ?? 0
  const done = course.classroom_done ?? 0
  const failed = course.classroom_failed ?? 0
  const status = course.classroom_status || "none"
  if (total <= 0) return false
  if (status === "generating" || status === "pending" || status === "partial" || status === "failed") {
    return true
  }
  if (done < total) return true
  if (failed > 0) return true
  return false
}

/** 图谱已就绪且未在生成中：可打开勾选浮窗（首次或补选知识点） */
function canPickClassroomConcepts(course: CourseSummary) {
  if (course.knowledge_graph_status !== "ready") return false
  const status = course.classroom_status || "none"
  return status !== "generating" && status !== "pending"
}

function classroomReadyLabel(course: CourseSummary) {
  const total = course.classroom_total ?? 0
  const done = course.classroom_done ?? 0
  const failed = course.classroom_failed ?? 0
  const pending = course.classroom_pending ?? 0
  const generating = course.classroom_generating ?? 0
  if (total <= 0) {
    if (course.classroom_status === "none" || !course.classroom_status) return "互动课堂未生成"
    return `互动课堂 ${course.classroom_status}`
  }
  const parts = [`${done}/${total} 就绪`]
  if (generating > 0) parts.push(`生成中 ${generating}`)
  if (pending > 0) parts.push(`排队 ${pending}`)
  if (failed > 0) parts.push(`失败 ${failed}`)
  return `互动课堂 ${parts.join(" · ")}`
}

function ClassroomStatusBar({
  course,
  failHint,
}: {
  course: CourseSummary
  failHint?: string
}) {
  const total = course.classroom_total ?? 0
  const done = course.classroom_done ?? 0
  const failed = course.classroom_failed ?? 0
  const pending = course.classroom_pending ?? 0
  const generating = course.classroom_generating ?? 0
  const hint = failHint || course.classroom_error_hint || ""
  if (total <= 0 && !hint) return null
  const pct = total > 0 ? Math.round((done / total) * 100) : 0
  return (
    <div className="mt-3 space-y-2 rounded-2xl border border-slate-200 bg-slate-50/80 px-3 py-2.5">
      <div className="flex flex-wrap items-center justify-between gap-2 text-xs text-slate-600">
        <span className="font-semibold text-slate-800">{classroomReadyLabel(course)}</span>
        {total > 0 ? <span className="tabular-nums text-slate-500">{pct}%</span> : null}
      </div>
      {total > 0 ? (
        <div className="h-1.5 overflow-hidden rounded-full bg-slate-200">
          <div
            className={`h-full rounded-full transition-all ${
              failed > 0 ? "bg-amber-500" : generating > 0 || pending > 0 ? "bg-teal-500" : "bg-emerald-500"
            }`}
            style={{ width: `${Math.max(pct, done > 0 ? 6 : 0)}%` }}
          />
        </div>
      ) : null}
      <div className="flex flex-wrap gap-1.5 text-[11px]">
        <span className="rounded-full bg-emerald-50 px-2 py-0.5 font-medium text-emerald-700">就绪 {done}</span>
        {generating > 0 ? (
          <span className="rounded-full bg-sky-50 px-2 py-0.5 font-medium text-sky-700">生成中 {generating}</span>
        ) : null}
        {pending > 0 ? (
          <span className="rounded-full bg-slate-100 px-2 py-0.5 font-medium text-slate-600">排队 {pending}</span>
        ) : null}
        {failed > 0 ? (
          <span className="rounded-full bg-amber-50 px-2 py-0.5 font-medium text-amber-800">失败 {failed}</span>
        ) : null}
      </div>
      {hint ? (
        <p className="text-[11px] leading-5 text-amber-800">
          失败原因：{hint}
          {/402|余额|Insufficient Balance/i.test(hint) ? "（请先为 DeepSeek 充值后再续补）" : ""}
        </p>
      ) : null}
    </div>
  )
}

export default function TeacherCourses() {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const setProfile = useAuthStore((s) => s.setProfile)
  const managedClasses = useMemo(() => {
    const list = (profile?.managed_classes || []).filter((c) => CLASS_OPTIONS.includes(c))
    return list.length ? list : []
  }, [profile?.managed_classes])
  const [courses, setCourses] = useState<CourseSummary[]>([])
  const [policy, setPolicy] = useState<CourseUploadPolicy | null>(null)
  const [title, setTitle] = useState("")
  const [description, setDescription] = useState("")
  const [selectedClasses, setSelectedClasses] = useState<string[]>([])
  const [selectedFiles, setSelectedFiles] = useState<File[]>([])
  const [loading, setLoading] = useState(true)
  const [submitting, setSubmitting] = useState(false)
  const [publishingId, setPublishingId] = useState<string | null>(null)
  const [deletingId, setDeletingId] = useState<string | null>(null)
  const [backfillingId, setBackfillingId] = useState<string | null>(null)
  const [rewriteTaskId, setRewriteTaskId] = useState<string | null>(() => readStoredRewriteTask()?.taskId ?? null)
  const [rewriteCourseId, setRewriteCourseId] = useState<string | null>(() => readStoredRewriteTask()?.courseId ?? null)
  const [rewriteTask, setRewriteTask] = useState<CourseRewriteTask | null>(null)
  const [activeTask, setActiveTask] = useState<CourseImportTask | null>(null)
  const [activeTaskId, setActiveTaskId] = useState<string | null>(null)
  const [message, setMessage] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [classroomPicker, setClassroomPicker] = useState<{
    courseId: string
    title: string
  } | null>(null)
  const [pickerConcepts, setPickerConcepts] = useState<CourseKnowledgeGraphNode[]>([])
  const [pickerSelected, setPickerSelected] = useState<Set<string>>(new Set())
  const [pickerLoading, setPickerLoading] = useState(false)
  const [pickerSubmitting, setPickerSubmitting] = useState(false)
  const [cancellingClassroomId, setCancellingClassroomId] = useState<string | null>(null)
  const [classroomFailHints, setClassroomFailHints] = useState<Record<string, string>>({})
  const fileInputRef = useRef<HTMLInputElement | null>(null)
  const folderInputRef = useRef<HTMLInputElement | null>(null)

  const regeneratingId =
    rewriteTaskId && (!rewriteTask || rewriteTask.status === "queued" || rewriteTask.status === "processing")
      ? (rewriteTask?.course_id ?? rewriteCourseId)
      : null

  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"
  const allowedExtensions = policy?.allowed_extensions ?? FALLBACK_EXTENSIONS
  const acceptValue = allowedExtensions.join(",")
  const classScopeText = useMemo(() => selectedClasses.join(","), [selectedClasses])
  const totalBytes = useMemo(() => selectedFiles.reduce((sum, file) => sum + file.size, 0), [selectedFiles])
  const invalidFiles = useMemo(
    () => selectedFiles.filter((file) => !allowedExtensions.includes(getExtension(file))),
    [allowedExtensions, selectedFiles],
  )
  const oversizedFiles = useMemo(
    () => selectedFiles.filter((file) => file.size > (policy?.max_file_bytes ?? 100 * 1024 * 1024)),
    [policy?.max_file_bytes, selectedFiles],
  )
  const maxFiles = policy?.max_files ?? 30
  const maxFileBytes = policy?.max_file_bytes ?? 100 * 1024 * 1024
  const maxBatchBytes = policy?.max_batch_bytes ?? 200 * 1024 * 1024
  const tooManyFiles = selectedFiles.length > maxFiles
  const tooLargeBatch = totalBytes > maxBatchBytes
  const canSubmit = !!title.trim()
    && selectedFiles.length > 0
    && selectedClasses.length > 0
    && managedClasses.length > 0
    && invalidFiles.length === 0
    && oversizedFiles.length === 0
    && !tooManyFiles
    && !tooLargeBatch
    && !submitting
    && !activeTaskId

  const fetchMine = useCallback(async (showLoader = true) => {
    if (!isTeacher) {
      setLoading(false)
      return
    }
    if (showLoader) setLoading(true)
    setError(null)
    try {
      const response = await api.get<CourseListResponse>("/api/courses", { params: { mine: true } })
      setCourses(response.data.courses)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      if (showLoader) setLoading(false)
    }
  }, [isTeacher])

  useEffect(() => {
    void fetchMine()
  }, [fetchMine])

  // 页面刷新后：若仍有 generating 的课，自动接上轮询
  useEffect(() => {
    if (backfillingId) return
    const running = courses.find((c) => c.classroom_status === "generating")
    if (running) setBackfillingId(running.id)
  }, [backfillingId, courses])

  // 续补进行中：轮询课程列表刷新 done/total
  useEffect(() => {
    if (!backfillingId) return
    let cancelled = false
    const tick = async () => {
      if (cancelled) return
      await fetchMine(false)
    }
    const timer = window.setInterval(() => {
      void tick()
    }, 2500)
    void tick()
    return () => {
      cancelled = true
      window.clearInterval(timer)
    }
  }, [backfillingId, fetchMine])

  // 续补结束：停止轮询并提示结果
  useEffect(() => {
    if (!backfillingId) return
    const course = courses.find((c) => c.id === backfillingId)
    if (!course) return
    const status = course.classroom_status || "none"
    if (status === "generating" || status === "pending") return
    setBackfillingId(null)
    if (status === "ready") {
      setMessage(
        `《${course.title}》互动课堂续补完成：${course.classroom_done ?? 0}/${course.classroom_total ?? 0}`,
      )
    } else if (status === "partial" || status === "failed") {
      setMessage(`《${course.title}》互动课堂续补结束：${classroomReadyLabel(course)}`)
    }
  }, [backfillingId, courses])

  // 失败原因：优先用列表接口带回的 classroom_error_hint；缺省再拉会话详情
  useEffect(() => {
    const needDetail = courses.filter(
      (c) => (c.classroom_failed ?? 0) > 0 && !c.classroom_error_hint,
    )
    const fromSummary: Record<string, string> = {}
    for (const c of courses) {
      if (c.classroom_error_hint) fromSummary[c.id] = c.classroom_error_hint
    }
    if (Object.keys(fromSummary).length) {
      setClassroomFailHints((prev) => ({ ...prev, ...fromSummary }))
    }
    if (!needDetail.length) return
    let cancelled = false
    const load = async () => {
      const next: Record<string, string> = {}
      await Promise.all(
        needDetail.map(async (course) => {
          try {
            const data = await listCourseClassrooms(course.id)
            const fails = (data.sessions || []).filter((s) => s.status === "failed" && s.error_message)
            if (fails.length) {
              next[course.id] = fails
                .slice(0, 3)
                .map((s) => `「${s.title}」${s.error_message}`)
                .join("；")
            }
          } catch {
            // ignore
          }
        }),
      )
      if (!cancelled) {
        setClassroomFailHints((prev) => ({ ...prev, ...next }))
      }
    }
    void load()
    return () => {
      cancelled = true
    }
  }, [courses])

  useEffect(() => {
    if (!isTeacher || !profile?.user_id) return
    // 确保拿到最新管辖班级
    api.get<ProfileResponse>("/api/profile")
      .then((res) => setProfile(res.data))
      .catch(() => {})
  }, [isTeacher, profile?.user_id, setProfile])

  useEffect(() => {
    setSelectedClasses((prev) => {
      const filtered = prev.filter((c) => managedClasses.includes(c))
      if (filtered.length > 0) return filtered
      return [...managedClasses]
    })
  }, [managedClasses])

  useEffect(() => {
    if (!isTeacher) return
    let cancelled = false
    api.get<CourseUploadPolicy>("/api/courses/upload-policy")
      .then((response) => {
        if (!cancelled) setPolicy(response.data)
      })
      .catch(() => {
        if (!cancelled) setPolicy(null)
      })
    return () => {
      cancelled = true
    }
  }, [isTeacher])

  useEffect(() => {
    if (!folderInputRef.current) return
    folderInputRef.current.setAttribute("webkitdirectory", "")
    folderInputRef.current.setAttribute("directory", "")
  }, [])

  useEffect(() => {
    if (!activeTaskId) return
    let cancelled = false
    const pollTask = async () => {
      try {
        const response = await api.get<CourseImportTask>(`/api/courses/import-tasks/${activeTaskId}`)
        if (cancelled) return
        const task = response.data
        setActiveTask(task)
        if (task.status === "completed" || task.status === "failed") {
          setActiveTaskId(null)
          if (task.status === "completed") {
            setMessage("课程草稿已生成。可勾选知识点生成互动课堂，也可跳过稍后再补。")
            await fetchMine(false)
            if (task.course_id) {
              const list = await api.get<CourseListResponse>("/api/courses", { params: { mine: true } })
              const matched = list.data.courses.find((c) => c.id === task.course_id)
              setCourses(list.data.courses)
              setClassroomPicker({
                courseId: task.course_id,
                title: matched?.title || "新课程",
              })
            }
          } else {
            setError(task.error || "课程生成失败，请检查文件内容后重试")
          }
        }
      } catch (err) {
        if (!cancelled) {
          setActiveTaskId(null)
          setError(getApiErrorMessage(err))
        }
      }
    }

    void pollTask()
    const intervalId = window.setInterval(() => void pollTask(), 1800)
    return () => {
      cancelled = true
      window.clearInterval(intervalId)
    }
  }, [activeTaskId, fetchMine])

  useEffect(() => {
    if (!rewriteTaskId) return
    let cancelled = false
    const pollRewrite = async () => {
      try {
        const response = await api.get<CourseRewriteTask>(`/api/courses/rewrite-tasks/${rewriteTaskId}`)
        if (cancelled) return
        const task = response.data
        setRewriteTask(task)
        setRewriteCourseId(task.course_id)
        writeStoredRewriteTask({ taskId: task.task_id, courseId: task.course_id })
        if (task.status === "completed" || task.status === "failed" || task.status === "cancelled") {
          setRewriteTaskId(null)
          setRewriteCourseId(null)
          writeStoredRewriteTask(null)
          if (task.status === "completed") {
            setMessage(`《${task.course_title || "课程"}》AI 重写完成（${task.total_chapters} 章），可打开预览查看。`)
            await fetchMine(false)
          } else if (task.status === "cancelled") {
            setMessage(
              `《${task.course_title || "课程"}》重写已中断（已保留 ${task.completed_chapters}/${task.total_chapters} 章）。可再次点击「AI 重写」。`,
            )
            await fetchMine(false)
          } else {
            setError(task.error || "AI 重写失败，请稍后重试")
          }
        }
      } catch (err) {
        if (!cancelled) {
          setRewriteTaskId(null)
          setRewriteCourseId(null)
          writeStoredRewriteTask(null)
          setError(getApiErrorMessage(err))
        }
      }
    }

    void pollRewrite()
    const intervalId = window.setInterval(() => void pollRewrite(), 2000)
    return () => {
      cancelled = true
      window.clearInterval(intervalId)
    }
  }, [rewriteTaskId, fetchMine])

  const toggleClass = (item: string) => {
    setSelectedClasses((prev) => (
      prev.includes(item) ? prev.filter((value) => value !== item) : [...prev, item]
    ))
  }

  const applySelectedFiles = (files: File[]) => {
    setSelectedFiles(files)
    setError(null)
    setMessage(null)
    if (files[0] && !title.trim()) {
      setTitle(files[0].name.replace(/\.[^.]+$/, ""))
    }
  }

  const handleFileChange = (event: ChangeEvent<HTMLInputElement>) => {
    applySelectedFiles(Array.from(event.target.files ?? []))
  }

  const clearSelectedFiles = () => {
    setSelectedFiles([])
    setError(null)
    if (fileInputRef.current) fileInputRef.current.value = ""
    if (folderInputRef.current) folderInputRef.current.value = ""
  }

  const handleUpload = async (event: FormEvent) => {
    event.preventDefault()
    if (!canSubmit) return
    setSubmitting(true)
    setError(null)
    setMessage(null)
    setActiveTask(null)

    const formData = new FormData()
    formData.append("title", title.trim())
    formData.append("description", description.trim())
    formData.append("class_scope", classScopeText)
    formData.append("status_value", "draft")
    selectedFiles.forEach((item) => {
      formData.append("files", item)
      formData.append("rel_paths", getRelativePath(item))
    })

    try {
      const response = await api.post<CourseImportTask>("/api/courses/upload-v2", formData, {
        headers: { "Content-Type": "multipart/form-data" },
        timeout: UPLOAD_TIMEOUT_MS,
      })
      setActiveTask(response.data)
      setActiveTaskId(response.data.task_id)
      setMessage("文件已进入后台生成队列，当前页面会自动刷新进度。")
      setTitle("")
      setDescription("")
      clearSelectedFiles()
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSubmitting(false)
    }
  }

  const publishCourse = async (courseId: string) => {
    setPublishingId(courseId)
    setError(null)
    try {
      const response = await api.patch<CourseSummary>(`/api/courses/${courseId}/publish`)
      setCourses((prev) => prev.map((course) => (course.id === courseId ? response.data : course)))
      setMessage("课程已发布，匹配班级的学生端可以查看。")
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setPublishingId(null)
    }
  }

  const openClassroomPicker = (course: CourseSummary) => {
    setClassroomPicker({ courseId: course.id, title: course.title })
  }

  const closeClassroomPicker = () => {
    if (pickerSubmitting) return
    setClassroomPicker(null)
    setPickerConcepts([])
    setPickerSelected(new Set())
    setPickerLoading(false)
  }

  useEffect(() => {
    if (!classroomPicker?.courseId) return
    const courseId = classroomPicker.courseId
    let cancelled = false
    const load = async () => {
      setPickerLoading(true)
      setPickerSelected(new Set())
      setError(null)
      try {
        const response = await api.get<CourseKnowledgeGraph>(
          `/api/courses/${courseId}/knowledge-graph`,
        )
        if (cancelled) return
        const concepts = (response.data.nodes || []).filter(
          (n) => String(n.kind || "").toLowerCase() === "concept" && n.id && n.title,
        )
        setPickerConcepts(concepts)
      } catch (err) {
        if (!cancelled) {
          setError(getApiErrorMessage(err))
          setPickerConcepts([])
        }
      } finally {
        if (!cancelled) setPickerLoading(false)
      }
    }
    void load()
    return () => {
      cancelled = true
    }
  }, [classroomPicker?.courseId])

  const togglePickerConcept = (nodeId: string) => {
    setPickerSelected((prev) => {
      const next = new Set(prev)
      if (next.has(nodeId)) next.delete(nodeId)
      else next.add(nodeId)
      return next
    })
  }

  const selectAllPickerConcepts = () => {
    setPickerSelected(new Set(pickerConcepts.map((n) => n.id)))
  }

  const clearPickerSelection = () => {
    setPickerSelected(new Set())
  }

  const submitClassroomPicker = async () => {
    if (!classroomPicker || pickerSelected.size === 0 || pickerSubmitting) return
    const courseId = classroomPicker.courseId
    const title = classroomPicker.title
    const nodeIds = Array.from(pickerSelected)
    setPickerSubmitting(true)
    setError(null)
    setMessage(null)
    try {
      setBackfillingId(courseId)
      const result = await generateCourseInteractiveClassrooms(courseId, { nodeIds })
      setClassroomPicker(null)
      setPickerConcepts([])
      setPickerSelected(new Set())
      await fetchMine(false)
      if (result.already_ready) {
        setBackfillingId(null)
        setMessage(result.message || `《${title}》所选知识点课堂已就绪（已跳过就绪项，未消耗额度）。`)
        return
      }
      setMessage(
        result.message
          || (`《${title}》已开始生成`
            + (typeof result.stats?.queued === "number" ? `（排队 ${result.stats.queued}` : "")
            + (typeof result.stats?.skipped === "number" && result.stats.skipped > 0
              ? `，跳过就绪 ${result.stats.skipped}`
              : "")
            + (typeof result.stats?.queued === "number" ? "）" : "")
            + "，列表会自动刷新进度。"),
      )
    } catch (err) {
      setError(getApiErrorMessage(err))
      setBackfillingId(null)
      await fetchMine(false)
    } finally {
      setPickerSubmitting(false)
    }
  }

  const backfillClassrooms = async (course: CourseSummary) => {
    if (backfillingId) return
    setBackfillingId(course.id)
    setError(null)
    setMessage(null)
    try {
      // 只重试已有会话的失败/待生成项，绝不按图谱全量扩容
      const result = await generateCourseInteractiveClassrooms(course.id, {
        force: false,
        existingOnly: true,
      })
      await fetchMine(false)
      if (result.already_ready) {
        setBackfillingId(null)
        setMessage(result.message || `《${course.title}》互动课堂已就绪，已跳过就绪项（不消耗额度）。`)
        return
      }
      setMessage(
        result.message
          || (`《${course.title}》已开始续补失败/排队项`
            + (typeof result.stats?.queued === "number" ? `（排队 ${result.stats.queued}` : "")
            + (typeof result.stats?.skipped === "number" && result.stats.skipped > 0
              ? `，跳过就绪 ${result.stats.skipped}`
              : "")
            + (typeof result.stats?.queued === "number" ? "）" : "")
            + "，不会重做已就绪课堂。"),
      )
    } catch (err) {
      setError(getApiErrorMessage(err))
      setBackfillingId(null)
      await fetchMine(false)
    }
  }

  const cancelClassroomBackfill = async (course: CourseSummary) => {
    if (cancellingClassroomId) return
    const confirmed = window.confirm(
      `确定取消《${course.title}》的互动课堂生成吗？\n\n`
        + "当前正在生成的一节会写完后停止；排队中尚未开始的课堂会被清理掉（已成功的会保留）。",
    )
    if (!confirmed) return
    setCancellingClassroomId(course.id)
    setError(null)
    try {
      const result = await cancelCourseInteractiveClassrooms(course.id, true)
      setMessage(result.message || "已请求取消")
      await fetchMine(false)
      // 若后台已停，清掉本地续补标记
      if (!result.was_running || (result.generation?.status && result.generation.status !== "generating")) {
        if (backfillingId === course.id) setBackfillingId(null)
      }
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setCancellingClassroomId(null)
    }
  }

  const cancelRewrite = async () => {
    if (!rewriteTaskId || !rewriteTask) return
    if (rewriteTask.status !== "queued" && rewriteTask.status !== "processing") return
    const confirmed = window.confirm(
      "确定中断 AI 重写吗？\n当前正在生成的这一章会写完后停止；已完成的章节会保留。",
    )
    if (!confirmed) return
    try {
      const response = await api.post<CourseRewriteTask>(
        `/api/courses/rewrite-tasks/${rewriteTaskId}/cancel`,
      )
      setRewriteTask(response.data)
      setMessage("已请求中断，当前章完成后会停止。")
    } catch (err) {
      setError(getApiErrorMessage(err))
    }
  }

  const deleteCourse = async (course: CourseSummary) => {
    if (deletingId) return
    const confirmed = window.confirm(`确定删除《${course.title}》吗？删除后学生端会在自动同步后看不到这门课。`)
    if (!confirmed) return

    setDeletingId(course.id)
    setError(null)
    setMessage(null)
    try {
      await api.delete(`/api/courses/${course.id}`)
      setCourses((prev) => prev.filter((item) => item.id !== course.id))
      setMessage("课程已删除，学生端会在自动同步后移出课程列表。")
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setDeletingId(null)
    }
  }

  if (!isTeacher) {
    return (
      <div className="flex min-h-[28rem] flex-col items-center justify-center gap-4 rounded-2xl border border-dashed border-slate-200 bg-white p-8 text-center">
        <LockKeyhole className="h-12 w-12 text-slate-300" />
        <div>
          <h1 className="text-lg font-semibold text-slate-900">教师端权限</h1>
          <p className="mt-2 text-sm text-slate-500">当前账号是学生端，不能上传、发布或删除课程。</p>
        </div>
      </div>
    )
  }

  return (
    <div className="space-y-6 pb-10">
      <section className="rounded-[1.75rem] border border-slate-200/80 bg-white p-7 shadow-[0_20px_60px_rgba(15,23,42,0.05)]">
        <div className="flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <button
              type="button"
              onClick={() => navigateBack(navigate, "/app/interactive-learning")}
              className="text-xs font-semibold uppercase tracking-[0.22em] text-emerald-700/80 transition hover:text-emerald-800"
            >
              ← 返回课程管理
            </button>
            <h1 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900">管理我的课程</h1>
            <p className="mt-2 max-w-2xl text-sm leading-7 text-slate-500">
              上传讲义生成章节与练习，确认后发布给指定班级。草稿仅教师可见。
            </p>
          </div>
          <button
            type="button"
            onClick={() => void fetchMine()}
            className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-600 transition hover:bg-slate-50"
          >
            <RefreshCw className="h-4 w-4" />
            刷新列表
          </button>
        </div>
      </section>

      {message && (
        <div className="rounded-2xl border border-emerald-100 bg-emerald-50 px-4 py-3 text-sm text-emerald-700">
          {message}
        </div>
      )}
      {error && (
        <div className="rounded-2xl border border-red-100 bg-red-50 px-4 py-3 text-sm text-red-600">
          {error}
        </div>
      )}

      <form onSubmit={handleUpload} className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
        <div className="mb-5 flex items-center gap-2">
          <UploadCloud className="h-4 w-4 text-emerald-600" />
          <h2 className="text-lg font-semibold text-slate-900">新建课程</h2>
        </div>
        <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_22rem]">
          <div className="space-y-4">
            <div className="grid gap-4 lg:grid-cols-2">
              <div>
                <label htmlFor="course-title" className="text-xs font-semibold uppercase tracking-[0.18em] text-slate-500">课程名称</label>
                <input
                  id="course-title"
                  value={title}
                  onChange={(event) => setTitle(event.target.value)}
                  className="mt-2 h-11 w-full rounded-xl border border-slate-200 px-4 text-sm outline-none transition focus:border-emerald-300 focus:ring-2 focus:ring-emerald-100"
                  placeholder="例如：人工智能导论"
                />
              </div>
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.18em] text-slate-500">开放班级</p>
                {managedClasses.length === 0 ? (
                  <div className="mt-2 rounded-xl border border-amber-200 bg-amber-50 px-3 py-3 text-xs leading-5 text-amber-800">
                    你还没有设置管辖班级。请先到
                    <button
                      type="button"
                      onClick={() => navigate("/app/profile")}
                      className="mx-1 font-semibold underline"
                    >
                      个人中心
                    </button>
                    勾选后再上传课程。
                  </div>
                ) : (
                  <>
                    <div className="mt-2 grid grid-cols-5 gap-2">
                      {managedClasses.map((item) => (
                        <button
                          key={item}
                          type="button"
                          onClick={() => toggleClass(item)}
                          className={`h-9 rounded-xl border text-xs font-medium transition ${
                            selectedClasses.includes(item)
                              ? "border-emerald-300 bg-emerald-50 text-emerald-700"
                              : "border-slate-200 bg-white text-slate-500 hover:bg-slate-50"
                          }`}
                        >
                          {item}
                        </button>
                      ))}
                    </div>
                    <p className="mt-2 text-[11px] text-slate-400">
                      仅可开放你管辖的班级（当前：{managedClasses.join("、")}）
                    </p>
                  </>
                )}
              </div>
            </div>

            <div>
              <label htmlFor="course-description" className="text-xs font-semibold uppercase tracking-[0.18em] text-slate-500">课程说明</label>
              <textarea
                id="course-description"
                value={description}
                onChange={(event) => setDescription(event.target.value)}
                rows={4}
                className="mt-2 w-full resize-none rounded-xl border border-slate-200 px-4 py-3 text-sm outline-none transition focus:border-emerald-300 focus:ring-2 focus:ring-emerald-100"
                placeholder="面向对象、重点与学习要求"
              />
            </div>
          </div>

          <div className="rounded-2xl border border-dashed border-slate-200 bg-slate-50 p-5">
            <FileUp className="h-9 w-9 text-slate-400" />
            <p className="mt-3 text-sm font-semibold text-slate-800">上传资料</p>
            <p className="mt-2 text-xs leading-6 text-slate-500">
              支持 {allowedExtensions.slice(0, 6).join("、")} 等；单文件 {formatBytes(maxFileBytes)}，最多 {maxFiles} 个。
            </p>
            <div className="mt-4 grid grid-cols-2 gap-2">
              <button
                type="button"
                onClick={() => fileInputRef.current?.click()}
                className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-3 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <FileText className="h-4 w-4" />
                文件
              </button>
              <button
                type="button"
                onClick={() => folderInputRef.current?.click()}
                className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-3 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <FolderUp className="h-4 w-4" />
                目录
              </button>
            </div>
            <input ref={fileInputRef} type="file" multiple accept={acceptValue} onChange={handleFileChange} className="hidden" />
            <input ref={folderInputRef} type="file" multiple onChange={handleFileChange} className="hidden" />

            <div className="mt-4 rounded-xl border border-slate-200 bg-white p-3">
              <div className="flex items-center justify-between gap-3 text-xs text-slate-500">
                <span>{selectedFiles.length} 个文件 · {formatBytes(totalBytes)}</span>
                {selectedFiles.length > 0 && (
                  <button type="button" onClick={clearSelectedFiles} className="font-semibold text-slate-700 hover:text-red-600">
                    清空
                  </button>
                )}
              </div>
              {selectedFiles.length > 0 ? (
                <div className="mt-3 max-h-32 space-y-2 overflow-y-auto pr-1">
                  {selectedFiles.slice(0, 8).map((item) => (
                    <div key={`${getRelativePath(item)}-${item.size}-${item.lastModified}`} className="flex items-center justify-between gap-3 text-xs">
                      <span className="min-w-0 truncate text-slate-600">{getRelativePath(item)}</span>
                      <span className="shrink-0 text-slate-400">{formatBytes(item.size)}</span>
                    </div>
                  ))}
                  {selectedFiles.length > 8 && <p className="text-xs text-slate-400">还有 {selectedFiles.length - 8} 个文件...</p>}
                </div>
              ) : (
                <p className="mt-3 text-xs text-slate-400">还没有选择资料。</p>
              )}
            </div>

            {(invalidFiles.length > 0 || tooManyFiles || tooLargeBatch) && (
              <div className="mt-3 flex gap-2 rounded-xl border border-amber-100 bg-amber-50 px-3 py-2 text-xs leading-5 text-amber-700">
                <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
                <span>
                  {invalidFiles.length > 0 && `有 ${invalidFiles.length} 个文件格式暂不支持。`}
                  {oversizedFiles.length > 0 && ` 有 ${oversizedFiles.length} 个文件超过单文件上限。`}
                  {tooManyFiles && ` 文件数量超过 ${maxFiles} 个。`}
                  {tooLargeBatch && ` 总大小超过 ${formatBytes(maxBatchBytes)}。`}
                </span>
              </div>
            )}

            <button
              type="submit"
              disabled={!canSubmit}
              className="mt-5 inline-flex h-11 w-full items-center justify-center gap-2 rounded-xl bg-slate-900 px-4 text-sm font-semibold text-white transition hover:bg-slate-800 disabled:cursor-not-allowed disabled:bg-slate-200 disabled:text-slate-400"
            >
              <Send className="h-4 w-4" />
              {submitting ? "提交中..." : activeTaskId ? "后台生成中" : "生成草稿"}
            </button>
          </div>
        </div>
      </form>

      {activeTask && (
        <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-5 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
          <div className="flex flex-col gap-3 md:flex-row md:items-center md:justify-between">
            <div>
              <div className="flex items-center gap-2">
                <span className={`rounded-full px-2.5 py-1 text-xs font-semibold ${
                  activeTask.status === "completed"
                    ? "bg-emerald-50 text-emerald-700"
                    : activeTask.status === "failed"
                      ? "bg-red-50 text-red-600"
                      : "bg-sky-50 text-sky-700"
                }`}>
                  {taskStatusLabel(activeTask.status)}
                </span>
                <span className="text-sm font-semibold text-slate-900">{activeTask.message}</span>
              </div>
              <p className="mt-2 text-xs text-slate-500">
                任务进度 {activeTask.progress}%
                {typeof activeTask.classroom_total === "number" && activeTask.classroom_total > 0
                  ? ` · 互动课堂 ${activeTask.classroom_done ?? 0}/${activeTask.classroom_total}`
                    + ((activeTask.classroom_failed ?? 0) > 0 ? `（失败 ${activeTask.classroom_failed}）` : "")
                  : ""}
              </p>
            </div>
            {activeTask.course_id && (
              <button
                type="button"
                onClick={() => navigatePush(navigate, `/app/interactive-learning/${activeTask.course_id}`)}
                className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <Eye className="h-4 w-4" />
                预览课程
              </button>
            )}
          </div>

          <div className="mt-4 grid grid-cols-2 gap-2 sm:grid-cols-4">
            {IMPORT_STAGES.map((step) => {
              const tone = stageTone(activeTask.stage || (activeTask.status === "completed" ? "done" : "parse"), step.key)
              return (
                <div
                  key={step.key}
                  className={`rounded-xl border px-3 py-2 text-center text-xs font-semibold ${
                    tone === "done"
                      ? "border-emerald-200 bg-emerald-50 text-emerald-700"
                      : tone === "active"
                        ? "border-sky-200 bg-sky-50 text-sky-700"
                        : tone === "failed"
                          ? "border-red-200 bg-red-50 text-red-600"
                          : "border-slate-200 bg-slate-50 text-slate-400"
                  }`}
                >
                  {step.label}
                </div>
              )
            })}
          </div>

          <div className="mt-4 h-2 overflow-hidden rounded-full bg-slate-100">
            <div className="h-full rounded-full bg-emerald-500 transition-all duration-500" style={{ width: `${activeTask.progress}%` }} />
          </div>
          <div className="mt-4 grid gap-4 lg:grid-cols-[minmax(0,1fr)_24rem]">
            <div className="space-y-2">
              {activeTask.files.map((item) => (
                <div key={item.relative_path} className="flex items-center justify-between gap-3 rounded-xl bg-slate-50 px-3 py-2 text-xs">
                  <span className="min-w-0 truncate text-slate-600">{item.relative_path}</span>
                  <span className={item.status === "failed" ? "text-red-600" : "text-slate-400"}>
                    {item.error || item.status}
                  </span>
                </div>
              ))}
            </div>
            <div className="max-h-36 overflow-y-auto rounded-xl bg-slate-950 px-3 py-2 text-xs leading-6 text-slate-200">
              {activeTask.logs.length ? activeTask.logs.map((log) => <p key={log}>{log}</p>) : <p>等待后台日志...</p>}
            </div>
          </div>
        </section>
      )}

      {rewriteTask && (
        <section className="rounded-[1.5rem] border border-sky-200/80 bg-white p-5 shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
          <div className="flex flex-col gap-3 md:flex-row md:items-center md:justify-between">
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className={`rounded-full px-2.5 py-1 text-xs font-semibold ${
                  rewriteTask.status === "completed"
                    ? "bg-emerald-50 text-emerald-700"
                    : rewriteTask.status === "failed"
                      ? "bg-red-50 text-red-600"
                      : rewriteTask.status === "cancelled"
                        ? "bg-amber-50 text-amber-700"
                        : "bg-sky-50 text-sky-700"
                }`}>
                  {rewriteTask.status === "completed"
                    ? "重写完成"
                    : rewriteTask.status === "failed"
                      ? "重写失败"
                      : rewriteTask.status === "cancelled"
                        ? "已中断"
                        : "AI 重写中"}
                </span>
                <span className="text-sm font-semibold text-slate-900">
                  《{rewriteTask.course_title || "课程"}》
                </span>
              </div>
              <p className="mt-2 text-sm text-slate-600">{rewriteTask.message}</p>
              <p className="mt-1 text-xs text-slate-500">
                进度 {rewriteTask.progress}%
                {rewriteTask.total_chapters > 0
                  ? ` · 已完成 ${rewriteTask.completed_chapters}/${rewriteTask.total_chapters} 章`
                  : ""}
                {rewriteTask.current_chapter ? ` · 当前：${rewriteTask.current_chapter}` : ""}
                {(rewriteTask.status === "queued" || rewriteTask.status === "processing")
                  ? " · 离开本页不会中断"
                  : ""}
              </p>
            </div>
            <div className="flex flex-wrap gap-2">
              {(rewriteTask.status === "queued" || rewriteTask.status === "processing") && (
                <button
                  type="button"
                  onClick={() => void cancelRewrite()}
                  className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-red-200 bg-red-50 px-4 text-sm font-semibold text-red-600 transition hover:bg-red-100"
                >
                  <Square className="h-3.5 w-3.5 fill-current" />
                  中断重写
                </button>
              )}
              <button
                type="button"
                onClick={() => navigatePush(navigate, `/app/interactive-learning/${rewriteTask.course_id}`)}
                className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                <Eye className="h-4 w-4" />
                预览课程
              </button>
            </div>
          </div>
          <div className="mt-4 h-2.5 overflow-hidden rounded-full bg-slate-100">
            <div
              className="h-full rounded-full bg-sky-500 transition-all duration-500"
              style={{ width: `${Math.max(rewriteTask.progress, 2)}%` }}
            />
          </div>
          <div className="mt-4 max-h-40 overflow-y-auto rounded-xl bg-slate-950 px-3 py-2 text-xs leading-6 text-slate-200">
            {rewriteTask.logs.length
              ? rewriteTask.logs.map((log) => <p key={log}>{log}</p>)
              : <p>等待后台日志...</p>}
          </div>
        </section>
      )}

      <section className="rounded-[1.5rem] border border-slate-200/80 bg-white shadow-[0_12px_32px_rgba(15,23,42,0.04)]">
        <div className="flex items-center justify-between border-b border-slate-100 px-6 py-4">
          <div>
            <h2 className="text-base font-semibold text-slate-900">我的课程</h2>
            <p className="mt-1 text-xs text-slate-500">草稿仅教师可见；发布后学生端可学。</p>
          </div>
          <span className="rounded-full bg-slate-100 px-3 py-1 text-xs font-semibold text-slate-600">
            {courses.length} 门
          </span>
        </div>

        {loading ? (
          <div className="p-10 text-center text-sm text-slate-500">正在加载课程...</div>
        ) : courses.length === 0 ? (
          <div className="flex flex-col items-center justify-center gap-3 p-10 text-center">
            <BookOpen className="h-10 w-10 text-slate-300" />
            <p className="text-sm text-slate-500">还没有课程，先在上方上传资料生成草稿。</p>
          </div>
        ) : (
          <div className="divide-y divide-slate-100">
            {courses.map((course) => (
              <div key={course.id} className="flex flex-col gap-4 px-6 py-5 lg:flex-row lg:items-center lg:justify-between">
                <div className="min-w-0">
                  <div className="flex flex-wrap items-center gap-2">
                    <h3 className="text-sm font-semibold text-slate-900">{course.title}</h3>
                    <span className={`rounded-full px-2 py-0.5 text-xs font-semibold ${
                      course.status === "published" ? "bg-emerald-50 text-emerald-700" : "bg-amber-50 text-amber-700"
                    }`}>
                      {course.status === "published" ? "已发布" : "草稿"}
                    </span>
                  </div>
                  {course.description ? (
                    <p className="mt-2 line-clamp-2 text-sm leading-6 text-slate-500">{course.description}</p>
                  ) : null}
                  <div className="mt-3 flex flex-wrap gap-2 text-xs text-slate-500">
                    <span>{course.chapter_count} 章</span>
                    <span>{course.exercise_count} 题</span>
                    <span>{course.class_scope.length ? course.class_scope.join("、") : "全部班级"}</span>
                  </div>
                  <ClassroomStatusBar course={course} failHint={classroomFailHints[course.id]} />
                </div>
                <div className="flex shrink-0 flex-row flex-wrap items-center justify-end gap-2 sm:flex-nowrap">
                  {course.status !== "published" ? (
                    <button
                      type="button"
                      onClick={() => navigatePush(navigate, `/app/interactive-learning/${course.id}`)}
                      className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-600 transition hover:bg-slate-50"
                    >
                      <Eye className="h-4 w-4" />
                      预览
                    </button>
                  ) : null}
                  {canPickClassroomConcepts(course) ? (
                    <button
                      type="button"
                      onClick={() => openClassroomPicker(course)}
                      disabled={
                        !!backfillingId
                        || publishingId === course.id
                        || deletingId === course.id
                      }
                      className="inline-flex h-10 shrink-0 items-center justify-center gap-2 rounded-xl border border-teal-200 bg-teal-50 px-4 text-sm font-semibold text-teal-700 transition hover:bg-teal-100 disabled:opacity-60"
                    >
                      <Presentation className="h-4 w-4" />
                      {(course.classroom_total ?? 0) > 0 ? "补选课堂" : "生成课堂"}
                    </button>
                  ) : null}
                  {course.classroom_status === "generating" || backfillingId === course.id ? (
                    <button
                      type="button"
                      onClick={() => void cancelClassroomBackfill(course)}
                      disabled={cancellingClassroomId === course.id}
                      className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-amber-200 bg-amber-50 px-4 text-sm font-semibold text-amber-800 transition hover:bg-amber-100 disabled:opacity-60"
                    >
                      <Square className={`h-4 w-4 ${cancellingClassroomId === course.id ? "animate-pulse" : ""}`} />
                      {cancellingClassroomId === course.id
                        ? "取消中…"
                        : `取消生成 ${course.classroom_done ?? 0}/${course.classroom_total ?? 0}`}
                    </button>
                  ) : needsClassroomBackfill(course) ? (
                    <button
                      type="button"
                      onClick={() => void backfillClassrooms(course)}
                      disabled={
                        !!backfillingId
                        || publishingId === course.id
                        || deletingId === course.id
                      }
                      className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-teal-200 bg-teal-50 px-4 text-sm font-semibold text-teal-700 transition hover:bg-teal-100 disabled:opacity-60"
                    >
                      <Presentation className="h-4 w-4" />
                      {backfillingId ? "其他课续补中" : "续补失败项"}
                    </button>
                  ) : null}
                  {course.status !== "published" && (
                    <button
                      type="button"
                      onClick={() => void publishCourse(course.id)}
                      disabled={
                        publishingId === course.id
                        || deletingId === course.id
                        || backfillingId === course.id
                      }
                      className="inline-flex h-10 items-center justify-center gap-2 rounded-xl bg-emerald-600 px-4 text-sm font-semibold text-white transition hover:bg-emerald-700 disabled:opacity-60"
                    >
                      <CheckCircle2 className="h-4 w-4" />
                      {publishingId === course.id ? "发布中..." : "发布"}
                    </button>
                  )}
                  <button
                    type="button"
                    onClick={() => void deleteCourse(course)}
                    disabled={
                      deletingId === course.id
                      || publishingId === course.id
                      || backfillingId === course.id
                    }
                    className="inline-flex h-10 shrink-0 items-center justify-center gap-2 rounded-xl border border-red-100 bg-white px-4 text-sm font-semibold text-red-600 transition hover:bg-red-50 disabled:opacity-60"
                  >
                    {deletingId === course.id ? <RefreshCw className="h-4 w-4 animate-spin" /> : <Trash2 className="h-4 w-4" />}
                    {deletingId === course.id ? "删除中..." : "删除"}
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      <Dialog
        open={classroomPicker !== null}
        onOpenChange={(open) => {
          if (!open) closeClassroomPicker()
        }}
      >
        <DialogContent className="max-h-[85vh] max-w-lg overflow-hidden sm:rounded-2xl">
          <DialogHeader>
            <DialogTitle>
              {classroomPicker ? `为《${classroomPicker.title}》生成互动课堂` : "生成互动课堂"}
            </DialogTitle>
            <DialogDescription>
              勾选需要预生成课堂的知识点。可不选、直接跳过；之后仍可在列表中「生成课堂」或图谱页单补。
            </DialogDescription>
          </DialogHeader>

          <div className="flex items-center justify-between gap-2 text-xs text-slate-500">
            <span>
              已选 {pickerSelected.size}/{pickerConcepts.length}
            </span>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={selectAllPickerConcepts}
                disabled={pickerLoading || pickerConcepts.length === 0}
                className="font-semibold text-teal-700 hover:underline disabled:opacity-40"
              >
                全选
              </button>
              <button
                type="button"
                onClick={clearPickerSelection}
                disabled={pickerLoading || pickerSelected.size === 0}
                className="font-semibold text-slate-500 hover:underline disabled:opacity-40"
              >
                清空
              </button>
            </div>
          </div>

          <div className="max-h-[42vh] space-y-1 overflow-y-auto rounded-xl border border-slate-200 bg-slate-50/80 p-2">
            {pickerLoading ? (
              <p className="px-2 py-6 text-center text-sm text-slate-500">正在加载知识点…</p>
            ) : pickerConcepts.length === 0 ? (
              <p className="px-2 py-6 text-center text-sm text-slate-500">暂无概念知识点，可先完善知识图谱。</p>
            ) : (
              pickerConcepts.map((node) => {
                const checked = pickerSelected.has(node.id)
                return (
                  <label
                    key={node.id}
                    className={`flex cursor-pointer items-start gap-3 rounded-lg px-2.5 py-2 text-sm transition ${
                      checked ? "bg-teal-50 text-teal-900" : "bg-white text-slate-700 hover:bg-slate-100"
                    }`}
                  >
                    <input
                      type="checkbox"
                      className="mt-1 h-4 w-4 rounded border-slate-300 text-teal-600 focus:ring-teal-500"
                      checked={checked}
                      onChange={() => togglePickerConcept(node.id)}
                      disabled={pickerSubmitting}
                    />
                    <span className="min-w-0">
                      <span className="font-medium">{node.title}</span>
                      {node.summary ? (
                        <span className="mt-0.5 block line-clamp-2 text-xs text-slate-500">{node.summary}</span>
                      ) : null}
                    </span>
                  </label>
                )
              })
            )}
          </div>

          <DialogFooter className="gap-2 sm:gap-2">
            <button
              type="button"
              onClick={closeClassroomPicker}
              disabled={pickerSubmitting}
              className="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-600 transition hover:bg-slate-50 disabled:opacity-60"
            >
              跳过
            </button>
            <button
              type="button"
              onClick={() => void submitClassroomPicker()}
              disabled={pickerSubmitting || pickerLoading || pickerSelected.size === 0}
              className="inline-flex h-10 items-center justify-center gap-2 rounded-xl bg-teal-600 px-4 text-sm font-semibold text-white transition hover:bg-teal-700 disabled:opacity-60"
            >
              <Presentation className={`h-4 w-4 ${pickerSubmitting ? "animate-pulse" : ""}`} />
              {pickerSubmitting ? "提交中…" : `生成所选（${pickerSelected.size}）`}
            </button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}

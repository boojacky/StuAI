import { useCallback, useEffect, useState } from "react"
import { useNavigate, useParams } from "react-router-dom"
import { BookOpen } from "lucide-react"

import CourseKnowledgeWorkbench from "@/components/learning/CourseKnowledgeWorkbench"
import TextbookPreviewModal from "@/components/learning/TextbookPreviewModal"
import { api, getApiErrorMessage } from "@/lib/api"
import type { CourseDetail as CourseDetailType } from "@/lib/backendTypes"
import { navigatePush, navigateUp } from "@/lib/navigateBack"
import { useChatStore } from "@/stores/chat"

export default function CourseDetail() {
  const { courseId } = useParams<{ courseId: string }>()
  const navigate = useNavigate()
  const setLearningContext = useChatStore((s) => s.setLearningContext)
  const [course, setCourse] = useState<CourseDetailType | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [previewOpen, setPreviewOpen] = useState(false)

  useEffect(() => {
    if (!courseId || !course) return
    setLearningContext({
      courseId,
      subject: "班级课程",
      chapterTitle: course.title,
      chapterSummary: course.description || undefined,
    })
    return () => setLearningContext(null)
  }, [course, courseId, setLearningContext])

  const loadCourse = useCallback(async (showInitialLoader = false) => {
    if (!courseId) {
      setCourse(null)
      setError("课程不存在")
      setLoading(false)
      return
    }

    if (showInitialLoader) setLoading(true)
    setError(null)

    try {
      const response = await api.get<CourseDetailType>(`/api/courses/${courseId}`)
      setCourse(response.data)
    } catch (err) {
      setError(getApiErrorMessage(err))
      if ((err as { response?: { status?: number } }).response?.status === 404) {
        setCourse(null)
      }
    } finally {
      if (showInitialLoader) setLoading(false)
    }
  }, [courseId])

  useEffect(() => {
    void loadCourse(true)
  }, [loadCourse])

  if (loading) {
    return (
      <div className="fixed inset-0 z-[110] flex items-center justify-center bg-[#f4f6f8]">
        <div className="flex items-center gap-3 text-sm text-slate-500">
          <div className="h-5 w-5 animate-spin rounded-full border-2 border-slate-200 border-t-slate-900" />
          正在加载知识图谱...
        </div>
      </div>
    )
  }

  if (error || !course) {
    return (
      <div className="fixed inset-0 z-[110] flex flex-col items-center justify-center gap-4 bg-[#f4f6f8]">
        <BookOpen className="h-14 w-14 text-slate-300" />
        <p className="text-sm text-slate-500">{error || "课程不存在"}</p>
        <button
          type="button"
          onClick={() => navigateUp(navigate, "/app/interactive-learning")}
          className="rounded-xl bg-slate-900 px-5 py-2.5 text-sm font-semibold text-white"
        >
          返回课程列表
        </button>
      </div>
    )
  }

  const hasTextbook = Boolean(course.has_textbook ?? course.source_file_name)

  return (
    <>
      <CourseKnowledgeWorkbench
        courseId={course.id}
        courseTitle={course.title}
        chapters={course.chapters}
        canManage={course.can_manage}
        hasTextbook={hasTextbook}
        chapterCount={course.chapter_count}
        exerciseCount={course.exercise_count}
        classCount={course.class_scope.length}
        onBack={() => navigateUp(navigate, "/app/interactive-learning")}
        onPreviewTextbook={() => setPreviewOpen(true)}
        onOpenChapter={(chapterId) =>
          navigatePush(navigate, `/app/interactive-learning/${course.id}/${chapterId}`)
        }
      />
      <TextbookPreviewModal
        open={previewOpen}
        onClose={() => setPreviewOpen(false)}
        courseId={course.id}
        title={course.title}
        fileName={course.source_file_name}
        mimeType={course.source_mime_type}
        canDownload={course.can_manage}
      />
    </>
  )
}

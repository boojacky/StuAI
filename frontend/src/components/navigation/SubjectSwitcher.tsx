import { useCallback, useEffect, useMemo, useState } from "react"
import { useNavigate, useLocation, useSearchParams } from "react-router-dom"
import { Loader2 } from "lucide-react"

import { api } from "@/lib/api"
import type { CourseListResponse, CourseSummary } from "@/lib/backendTypes"
import { navigatePush } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"
import { Icon } from "@/components/ui/Icon"
import { Button } from "@/components/ui/button"
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu"
import { cn } from "@/lib/utils"

const COURSE_SEARCH_THRESHOLD = 8

/**
 * 顶栏「我的课程」：只展示教师发布的班级课程，不再使用旧学科（Python/机器学习等）。
 * - 掌握度复习页：切换后进入对应课程复习队列
 * - 班级学情 / 我的学情：只切换分析课程（写 URL ?course=），不跳走
 */
export function SubjectSwitcher() {
  const navigate = useNavigate()
  const location = useLocation()
  const [searchParams, setSearchParams] = useSearchParams()
  const userId = useAuthStore((s) => s.profile?.user_id)
  const role = useAuthStore((s) => s.profile?.role)
  const isTeacher = role === "teacher" || role === "admin"

  const [courses, setCourses] = useState<CourseSummary[]>([])
  const [loading, setLoading] = useState(false)
  const [isOpen, setIsOpen] = useState(false)
  const [courseQuery, setCourseQuery] = useState("")

  const isMasteryReview = location.pathname.startsWith("/app/mastery-review")
  const isClassInsights = location.pathname.startsWith("/app/class-insights")
  const isStudentStats = location.pathname.startsWith("/app/stats")
  const isInsightsLike = isClassInsights || isStudentStats
  const insightsClassName = isClassInsights ? searchParams.get("class") || "" : ""

  const loadCourses = useCallback(async () => {
    if (!userId) return
    setLoading(true)
    try {
      const res = await api.get<CourseListResponse>("/api/courses")
      const list = (res.data.courses || []).filter((c) =>
        isTeacher ? true : c.status === "published",
      )
      setCourses(list)
    } catch {
      setCourses([])
    } finally {
      setLoading(false)
    }
  }, [userId, isTeacher])

  useEffect(() => {
    void loadCourses()
  }, [loadCourses])

  useEffect(() => {
    if (!isOpen) setCourseQuery("")
  }, [isOpen])

  const scopedCourses = useMemo(() => {
    if (!isClassInsights || !insightsClassName) return courses
    return courses.filter((c) => {
      const scope = c.class_scope || []
      return scope.length === 0 || scope.includes(insightsClassName)
    })
  }, [courses, isClassInsights, insightsClassName])

  const filteredCourses = useMemo(() => {
    const q = courseQuery.trim().toLowerCase()
    if (!q) return scopedCourses
    return scopedCourses.filter((c) => c.title.toLowerCase().includes(q))
  }, [scopedCourses, courseQuery])

  const pathMatch = location.pathname.match(/\/app\/interactive-learning\/([^/]+)/)
  const reviewCourseId = isMasteryReview
    ? searchParams.get("course_id") || ""
    : ""
  const insightsCourseId = isInsightsLike ? searchParams.get("course") || "" : ""
  const activeCourseId = insightsCourseId || reviewCourseId || pathMatch?.[1]
  const activeCourse =
    scopedCourses.find((c) => c.id === activeCourseId) ||
    (isMasteryReview || isInsightsLike ? scopedCourses[0] || null : scopedCourses[0])

  // 班级学情 / 我的学情：若 URL 尚无 course，写入默认课程
  useEffect(() => {
    if (!isInsightsLike || !activeCourse) return
    if (searchParams.get("course") === activeCourse.id) return
    const next = new URLSearchParams(searchParams)
    next.set("course", activeCourse.id)
    setSearchParams(next, { replace: true })
  }, [isInsightsLike, activeCourse, searchParams, setSearchParams])

  // 掌握度复习：URL 无 course_id 时写入当前课程，保证章节只属于该课
  useEffect(() => {
    if (!isMasteryReview || !activeCourse) return
    if (searchParams.get("course_id") === activeCourse.id) return
    const next = new URLSearchParams(searchParams)
    next.set("course_id", activeCourse.id)
    // 换课清空章节，避免残留其他课的 chapter_id
    if (searchParams.get("course_id") && searchParams.get("course_id") !== activeCourse.id) {
      next.delete("chapter_id")
    }
    setSearchParams(next, { replace: true })
  }, [isMasteryReview, activeCourse, searchParams, setSearchParams])

  const openCourse = (courseId: string) => {
    setIsOpen(false)
    if (isInsightsLike) {
      const next = new URLSearchParams(searchParams)
      next.set("course", courseId)
      setSearchParams(next, { replace: true })
      return
    }
    if (isMasteryReview) {
      // 同页只换课程：replace，避免多一层历史，返回能直接回到学情页并还原滚动
      navigate(`/app/mastery-review?course_id=${encodeURIComponent(courseId)}`, { replace: true })
      return
    }
    navigatePush(navigate, `/app/interactive-learning/${courseId}`)
  }

  if (!loading && scopedCourses.length === 0) {
    return (
      <Button
        variant="ghost"
        className="h-12 gap-2 rounded-xl border-2 border-transparent px-3 text-slate-500 hover:border-slate-200 hover:bg-slate-100"
        onClick={() => navigatePush(navigate, isTeacher ? "/app/teacher/courses" : "/app/interactive-learning")}
      >
        <Icon icon="solar:book-2-bold-duotone" className="h-5 w-5 text-slate-400" />
        <span className="text-sm font-medium">{isTeacher ? "去发布课程" : "暂无班级课程"}</span>
      </Button>
    )
  }

  const showSearch = scopedCourses.length >= COURSE_SEARCH_THRESHOLD
  const switcherTitle = isMasteryReview
    ? "切换复习课程"
    : isClassInsights
      ? "切换分析课程"
      : isStudentStats
        ? "切换学情课程"
        : "我的课程"
  const rowAction = isMasteryReview
    ? "去复习"
    : isInsightsLike
      ? "看学情"
      : null

  return (
    <DropdownMenu open={isOpen} onOpenChange={setIsOpen}>
      <DropdownMenuTrigger asChild>
        <Button
          variant="ghost"
          className="h-12 gap-2 rounded-xl border-2 border-transparent px-3 transition-all hover:border-slate-200 hover:bg-slate-100 data-[state=open]:bg-slate-100"
        >
          {loading ? (
            <Loader2 className="h-4 w-4 animate-spin text-slate-400" />
          ) : (
            <Icon icon="solar:book-2-bold-duotone" className="h-5 w-5 text-emerald-500" />
          )}
          <span className="max-w-[10rem] truncate text-sm font-semibold text-slate-800">
            {activeCourse?.title || switcherTitle}
          </span>
          <Icon icon="solar:alt-arrow-down-linear" className="h-4 w-4 text-slate-400" />
        </Button>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="start" className="w-80 p-2">
        <div className="flex items-center justify-between gap-2 px-2 py-1.5">
          <div className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">
            {switcherTitle}
          </div>
          {scopedCourses.length > 0 ? (
            <span className="text-[11px] text-slate-400">共 {scopedCourses.length} 门</span>
          ) : null}
        </div>
        {showSearch ? (
          <div className="px-1 pb-2">
            <input
              type="search"
              value={courseQuery}
              onChange={(e) => setCourseQuery(e.target.value)}
              onKeyDown={(e) => e.stopPropagation()}
              placeholder="搜索课程"
              className="h-8 w-full rounded-lg border border-slate-200 bg-slate-50 px-2.5 text-sm text-slate-800 outline-none placeholder:text-slate-400 focus:border-emerald-300 focus:bg-white"
            />
          </div>
        ) : null}
        <div className="max-h-[min(22rem,55vh)] overflow-y-auto overscroll-contain pr-0.5">
          {filteredCourses.length === 0 ? (
            <p className="px-3 py-6 text-center text-sm text-slate-400">没有匹配的课程</p>
          ) : (
            filteredCourses.map((course) => {
              const active = course.id === activeCourse?.id
              return (
                <DropdownMenuItem
                  key={course.id}
                  className={cn(
                    "cursor-pointer rounded-lg px-3 py-2.5",
                    active && "bg-emerald-50 text-emerald-800",
                  )}
                  onClick={() => openCourse(course.id)}
                >
                  <div className="flex w-full items-center justify-between gap-2">
                    <span className="min-w-0 flex-1 truncate text-sm font-medium" title={course.title}>
                      {course.title}
                    </span>
                    <span className="shrink-0 text-[11px] text-slate-400">
                      {rowAction
                        ? rowAction
                        : course.status === "published"
                          ? "已发布"
                          : "草稿"}
                    </span>
                  </div>
                </DropdownMenuItem>
              )
            })
          )}
        </div>
      </DropdownMenuContent>
    </DropdownMenu>
  )
}

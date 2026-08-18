import { useEffect, useMemo, useState, type ReactNode } from "react"
import { useNavigate, useSearchParams } from "react-router-dom"
import {
  Bar,
  BarChart,
  CartesianGrid,
  LabelList,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts"
import { Users } from "lucide-react"
import { toast } from "sonner"

import { api, getApiErrorMessage } from "@/lib/api"
import type {
  ClassChapterInsight,
  ClassChapterStudentsResponse,
  ClassInsightsResponse,
  ClassStudentRow,
  TeacherClassListResponse,
} from "@/lib/backendTypes"
import { navigatePush } from "@/lib/navigateBack"
import { StudentLearningPanel } from "@/components/learning/StudentLearningPanel"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"

function statusTone(status: string) {
  if (status === "需关注") return "bg-amber-50 text-amber-700"
  if (status === "未开始") return "bg-slate-100 text-slate-600"
  if (status === "活跃") return "bg-emerald-50 text-emerald-700"
  return "bg-sky-50 text-sky-700"
}

function strengthTone(level: string) {
  if (level === "优势") return "bg-emerald-50 text-emerald-700 border-emerald-100"
  if (level === "薄弱") return "bg-rose-50 text-rose-700 border-rose-100"
  if (level === "一般") return "bg-amber-50 text-amber-800 border-amber-100"
  return "bg-slate-100 text-slate-600 border-slate-200"
}

function formatActive(value?: string | null) {
  if (!value) return "暂无记录"
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return "暂无记录"
  return date.toLocaleString("zh-CN", {
    month: "numeric",
    day: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  })
}

function defaultNudgeHint(student: ClassStudentRow) {
  if ((student.due_count || 0) > 0) {
    return `当前有 ${student.due_count} 道掌握度复习到期，请尽快完成错题复习。`
  }
  if (student.status === "需关注") {
    return `近期练习正确率偏低（${student.accuracy_rate}%），请加强练习并复习薄弱点。`
  }
  if (student.status === "未开始") {
    return "还没有开始练习，请尽快进入班级课程完成学习任务。"
  }
  return "请按时完成班级课程与练习，有问题及时在学习社区提问。"
}

function shortChapterLabel(title: string) {
  const trimmed = title.trim()
  if (trimmed.length <= 10) return trimmed
  return `${trimmed.slice(0, 10)}…`
}

/** 卡片建议：班级共性错因 → 板书讲什么 → 当堂怎么练（对齐学情卡片语气） */
const TEACHING_TIPS: Record<
  string,
  { phenomenon: string; teach: string; practice: string }
> = {
  小数乘小数: {
    phenomenon: "积的小数位数判断失误，积补 0、末尾 0 化简易错",
    teach: "板书拆解运算，讲清因数小数位数与积的关系",
    practice: "当堂完成 2～3 道梯度变式，集体订正，排查班级共性错误",
  },
  小数乘整数: {
    phenomenon: "积小数位数易漏，末尾 0 处理不稳",
    teach: "板书「先整乘再定点」，对照因数位数核对积",
    practice: "当堂对比练不同位数，集体订正共性错例",
  },
  积的小数位数: {
    phenomenon: "积小数位数数错、与近似混淆",
    teach: "板书对照两因数位数逐位定点",
    practice: "当堂同数字不同小数点判断位数，集体核对",
  },
  积的近似数: {
    phenomenon: "四舍五入常直接截断，少看下一位",
    teach: "板书先算精确积再舍入",
    practice: "当堂同一积保留不同位数对比，集体订正",
  },
  除数是小数的除法: {
    phenomenon: "商不变移位规则掌握不牢，易漏移被除数、位数不足不会补 0",
    teach: "板书显性展示小数点移位步骤",
    practice: "当堂变式训练，针对全班共性错例集中讲评",
  },
  除数是整数的除法: {
    phenomenon: "商的小数点对不齐，不够除时不会补 0",
    teach: "板书强调商的小数点与被除数对齐",
    practice: "当堂半成品竖式填空，集体订正",
  },
  商的小数点: {
    phenomenon: "商小数点位置错、与被除数对不齐",
    teach: "板书对齐被除数小数点",
    practice: "当堂只考小数点位置的竖式，集体讲评",
  },
  商的近似数: {
    phenomenon: "保留位数时少除一位，舍入不准",
    teach: "板书「多算一位再舍入」",
    practice: "当堂同一题保留不同位数对比讲评",
  },
  循环小数: {
    phenomenon: "循环节起点与写法易错",
    teach: "板书标出循环节",
    practice: "当堂给结果片段标循环节，集体核对",
  },
  解方程: {
    phenomenon: "移项不变号、漏乘括号项较常见",
    teach: "板书等式性质与变形步骤",
    practice: "当堂同型方程变式，集体订正共性错步",
  },
  列方程解决实际问题: {
    phenomenon: "等量关系易列反，设未知数不清晰",
    teach: "板书先写「谁＝谁」再列方程",
    practice: "当堂同情境改问法，集体核对等量关系",
  },
  方程的意义: {
    phenomenon: "分不清方程与普通算式",
    teach: "板书强调含未知数的等式才是方程",
    practice: "当堂判断式子是否方程，集体讲评",
  },
  用字母表示数: {
    phenomenon: "字母式与文字意义对不上",
    teach: "板书对照文字与字母式",
    practice: "当堂互译并代入求值，集体订正",
  },
  平行四边形面积: {
    phenomenon: "常用斜边当高",
    teach: "板书强调高垂直于对应底",
    practice: "当堂换底标高再算，集体核对",
  },
  三角形面积: {
    phenomenon: "底高不配对、漏除以 2",
    teach: "板书底高对应后再 ÷2",
    practice: "当堂干扰边长选题，集体订正",
  },
  梯形面积: {
    phenomenon: "高取成斜腰较常见",
    teach: "板书强调两底间垂直距离",
    practice: "当堂改底重找高，集体讲评",
  },
  组合图形面积: {
    phenomenon: "分割后漏加或重复计算",
    teach: "板书先标分割再分步算",
    practice: "当堂分割/补形核对，集体订正",
  },
  两端都栽: {
    phenomenon: "棵数与间隔公式套错",
    teach: "板书棵数＝间隔＋1",
    practice: "当堂改间距或改问法，集体核对",
  },
  两端不栽: {
    phenomenon: "仍按两端都栽计算",
    teach: "板书先确认端点是否栽",
    practice: "当堂三种栽法对比，集体讲评",
  },
  环形栽树: {
    phenomenon: "环形仍多加端点",
    teach: "板书环形棵数＝间隔数",
    practice: "当堂直线与环形对比，集体订正",
  },
  可能与一定: {
    phenomenon: "可能／一定／不可能易混淆",
    teach: "板书结合具体事件判定",
    practice: "当堂事件分类，集体讲评",
  },
  可能性大小比较: {
    phenomenon: "凭感觉比较可能性大小",
    teach: "板书用有利情况多少比较",
    practice: "当堂改数量再比较，集体核对",
  },
}

function tipForLabel(label: string) {
  return TEACHING_TIPS[label] || null
}

function shortChapterAdvice(item: ClassChapterInsight, tone: "weak" | "strong") {
  const focuses = item.weak_focuses || []
  const top = focuses[0]
  const due = item.due_count || 0

  if (tone === "weak") {
    if (top) {
      const tip = tipForLabel(top.label)
      const phenomenon = tip?.phenomenon || "该题型错误高发，关键步骤掌握不牢"
      const teach = tip?.teach || "板书拆解该点关键步骤"
      const practice = tip?.practice || "当堂完成 2～3 道梯度变式，集体订正，排查班级共性错误"
      // 格式：共性错因（含错次）→ 建议板书讲什么 → 当堂怎么练
      return (
        `班级群体在「${top.label}」题型错误高发（错${top.wrong_count}次），普遍存在${phenomenon}。` +
        `建议${teach}，${practice}。`
      )
    }
    if (due > 0) {
      return (
        `班级错误率 ${item.error_rate}%，另有 ${due} 道掌握度复习到期。` +
        `建议先清到期错题、归纳重复错点，再板书讲评共性错例，当堂变式核对。`
      )
    }
    return (
      `班级错误率 ${item.error_rate}%，共性错因尚未归清。` +
      `建议先用 3～5 道只改一处的变式摸底，再针对高频错因板书讲评并集体订正。`
    )
  }

  const points = (item.key_points || []).slice(0, 2)
  if (points.length > 0) {
    const tip = tipForLabel(points[0])
    if (tip) {
      return (
        `班级在「${points[0]}」掌握较好（正确率 ${item.accuracy_rate}%）。` +
        `建议在该点上安排拔高：${tip.practice}`
      )
    }
    return (
      `班级本章掌握较好（正确率 ${item.accuracy_rate}%）。` +
      `建议围绕${points.join("、")}出综合情境题，当堂交流解法。`
    )
  }
  return `班级本章掌握较好（正确率 ${item.accuracy_rate}%）。建议安排综合应用或易错题讲解，巩固提升。`
}

function ChapterInsightCard({
  item,
  tone = "weak",
  onOpen,
}: {
  item: ClassChapterInsight
  tone?: "weak" | "strong"
  onOpen?: (item: ClassChapterInsight) => void
}) {
  const focuses = item.weak_focuses || []
  const weakChips = focuses.slice(0, 3)
  const extraFocus = Math.max(0, focuses.length - weakChips.length)
  const pointChips =
    tone === "strong"
      ? (item.key_points || []).slice(0, 3)
      : focuses.length > 0
        ? []
        : (item.key_points || []).slice(0, 3)

  return (
    <button
      type="button"
      onClick={() => onOpen?.(item)}
      className="w-full rounded-xl border border-white/80 bg-white/90 px-3 py-2.5 text-left shadow-sm transition hover:border-sky-200 hover:bg-sky-50/60"
    >
      <div className="flex items-start justify-between gap-2">
        <span className="font-semibold text-slate-900">{item.chapter_title}</span>
        <span
          className={`shrink-0 rounded-full border px-2 py-0.5 text-[13px] font-semibold ${strengthTone(
            item.strength_level,
          )}`}
        >
          {item.strength_level}
        </span>
      </div>
      <p className="mt-1 text-xs text-slate-500">
        正确率 {item.accuracy_rate}% · 错误率 {item.error_rate}% · 对 {item.correct_count}{" "}
        次 · 错 {item.wrong_count} 次 · {item.students_attempted} 人练过
      </p>
      {tone === "weak" && weakChips.length > 0 ? (
        <div className="mt-1.5 flex flex-wrap gap-1.5">
          {weakChips.map((focus) => (
            <span
              key={`${item.chapter_id}-${focus.label}`}
              className="inline-flex items-center gap-1 rounded-full border border-rose-100 bg-rose-50 px-2 py-0.5 text-[13px] font-semibold text-rose-800"
            >
              {focus.label}
              <span className="text-rose-500">错{focus.wrong_count}</span>
            </span>
          ))}
          {extraFocus > 0 ? (
            <span className="rounded-full border border-rose-100 bg-white px-2 py-0.5 text-[13px] text-rose-500">
              +{extraFocus}
            </span>
          ) : null}
        </div>
      ) : pointChips.length > 0 ? (
        <div className="mt-1.5 flex flex-wrap gap-1.5">
          {pointChips.map((point) => (
            <span
              key={`${item.chapter_id}-${point}`}
              className={
                tone === "strong"
                  ? "rounded-full border border-emerald-100 bg-emerald-50 px-2 py-0.5 text-[13px] font-medium text-emerald-800"
                  : "rounded-full border border-slate-200 bg-slate-50 px-2 py-0.5 text-[13px] text-slate-600"
              }
            >
              {point}
            </span>
          ))}
        </div>
      ) : null}
      <p className="mt-1.5 text-xs leading-5 text-slate-600">{shortChapterAdvice(item, tone)}</p>
    </button>
  )
}

function ExpandableChapterList({
  items,
  tone,
  empty,
  onOpen,
}: {
  items: ClassChapterInsight[]
  tone: "weak" | "strong"
  empty: ReactNode
  onOpen?: (item: ClassChapterInsight) => void
}) {
  if (items.length === 0) return <>{empty}</>

  return (
    <div className="max-h-72 space-y-2 overflow-y-auto overscroll-contain pr-1">
      {items.map((item) => (
        <ChapterInsightCard key={item.chapter_id} item={item} tone={tone} onOpen={onOpen} />
      ))}
    </div>
  )
}

export default function ClassInsights() {
  const navigate = useNavigate()
  const [searchParams, setSearchParams] = useSearchParams()
  const [classes, setClasses] = useState<TeacherClassListResponse["classes"]>([])
  const [data, setData] = useState<ClassInsightsResponse | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [statusFilter, setStatusFilter] = useState<"全部" | "需关注" | "未开始" | "活跃" | "正常">("全部")
  const [busyId, setBusyId] = useState<string | null>(null)
  const [insightStudent, setInsightStudent] = useState<ClassStudentRow | null>(null)
  const [chapterDetailOpen, setChapterDetailOpen] = useState(false)
  const [chapterDetailLoading, setChapterDetailLoading] = useState(false)
  const [chapterDetail, setChapterDetail] = useState<ClassChapterStudentsResponse | null>(null)
  const [chapterDetailError, setChapterDetailError] = useState<string | null>(null)

  const selectedClass = searchParams.get("class") || ""
  const courseFromUrl = searchParams.get("course") || ""

  const reloadClasses = async () => {
    const res = await api.get<TeacherClassListResponse>("/api/teacher/classes")
    setClasses(res.data.classes)
    if (!selectedClass && res.data.classes[0]) {
      setSearchParams({ class: res.data.classes[0].class_name }, { replace: true })
    }
  }

  const reloadInsights = async (className: string) => {
    const res = await api.get<ClassInsightsResponse>("/api/teacher/class-insights", {
      params: { class_name: className },
    })
    setData(res.data)
  }

  const openChapterDetail = async (item: ClassChapterInsight) => {
    if (!selectedClass) return
    setChapterDetailOpen(true)
    setChapterDetail(null)
    setChapterDetailError(null)
    setChapterDetailLoading(true)
    try {
      const res = await api.get<ClassChapterStudentsResponse>("/api/teacher/class-chapter-students", {
        params: { class_name: selectedClass, chapter_id: item.chapter_id },
      })
      setChapterDetail(res.data)
    } catch (err) {
      setChapterDetailError(getApiErrorMessage(err))
    } finally {
      setChapterDetailLoading(false)
    }
  }

  useEffect(() => {
    let cancelled = false
    reloadClasses()
      .catch((err) => {
        if (!cancelled) setError(getApiErrorMessage(err))
      })
    return () => {
      cancelled = true
    }
  }, [selectedClass, setSearchParams])

  useEffect(() => {
    if (!selectedClass) return
    let cancelled = false
    setLoading(true)
    setError(null)
    reloadInsights(selectedClass)
      .catch((err) => {
        if (!cancelled) setError(getApiErrorMessage(err))
      })
      .finally(() => {
        if (!cancelled) setLoading(false)
      })
    return () => {
      cancelled = true
    }
  }, [selectedClass])

  const filteredStudents = useMemo(() => {
    const list = data?.students || []
    if (statusFilter === "全部") return list
    return list.filter((s) => s.status === statusFilter)
  }, [data?.students, statusFilter])

  const selectedCourseId = useMemo(() => {
    const courses = data?.courses || []
    if (!courses.length) return ""
    if (courseFromUrl && courses.some((c) => c.course_id === courseFromUrl)) {
      return courseFromUrl
    }
    return courses[0].course_id
  }, [data?.courses, courseFromUrl])

  // 顶栏切课或班级变化后，保证 URL 带上当前分析课程
  useEffect(() => {
    if (!selectedClass || !selectedCourseId) return
    if (courseFromUrl === selectedCourseId) return
    const next = new URLSearchParams(searchParams)
    next.set("class", selectedClass)
    next.set("course", selectedCourseId)
    setSearchParams(next, { replace: true })
  }, [selectedClass, selectedCourseId, courseFromUrl, searchParams, setSearchParams])

  const courseChapters = useMemo(() => {
    const list = data?.chapter_insights || []
    if (!selectedCourseId) return list
    return list.filter((item) => item.course_id === selectedCourseId)
  }, [data?.chapter_insights, selectedCourseId])

  const weakChapters = useMemo(
    () =>
      [...courseChapters]
        .filter((item) => item.strength_level === "薄弱" || (item.attempts > 0 && item.error_rate >= 40))
        .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0)),
    [courseChapters],
  )

  const strongChapters = useMemo(
    () =>
      [...courseChapters]
        .filter((item) => item.strength_level === "优势" || (item.attempts >= 5 && item.accuracy_rate >= 80))
        .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0))
        .slice(0, 3),
    [courseChapters],
  )

  // 尚无「优势」时，用相对较好的章节填右侧，避免大片空白
  const betterChapters = useMemo(() => {
    if (strongChapters.length > 0) return strongChapters
    // 凡判定为薄弱、或错误率已偏高的，绝不放进右侧
    const isWeakLike = (item: ClassChapterInsight) =>
      item.strength_level === "薄弱" || (item.attempts > 0 && item.error_rate >= 40)

    const preferred = [...courseChapters]
      .filter(
        (item) =>
          item.attempts >= 3 &&
          item.accuracy_rate >= 55 &&
          item.strength_level !== "薄弱" &&
          item.strength_level !== "暂无数据" &&
          !isWeakLike(item),
      )
      .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0))
      .slice(0, 3)
    if (preferred.length > 0) return preferred

    return [...courseChapters]
      .filter(
        (item) =>
          item.attempts > 0 &&
          item.strength_level !== "薄弱" &&
          item.strength_level !== "暂无数据" &&
          !isWeakLike(item),
      )
      .sort((a, b) => (a.order_index ?? 0) - (b.order_index ?? 0))
      .slice(0, 3)
  }, [courseChapters, strongChapters])

  const rightPanelIsRelative = strongChapters.length === 0 && betterChapters.length > 0
  const hasPracticeSample = useMemo(
    () => courseChapters.some((item) => item.attempts > 0),
    [courseChapters],
  )

  const chapterChartData = useMemo(
    () =>
      courseChapters.map((item) => ({
        id: item.chapter_id,
        label: shortChapterLabel(item.chapter_title),
        fullTitle: item.chapter_title,
        accuracy_rate: item.accuracy_rate,
        error_rate: item.error_rate,
        attempts: item.attempts,
      })),
    [courseChapters],
  )

  const radarCourses = useMemo(
    () =>
      (data?.courses || [])
        .filter((c) => c.status === "published")
        .map((c) => ({ course_id: c.course_id, title: c.title })),
    [data?.courses],
  )

  const defaultRadarCourseId = radarCourses[0]?.course_id || null
  const selectedCourseTitle =
    data?.courses.find((c) => c.course_id === selectedCourseId)?.title || "当前课程"

  const handleNudge = async (student: ClassStudentRow) => {
    const hint = defaultNudgeHint(student)
    const custom = window.prompt(
      `给「${student.nickname}」发送提醒（可修改文案）`,
      `${student.nickname}，老师提醒你：${hint}`,
    )
    if (custom === null) return
    const message = custom.trim()
    if (!message) {
      toast.error("提醒内容不能为空")
      return
    }
    setBusyId(student.user_id)
    try {
      await api.post(`/api/teacher/students/${student.user_id}/nudge`, { message })
      toast.success(`已提醒 ${student.nickname}`)
    } catch (err) {
      toast.error(getApiErrorMessage(err))
    } finally {
      setBusyId(null)
    }
  }

  const handleRemove = async (student: ClassStudentRow) => {
    const ok = window.confirm(`确认将「${student.nickname}」移出「${student.class_name || selectedClass}」？学生会在消息中收到通知。`)
    if (!ok) return
    setBusyId(student.user_id)
    try {
      await api.post(`/api/teacher/students/${student.user_id}/remove`)
      toast.success(`已移出 ${student.nickname}`)
      if (selectedClass) await reloadInsights(selectedClass)
      await reloadClasses()
    } catch (err) {
      toast.error(getApiErrorMessage(err))
    } finally {
      setBusyId(null)
    }
  }

  return (
    <div className="space-y-6 pb-10">
      <section className="rounded-[1.75rem] border border-slate-200/80 bg-white p-7 shadow-[0_20px_60px_rgba(15,23,42,0.05)]">
        <p className="text-xs font-semibold uppercase tracking-[0.22em] text-slate-400">班级学情</p>
        <div className="mt-3 flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <h1 className="text-3xl font-semibold tracking-tight text-slate-900">按班级看学习状态</h1>
            <p className="mt-2 max-w-2xl text-sm leading-7 text-slate-500">
              聚焦一个班的章节正确率、薄弱点与学生状态；可提醒或移出学生。
            </p>
          </div>
          <div className="flex flex-col items-stretch gap-3 sm:items-end">
            <button
              type="button"
              onClick={() => navigatePush(navigate, "/app/profile")}
              className="rounded-full border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-600 hover:bg-slate-50"
            >
              重选管辖班级
            </button>
            <div className="flex flex-wrap gap-2">
              {classes.map((item) => {
                const active = item.class_name === selectedClass
                return (
                  <button
                    key={item.class_name}
                    type="button"
                    onClick={() => setSearchParams({ class: item.class_name })}
                    className={`rounded-full px-4 py-2 text-sm font-semibold transition ${
                      active
                        ? "bg-slate-900 text-white"
                        : "border border-slate-200 bg-white text-slate-600 hover:bg-slate-50"
                    }`}
                  >
                    {item.class_name}
                    <span className={`ml-2 text-xs ${active ? "text-white/70" : "text-slate-400"}`}>
                      {item.student_count}
                    </span>
                  </button>
                )
              })}
            </div>
          </div>
        </div>
      </section>

      {error && (
        <div className="rounded-2xl border border-rose-100 bg-rose-50 px-4 py-3 text-sm text-rose-700">
          {error}
        </div>
      )}

      {loading || !data ? (
        <div className="rounded-2xl border border-slate-200 bg-white p-10 text-center text-sm text-slate-500">
          正在加载 {selectedClass || "班级"} 学情…
        </div>
      ) : (
        <>
          <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <div className="rounded-2xl border border-slate-200/80 bg-white p-5">
              <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">班级人数</p>
              <p className="mt-3 text-3xl font-semibold text-slate-900">{data.student_count}</p>
              <p className="mt-2 text-sm text-slate-500">近 7 日活跃 {data.active_7d}</p>
            </div>
            <div className="rounded-2xl border border-slate-200/80 bg-white p-5">
              <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">需关注</p>
              <p className="mt-3 text-3xl font-semibold text-amber-700">{data.at_risk_students}</p>
              <p className="mt-2 text-sm text-slate-500">未开始 {data.inactive_students}</p>
            </div>
            <div className="rounded-2xl border border-slate-200/80 bg-white p-5">
              <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">班级正确率</p>
              <p className="mt-3 text-3xl font-semibold text-slate-900">{data.avg_accuracy}%</p>
              <p className="mt-2 text-sm text-slate-500">近 7 日练习 {data.attempts_7d} 次</p>
            </div>
            <div className="rounded-2xl border border-slate-200/80 bg-white p-5">
              <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">人均学习</p>
              <p className="mt-3 text-3xl font-semibold text-slate-900">{data.avg_study_minutes} 分</p>
              <p className="mt-2 text-sm text-slate-500">按作答时长估算</p>
            </div>
          </section>

          <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6">
            <div>
              <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-400">章节学情</p>
              <h2 className="mt-2 text-lg font-semibold text-slate-900">课程章节优势与薄弱点</h2>
                <p className="mt-1 max-w-2xl text-sm text-slate-500">
                  上方默认展示最突出的章节要点；下方表格点击整行可查看每位学生的本章练习与待复习。
                </p>
            </div>

            {(data.review?.due_count || 0) + (data.review?.queued_count || 0) > 0 ? (
              <p className="mt-4 rounded-xl border border-amber-100 bg-amber-50/70 px-3 py-2 text-xs text-amber-900">
                掌握度复习：待复习 {data.review?.due_count ?? 0} · 队列中 {data.review?.queued_count ?? 0} · 已掌握{" "}
                {data.review?.mastered_count ?? 0}
              </p>
            ) : null}

            {courseChapters.length === 0 ? (
              <div className="mt-5 rounded-2xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-sm text-slate-500">
                {data.courses.length === 0
                  ? "暂无向该班开放的课程，无法分析章节强弱。"
                  : "该课程暂无章节数据。"}
              </div>
            ) : (
              <>
                <div className="mt-5 grid gap-4 lg:grid-cols-2 lg:items-start">
                  <div className="rounded-2xl border border-rose-100 bg-rose-50/40 p-4">
                    <p className="text-xs font-semibold uppercase tracking-[0.14em] text-rose-700/80">薄弱点</p>
                    <h3 className="mt-1 text-base font-semibold text-slate-900">
                      {weakChapters.length > 0
                        ? "错误率偏高、需重点辅导"
                        : hasPracticeSample
                          ? "暂无突出薄弱章节"
                          : "尚无练习样本"}
                    </h3>
                    <div className="mt-3">
                      <ExpandableChapterList
                        items={weakChapters}
                        tone="weak"
                        onOpen={openChapterDetail}
                        empty={
                          <p className="rounded-xl border border-dashed border-rose-100 bg-white/70 px-3 py-4 text-sm text-slate-500">
                            {hasPracticeSample
                              ? "已有练习，但尚未出现明显薄弱章节。"
                              : "本班尚未作答，暂不判定错误率高低。"}
                          </p>
                        }
                      />
                    </div>
                  </div>
                  <div className="rounded-2xl border border-emerald-100 bg-emerald-50/40 p-4">
                    <p className="text-xs font-semibold uppercase tracking-[0.14em] text-emerald-700/80">
                      {betterChapters.length === 0
                        ? "优势"
                        : rightPanelIsRelative
                          ? "相对较好"
                          : "优势"}
                    </p>
                    <h3 className="mt-1 text-base font-semibold text-slate-900">
                      {betterChapters.length > 0
                        ? rightPanelIsRelative
                          ? "正确率相对更高，可先巩固再拔高"
                          : "正确率较高、可拓展推进"
                        : hasPracticeSample
                          ? "暂无明显优势章节"
                          : "尚无练习样本"}
                    </h3>
                    <div className="mt-3">
                      <ExpandableChapterList
                        items={betterChapters}
                        tone="strong"
                        onOpen={openChapterDetail}
                        empty={
                          <p className="rounded-xl border border-dashed border-emerald-100 bg-white/70 px-3 py-4 text-sm text-slate-500">
                            {hasPracticeSample
                              ? "已有练习，但尚未形成可拓展的优势章节。"
                              : "本班尚未作答，暂不判定正确率高低。"}
                          </p>
                        }
                      />
                    </div>
                  </div>
                </div>

                <div className="mt-5 overflow-x-auto">
                  <table className="min-w-full text-left text-sm">
                    <thead>
                      <tr className="border-b border-slate-100 text-xs uppercase tracking-[0.12em] text-slate-400">
                        <th className="px-2 py-2 font-semibold">章节</th>
                        <th className="px-2 py-2 font-semibold">判定</th>
                        <th className="px-2 py-2 font-semibold">正确率</th>
                        <th className="px-2 py-2 font-semibold">错误率</th>
                        <th className="px-2 py-2 font-semibold">对 / 错</th>
                        <th className="px-2 py-2 font-semibold">薄弱知识点</th>
                      </tr>
                    </thead>
                    <tbody>
                      {courseChapters.map((item) => {
                        const focuses = item.weak_focuses || []
                        return (
                          <tr
                            key={item.chapter_id}
                            role="button"
                            tabIndex={0}
                            onClick={() => openChapterDetail(item)}
                            onKeyDown={(event) => {
                              if (event.key === "Enter" || event.key === " ") {
                                event.preventDefault()
                                openChapterDetail(item)
                              }
                            }}
                            className="cursor-pointer border-b border-slate-50 align-top transition hover:bg-sky-50/60"
                          >
                            <td className="px-2 py-3 font-medium text-slate-900">{item.chapter_title}</td>
                            <td className="px-2 py-3">
                              <span
                                className={`inline-flex rounded-full border px-2.5 py-1 text-[13px] font-semibold ${strengthTone(
                                  item.strength_level,
                                )}`}
                              >
                                {item.strength_level}
                              </span>
                            </td>
                            <td className="px-2 py-3 text-emerald-700">{item.accuracy_rate}%</td>
                            <td className="px-2 py-3 text-rose-700">{item.error_rate}%</td>
                            <td className="px-2 py-3 text-slate-600">
                              对 {item.correct_count} · 错 {item.wrong_count}
                              <span className="block text-xs text-slate-400">{item.students_attempted} 人练过</span>
                            </td>
                            <td className="max-w-lg px-2 py-3">
                              {item.attempts <= 0 ? (
                                <span className="text-xs text-slate-400">尚未练习</span>
                              ) : focuses.length > 0 ? (
                                <div className="flex flex-wrap gap-1.5">
                                  {focuses.map((focus) => (
                                    <span
                                      key={`${item.chapter_id}-t-${focus.label}`}
                                      className="inline-flex items-center gap-1 rounded-full border border-rose-100 bg-rose-50/80 px-2 py-0.5 text-[13px] font-medium text-rose-800"
                                    >
                                      {focus.label}
                                      <span className="text-rose-500">错{focus.wrong_count}</span>
                                    </span>
                                  ))}
                                </div>
                              ) : item.wrong_count > 0 ? (
                                <div className="flex flex-wrap gap-1.5">
                                  {(item.key_points || []).slice(0, 3).map((point) => (
                                    <span
                                      key={`${item.chapter_id}-kp-${point}`}
                                      className="rounded-full border border-amber-100 bg-amber-50/80 px-2 py-0.5 text-[13px] font-medium text-amber-800"
                                    >
                                      {point}
                                    </span>
                                  ))}
                                  {(item.key_points || []).length === 0 ? (
                                    <span className="text-xs text-slate-400">有错题，待归类知识点</span>
                                  ) : null}
                                </div>
                              ) : (
                                <span className="text-xs text-slate-400">暂无突出错点</span>
                              )}
                            </td>
                          </tr>
                        )
                      })}
                    </tbody>
                  </table>
                </div>
              </>
            )}
          </section>

          <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">章节正确率 / 错误率</h2>
              <div className="mt-1 flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between">
                <p className="text-sm text-slate-500">
                  {data.class_name} · {selectedCourseTitle}（按章节对比，便于定位薄弱知识点）
                </p>
                <div className="flex shrink-0 items-center gap-4 text-xs font-semibold text-slate-600">
                  <span className="inline-flex items-center gap-1.5">
                    <span className="h-2.5 w-2.5 rounded-sm bg-emerald-600" aria-hidden />
                    正确率
                  </span>
                  <span className="inline-flex items-center gap-1.5">
                    <span className="h-2.5 w-2.5 rounded-sm bg-rose-600" aria-hidden />
                    错误率
                  </span>
                </div>
              </div>
            </div>
            <div className="mt-6 h-80">
              {chapterChartData.length === 0 ? (
                <div className="flex h-full items-center justify-center rounded-2xl border border-dashed border-slate-200 bg-slate-50 text-sm text-slate-500">
                  暂无章节作答数据
                </div>
              ) : (
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={chapterChartData} margin={{ top: 24, right: 12, left: 0, bottom: 8 }}>
                    <CartesianGrid stroke="rgba(15,23,42,0.06)" vertical={false} />
                    <XAxis
                      dataKey="label"
                      tick={{ fill: "#94a3b8", fontSize: 12 }}
                      axisLine={false}
                      tickLine={false}
                      interval={0}
                      angle={chapterChartData.length > 8 ? -18 : 0}
                      textAnchor={chapterChartData.length > 8 ? "end" : "middle"}
                      height={chapterChartData.length > 8 ? 52 : 30}
                    />
                    <YAxis
                      domain={[0, 100]}
                      tick={{ fill: "#94a3b8", fontSize: 12 }}
                      axisLine={false}
                      tickLine={false}
                      unit="%"
                    />
                    <Tooltip
                      formatter={(value: number, name: string) => [`${value}%`, name]}
                      labelFormatter={(_, payload) => {
                        const row = payload?.[0]?.payload as { fullTitle?: string } | undefined
                        return row?.fullTitle || ""
                      }}
                      contentStyle={{
                        borderRadius: 12,
                        border: "1px solid rgba(15,23,42,0.08)",
                        boxShadow: "0 8px 24px rgba(15,23,42,0.08)",
                      }}
                    />
                    <Bar dataKey="accuracy_rate" name="正确率" fill="#059669" radius={[6, 6, 0, 0]} maxBarSize={36}>
                      <LabelList
                        dataKey="accuracy_rate"
                        position="top"
                        formatter={(value: number) => `${value}%`}
                        style={{ fill: "#047857", fontSize: 10, fontWeight: 600 }}
                      />
                    </Bar>
                    <Bar dataKey="error_rate" name="错误率" fill="#e11d48" radius={[6, 6, 0, 0]} maxBarSize={36}>
                      <LabelList
                        dataKey="error_rate"
                        position="top"
                        formatter={(value: number) => `${value}%`}
                        style={{ fill: "#be123c", fontSize: 10, fontWeight: 600 }}
                      />
                    </Bar>
                  </BarChart>
                </ResponsiveContainer>
              )}
            </div>
          </section>

          <section className="rounded-[1.5rem] border border-slate-200/80 bg-white p-6">
            <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
              <div className="flex items-center gap-2">
                <Users className="h-4 w-4 text-slate-400" />
                <h2 className="text-lg font-semibold text-slate-900">学生名单</h2>
              </div>
              <div className="flex flex-wrap gap-2">
                {(["全部", "需关注", "未开始", "活跃", "正常"] as const).map((item) => (
                  <button
                    key={item}
                    type="button"
                    onClick={() => setStatusFilter(item)}
                    className={`rounded-full px-3 py-1.5 text-xs font-semibold transition ${
                      statusFilter === item
                        ? "bg-slate-900 text-white"
                        : "border border-slate-200 text-slate-600 hover:bg-slate-50"
                    }`}
                  >
                    {item}
                  </button>
                ))}
              </div>
            </div>

            <div className="mt-5 overflow-x-auto">
              <table className="min-w-full text-left text-sm">
                <thead>
                  <tr className="border-b border-slate-100 text-xs uppercase tracking-[0.12em] text-slate-400">
                    <th className="px-3 py-3 font-semibold">学生</th>
                    <th className="px-3 py-3 font-semibold">练习</th>
                    <th className="px-3 py-3 font-semibold">正确率</th>
                    <th className="px-3 py-3 font-semibold">待复习</th>
                    <th className="px-3 py-3 font-semibold">队列</th>
                    <th className="px-3 py-3 font-semibold">已掌握</th>
                    <th className="px-3 py-3 font-semibold">最近活跃</th>
                    <th className="px-3 py-3 font-semibold">状态</th>
                    <th className="px-3 py-3 font-semibold">操作</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredStudents.length === 0 ? (
                    <tr>
                      <td colSpan={9} className="px-3 py-10 text-center text-slate-500">
                        当前筛选下没有学生
                      </td>
                    </tr>
                  ) : (
                    filteredStudents.map((student) => (
                      <tr key={student.user_id} className="border-b border-slate-50 last:border-0">
                        <td className="px-3 py-3 font-medium text-slate-900">{student.nickname}</td>
                        <td className="px-3 py-3 text-slate-600">{student.exercise_count}</td>
                        <td className="px-3 py-3 text-slate-600">{student.accuracy_rate}%</td>
                        <td className="px-3 py-3">
                          <span
                            className={
                              (student.due_count || 0) > 0
                                ? "font-semibold text-amber-700"
                                : "text-slate-600"
                            }
                          >
                            {student.due_count ?? 0}
                          </span>
                        </td>
                        <td className="px-3 py-3 text-slate-600">{student.queued_count ?? 0}</td>
                        <td className="px-3 py-3 text-slate-600">{student.mastered_count ?? 0}</td>
                        <td className="px-3 py-3 text-slate-500">{formatActive(student.last_active_at)}</td>
                        <td className="px-3 py-3">
                          <span className={`rounded-full px-2.5 py-1 text-[13px] font-semibold ${statusTone(student.status)}`}>
                            {student.status}
                          </span>
                        </td>
                        <td className="px-3 py-3">
                          <div className="flex flex-wrap gap-2.5">
                            <button
                              type="button"
                              onClick={() => setInsightStudent(student)}
                              className="rounded-full border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50"
                            >
                              学情
                            </button>
                            <button
                              type="button"
                              disabled={busyId === student.user_id}
                              onClick={() => void handleNudge(student)}
                              className="rounded-full border border-amber-200 bg-amber-50 px-4 py-2 text-sm font-semibold text-amber-800 disabled:opacity-50"
                            >
                              提醒
                            </button>
                            <button
                              type="button"
                              disabled={busyId === student.user_id}
                              onClick={() => void handleRemove(student)}
                              className="rounded-full border border-rose-200 bg-rose-50 px-4 py-2 text-sm font-semibold text-rose-700 disabled:opacity-50"
                            >
                              移出
                            </button>
                          </div>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </section>
        </>
      )}

      <Dialog
        open={chapterDetailOpen}
        onOpenChange={(open) => {
          setChapterDetailOpen(open)
          if (!open) {
            setChapterDetail(null)
            setChapterDetailError(null)
          }
        }}
      >
        <DialogContent className="flex max-h-[90vh] max-w-5xl flex-col overflow-hidden sm:rounded-2xl">
          <DialogHeader>
            <DialogTitle>
              {chapterDetail?.chapter_title || "章节明细"} · 学生练习与待复习
            </DialogTitle>
            <DialogDescription>
              {chapterDetail
                ? `${chapterDetail.course_title} · ${chapterDetail.class_name} · 本章共 ${chapterDetail.chapter_exercise_total} 道题 · 正确率 ${chapterDetail.accuracy_rate}% · 错误率 ${chapterDetail.error_rate}% · 到期复习 ${chapterDetail.due_count}`
                : "加载该章每位学生的练习对错与到期待复习情况"}
            </DialogDescription>
          </DialogHeader>

          {chapterDetail && (chapterDetail.weak_focuses || []).length > 0 ? (
            <div className="flex flex-wrap gap-1.5 border-b border-slate-100 pb-3">
              {(chapterDetail.weak_focuses || []).map((focus) => (
                <span
                  key={`${chapterDetail.chapter_id}-${focus.label}`}
                  className="inline-flex items-center gap-1 rounded-full border border-rose-100 bg-rose-50/80 px-2 py-0.5 text-[13px] font-medium text-rose-800"
                >
                  {focus.label}
                  <span className="text-rose-500">错{focus.wrong_count}</span>
                </span>
              ))}
            </div>
          ) : null}

          <div className="min-h-0 flex-1 overflow-y-auto pr-1">
            {chapterDetailLoading ? (
              <p className="px-2 py-10 text-center text-sm text-slate-500">加载中…</p>
            ) : chapterDetailError ? (
              <p className="px-2 py-10 text-center text-sm text-rose-600">{chapterDetailError}</p>
            ) : !chapterDetail || chapterDetail.students.length === 0 ? (
              <p className="px-2 py-10 text-center text-sm text-slate-500">本班暂无学生</p>
            ) : (
              <table className="min-w-full text-left text-sm">
                <thead className="sticky top-0 bg-white">
                  <tr className="border-b border-slate-100 text-xs uppercase tracking-[0.12em] text-slate-400">
                    <th className="px-3 py-3 font-semibold">学生</th>
                    <th className="px-3 py-3 font-semibold" title="本章练习题总数">
                      总题数
                    </th>
                    <th
                      className="px-3 py-3 font-semibold"
                      title="每题仅可作答一次；对+错=已做题数，可小于总题数"
                    >
                      对 / 错
                    </th>
                    <th className="px-3 py-3 font-semibold">正确率</th>
                    <th className="px-3 py-3 font-semibold" title="掌握度复习中已到期、需马上做的题">
                      待复习
                    </th>
                    <th className="px-3 py-3 font-semibold" title="本章未掌握的复习题（含未到期）">
                      队列
                    </th>
                    <th
                      className="px-3 py-3 font-semibold"
                      title="掌握度复习中已连续做对并标记为掌握的错题数"
                    >
                      已掌握
                    </th>
                    <th className="px-3 py-3 font-semibold">最近作答</th>
                    <th className="px-3 py-3 font-semibold">状态</th>
                  </tr>
                </thead>
                <tbody>
                  {chapterDetail.students.map((student) => (
                    <tr key={student.user_id} className="border-b border-slate-50 last:border-0">
                      <td className="px-3 py-3 font-medium text-slate-900">{student.nickname}</td>
                      <td className="px-3 py-3 text-slate-600">
                        {chapterDetail.chapter_exercise_total}
                      </td>
                      <td className="px-3 py-3 text-slate-600">
                        对 {student.correct_count} · 错 {student.wrong_count}
                        {chapterDetail.chapter_exercise_total > 0 ? (
                          <span className="block text-xs text-slate-400">
                            已做 {student.correct_count + student.wrong_count}/
                            {chapterDetail.chapter_exercise_total}
                          </span>
                        ) : null}
                      </td>
                      <td className="px-3 py-3 text-slate-600">
                        {student.exercise_count > 0 ? `${student.accuracy_rate}%` : "—"}
                      </td>
                      <td className="px-3 py-3">
                        <span
                          className={
                            student.due_count > 0 ? "font-semibold text-amber-700" : "text-slate-600"
                          }
                        >
                          {student.due_count}
                        </span>
                      </td>
                      <td className="px-3 py-3 text-slate-600">{student.queued_count}</td>
                      <td className="px-3 py-3 text-slate-600">{student.mastered_count}</td>
                      <td className="px-3 py-3 text-slate-500">{formatActive(student.last_active_at)}</td>
                      <td className="px-3 py-3">
                        <span
                          className={`rounded-full px-2.5 py-1 text-[13px] font-semibold ${statusTone(
                            student.status,
                          )}`}
                        >
                          {student.status}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </div>
        </DialogContent>
      </Dialog>

      <Dialog open={!!insightStudent} onOpenChange={(open) => !open && setInsightStudent(null)}>
        <DialogContent className="max-h-[90vh] max-w-4xl overflow-hidden sm:rounded-2xl">
          <DialogHeader>
            <DialogTitle>{insightStudent?.nickname || "学生"} · 学情详情</DialogTitle>
            <DialogDescription>
              查看该生完整学情：掌握度复习、练习统计、趋势、能力画像、薄弱点与建议。
            </DialogDescription>
          </DialogHeader>
          {insightStudent ? (
            <StudentLearningPanel
              userId={insightStudent.user_id}
              nickname={insightStudent.nickname}
              courses={radarCourses.length > 0 ? radarCourses : undefined}
              initialCourseId={defaultRadarCourseId}
              reviewSummary={{
                due_count: insightStudent.due_count ?? 0,
                queued_count: insightStudent.queued_count ?? 0,
                mastered_count: insightStudent.mastered_count ?? 0,
                weak_chapters: insightStudent.weak_chapters ?? [],
              }}
            />
          ) : null}
        </DialogContent>
      </Dialog>
    </div>
  )
}

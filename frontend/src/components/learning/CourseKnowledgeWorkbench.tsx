import { memo, useCallback, useEffect, useMemo, useState } from "react"
import ReactFlow, {
  Background,
  BackgroundVariant,
  Controls,
  Handle,
  MarkerType,
  Position,
  ReactFlowProvider,
  useReactFlow,
  type Edge,
  type Node,
  type NodeProps,
  useEdgesState,
  useNodesState,
} from "reactflow"
import "reactflow/dist/style.css"
import {
  ArrowLeft,
  ChevronLeft,
  ChevronRight,
  Link2,
  Loader2,
  Network,
  Pencil,
  Plus,
  Presentation,
  RefreshCw,
  Search,
  Sparkles,
  Trash2,
  X,
} from "lucide-react"
import { useNavigate } from "react-router-dom"

import { api, getApiErrorMessage } from "@/lib/api"
import {
  generateCourseNodeClassroom,
  getCourseNodeClassroom,
} from "@/lib/interactiveClassroom"
import { isAiInteractiveClassroomEnabled } from "@/features/studio/config/learningStudioFlags"
import { navigatePush } from "@/lib/navigateBack"
import { useAuthStore } from "@/stores/auth"
import type {
  CourseChapterSummary,
  CourseKnowledgeGraph,
  CourseKnowledgeGraphEdge,
  CourseKnowledgeGraphNode,
} from "@/lib/backendTypes"
import { cn } from "@/lib/utils"

type CourseKgNodeData = CourseKnowledgeGraphNode & {
  selected?: boolean
}

type Mode = "browse" | "manage"

const RELATION_LABEL: Record<string, string> = {
  contains: "contains",
  precedes: "precedes",
  related_to: "related_to",
  prerequisite: "prerequisite",
}

function kindLabel(kind?: string) {
  if (kind === "course") return "课程"
  if (kind === "chapter") return "章节"
  return "知识点"
}

function nodeSize(kind?: string) {
  if (kind === "course") return 108
  if (kind === "chapter") return 86
  return 70
}

/** Compact radial layout (original denser look; nodes may sit close / slightly overlap). */
function layoutRadial(nodes: Node<CourseKgNodeData>[], edges: Edge[]): Node<CourseKgNodeData>[] {
  const children = new Map<string, string[]>()
  edges.forEach((e) => {
    if (!children.has(e.source)) children.set(e.source, [])
    children.get(e.source)!.push(e.target)
  })

  const course = nodes.find((n) => n.data.kind === "course")
  const chapters = nodes
    .filter((n) => n.data.kind === "chapter")
    .sort((a, b) => (a.data.order_index || 0) - (b.data.order_index || 0))
  const concepts = nodes.filter((n) => n.data.kind === "concept")

  const cx = 0
  const cy = 0
  const placed = new Map<string, { x: number; y: number }>()

  if (course) placed.set(course.id, { x: cx, y: cy })

  const chapterRing = 280
  chapters.forEach((chapter, index) => {
    const angle = (Math.PI * 2 * index) / Math.max(chapters.length, 1) - Math.PI / 2
    placed.set(chapter.id, {
      x: cx + Math.cos(angle) * chapterRing,
      y: cy + Math.sin(angle) * chapterRing,
    })

    const kids = concepts.filter(
      (c) =>
        c.data.chapter_id === chapter.data.chapter_id ||
        c.data.chapter_code === chapter.data.chapter_code ||
        (children.get(chapter.id) || []).includes(c.id)
    )
    const uniqueKids = Array.from(new Map(kids.map((k) => [k.id, k])).values())
    const arc = Math.min(Math.PI / 2.2, Math.PI / Math.max(chapters.length, 1) + 0.35)
    uniqueKids.forEach((kid, kidIndex) => {
      const local =
        uniqueKids.length <= 1
          ? angle
          : angle - arc / 2 + (arc * kidIndex) / Math.max(uniqueKids.length - 1, 1)
      const radius = chapterRing + 150
      placed.set(kid.id, {
        x: cx + Math.cos(local) * radius,
        y: cy + Math.sin(local) * radius,
      })
    })
  })

  const leftovers = nodes.filter((n) => !placed.has(n.id))
  leftovers.forEach((node, index) => {
    const angle = (Math.PI * 2 * index) / Math.max(leftovers.length, 1)
    placed.set(node.id, {
      x: cx + Math.cos(angle) * 460,
      y: cy + Math.sin(angle) * 460,
    })
  })

  return nodes.map((node) => {
    const size = nodeSize(node.data.kind)
    const pos = placed.get(node.id) || { x: 0, y: 0 }
    return {
      ...node,
      position: { x: pos.x - size / 2, y: pos.y - size / 2 },
      sourcePosition: Position.Top,
      targetPosition: Position.Top,
    }
  })
}

const CourseCircleNode = memo(function CourseCircleNode({ data, selected }: NodeProps<CourseKgNodeData>) {
  const size = nodeSize(data.kind)
  const palette =
    data.kind === "course"
      ? "bg-emerald-600 text-white border-emerald-500 shadow-emerald-600/25"
      : data.kind === "chapter"
        ? "bg-amber-500 text-white border-amber-400 shadow-amber-500/20"
        : "bg-sky-500/90 text-white border-sky-400 shadow-sky-500/20"

  const centerHandleClass =
    "!h-2 !w-2 !left-1/2 !top-1/2 !-translate-x-1/2 !-translate-y-1/2 !border-0 !bg-transparent !opacity-0"

  return (
    <div
      className={cn(
        "relative flex items-center justify-center rounded-full border-2 px-2 text-center shadow-lg transition",
        palette,
        selected && "ring-4 ring-emerald-300/50 scale-105"
      )}
      style={{ width: size, height: size }}
      title={data.title}
    >
      <Handle type="target" position={Position.Top} className={centerHandleClass} />
      <span className="pointer-events-none line-clamp-3 text-[11px] font-semibold leading-tight">{data.title}</span>
      <Handle type="source" position={Position.Bottom} className={centerHandleClass} />
    </div>
  )
})

const nodeTypes = { courseCircle: CourseCircleNode }

function GraphCanvas({
  nodes,
  edges,
  onNodesChange,
  onEdgesChange,
  onSelect,
}: {
  nodes: Node<CourseKgNodeData>[]
  edges: Edge[]
  onNodesChange: ReturnType<typeof useNodesState>[2]
  onEdgesChange: ReturnType<typeof useEdgesState>[2]
  onSelect: (id: string | null) => void
}) {
  const { fitView } = useReactFlow()

  useEffect(() => {
    const timer = window.setTimeout(() => fitView({ padding: 0.2, duration: 300 }), 60)
    return () => window.clearTimeout(timer)
  }, [nodes.length, edges.length, fitView])

  return (
    <ReactFlow
      nodes={nodes}
      edges={edges}
      onNodesChange={onNodesChange}
      onEdgesChange={onEdgesChange}
      nodeTypes={nodeTypes}
      fitView
      minZoom={0.25}
      maxZoom={1.8}
      nodesDraggable
      onPaneClick={() => onSelect(null)}
      onNodeClick={(_, node) => onSelect(node.id)}
      proOptions={{ hideAttribution: true }}
    >
      <Background variant={BackgroundVariant.Dots} gap={20} size={1} color="#e2e8f0" />
      <Controls showInteractive={false} className="!overflow-hidden !rounded-xl !border-slate-200 !shadow-sm" />
    </ReactFlow>
  )
}

type CourseKnowledgeWorkbenchProps = {
  courseId: string
  courseTitle: string
  chapters: CourseChapterSummary[]
  canManage: boolean
  onOpenChapter: (chapterId: string) => void
  onPreviewTextbook?: () => void
  hasTextbook?: boolean
  onBack?: () => void
  chapterCount?: number
  exerciseCount?: number
  classCount?: number | null
}

export default function CourseKnowledgeWorkbench({
  courseId,
  courseTitle,
  chapters,
  canManage,
  onOpenChapter,
  onPreviewTextbook,
  hasTextbook,
  onBack,
  chapterCount,
  exerciseCount,
  classCount,
}: CourseKnowledgeWorkbenchProps) {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const isTeacherAccount = profile?.role === "teacher" || profile?.role === "admin"
  const canManageClassrooms = Boolean(canManage && isTeacherAccount)
  const aiInteractiveClassroomEnabled = isAiInteractiveClassroomEnabled()
  const [graph, setGraph] = useState<CourseKnowledgeGraph | null>(null)
  const [draftNodes, setDraftNodes] = useState<CourseKnowledgeGraphNode[]>([])
  const [draftEdges, setDraftEdges] = useState<CourseKnowledgeGraphEdge[]>([])
  const [loading, setLoading] = useState(true)
  const [saving, setSaving] = useState(false)
  const [rebuilding, setRebuilding] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const [catalogOpen, setCatalogOpen] = useState(true)
  const [expandedChapterIds, setExpandedChapterIds] = useState<Set<string>>(new Set())
  const [mode, setMode] = useState<Mode>("browse")
  const [nodeQuery, setNodeQuery] = useState("")
  const [edgeQuery, setEdgeQuery] = useState("")
  const [openingClassroom, setOpeningClassroom] = useState(false)
  const [backfillingNode, setBackfillingNode] = useState(false)
  const [classroomError, setClassroomError] = useState<string | null>(null)
  const [classroomStatus, setClassroomStatus] = useState<string | null>(null)
  const [nodes, setNodes, onNodesChange] = useNodesState<CourseKgNodeData>([])
  const [edges, setEdges, onEdgesChange] = useEdgesState([])

  const applyGraphToDraft = useCallback((data: CourseKnowledgeGraph) => {
    setGraph(data)
    setDraftNodes(data.nodes || [])
    setDraftEdges(data.edges || [])
    // 进入页面不默认选中节点，避免立刻弹出详情浮层
    setSelectedId((prev) => (prev && data.nodes.some((n) => n.id === prev) ? prev : null))
  }, [])

  const loadGraph = useCallback(async (action: "load" | "rebuild" = "load") => {
    if (action === "rebuild") setRebuilding(true)
    else setLoading(true)
    setError(null)
    try {
      const response =
        action === "rebuild"
          ? await api.post<CourseKnowledgeGraph>(`/api/courses/${courseId}/knowledge-graph/rebuild`)
          : await api.get<CourseKnowledgeGraph>(`/api/courses/${courseId}/knowledge-graph`)
      applyGraphToDraft(response.data)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setLoading(false)
      setRebuilding(false)
    }
  }, [applyGraphToDraft, courseId])

  useEffect(() => {
    void loadGraph("load")
  }, [loadGraph])

  useEffect(() => {
    const sourceNodes = mode === "manage" ? draftNodes : graph?.nodes || []
    const sourceEdges = mode === "manage" ? draftEdges : graph?.edges || []
    const flowNodes: Node<CourseKgNodeData>[] = sourceNodes.map((node) => ({
      id: node.id,
      type: "courseCircle",
      position: { x: 0, y: 0 },
      data: { ...node, selected: node.id === selectedId },
      selected: node.id === selectedId,
      draggable: true,
    }))
    const flowEdges: Edge[] = sourceEdges.map((edge) => ({
      id: edge.id,
      source: edge.source,
      target: edge.target,
      label: RELATION_LABEL[edge.relation] || edge.relation,
      // 直线连接，避免贝塞尔拐弯
      type: "straight",
      animated: false,
      style: {
        stroke: edge.relation === "precedes" ? "#94a3b8" : "#94a3b8",
        strokeWidth: 1.5,
        strokeDasharray: edge.relation === "precedes" ? "5 4" : undefined,
      },
      labelStyle: { fill: "#64748b", fontSize: 10, fontWeight: 600 },
      labelBgStyle: { fill: "#ffffff", fillOpacity: 0.92 },
      labelBgPadding: [4, 6] as [number, number],
      labelBgBorderRadius: 6,
      markerEnd: { type: MarkerType.ArrowClosed, color: "#94a3b8", width: 15, height: 15 },
    }))
    setNodes(layoutRadial(flowNodes, flowEdges))
    setEdges(flowEdges)
  }, [graph, draftNodes, draftEdges, mode, selectedId, setNodes, setEdges])

  const selectedNode = useMemo(() => {
    const list = mode === "manage" ? draftNodes : graph?.nodes || []
    return list.find((n) => n.id === selectedId) || null
  }, [draftNodes, graph, mode, selectedId])

  const selectedPath = useMemo(() => {
    if (!selectedNode) return []
    const list = mode === "manage" ? draftNodes : graph?.nodes || []
    const course = list.find((n) => n.kind === "course")
    const chapter = list.find(
      (n) =>
        n.kind === "chapter" &&
        (n.chapter_id === selectedNode.chapter_id || n.chapter_code === selectedNode.chapter_code || n.id === selectedNode.id)
    )
    const parts: string[] = []
    if (course) parts.push(course.title)
    if (chapter && chapter.id !== course?.id) parts.push(chapter.title)
    if (selectedNode.kind === "concept") parts.push(selectedNode.title)
    return parts
  }, [draftNodes, graph, mode, selectedNode])

  const refreshClassroomStatus = useCallback(async () => {
    if (!selectedNode || selectedNode.kind !== "concept" || !aiInteractiveClassroomEnabled) {
      setClassroomStatus(null)
      return
    }
    try {
      const session = await getCourseNodeClassroom(courseId, selectedNode.id)
      setClassroomStatus(session.status)
      setClassroomError(null)
    } catch {
      setClassroomStatus("missing")
    }
  }, [aiInteractiveClassroomEnabled, courseId, selectedNode])

  useEffect(() => {
    void refreshClassroomStatus()
  }, [refreshClassroomStatus])

  const handleOpenInteractiveClassroom = useCallback(async () => {
    if (!selectedNode || selectedNode.kind !== "concept" || openingClassroom || backfillingNode) return
    setOpeningClassroom(true)
    setClassroomError(null)
    try {
      const session = await getCourseNodeClassroom(courseId, selectedNode.id)
      if (session.status === "ready" && session.scenes?.length) {
        setClassroomStatus("ready")
        navigatePush(navigate, `/app/interactive-classroom/${session.id}`)
        return
      }
      setClassroomStatus(session.status)
      if (canManageClassrooms) {
        setClassroomError(
          session.status === "generating"
            ? "该知识点课堂生成中，请稍后再试"
            : "互动课堂尚未就绪，可点击「单补课堂」",
        )
      } else {
        setClassroomError(
          session.status === "generating"
            ? "互动课堂生成中，请稍后再试"
            : "互动课堂尚未生成",
        )
      }
    } catch {
      setClassroomStatus("missing")
      setClassroomError(
        canManageClassrooms ? "互动课堂尚未生成，可点击「单补课堂」" : "互动课堂尚未生成",
      )
    } finally {
      setOpeningClassroom(false)
    }
  }, [
    backfillingNode,
    canManageClassrooms,
    courseId,
    navigate,
    openingClassroom,
    selectedNode,
  ])

  const handleBackfillSingleClassroom = useCallback(async () => {
    if (!selectedNode || selectedNode.kind !== "concept" || !canManageClassrooms || backfillingNode) {
      return
    }
    setBackfillingNode(true)
    setClassroomError(null)
    try {
      const session = await generateCourseNodeClassroom(courseId, selectedNode.id, false)
      setClassroomStatus(session.status)
      if (session.status === "ready" && session.scenes?.length) {
        navigatePush(navigate, `/app/interactive-classroom/${session.id}`)
        return
      }
      setClassroomError(session.error_message || "单补未完成，请稍后重试")
    } catch (err) {
      setClassroomError(getApiErrorMessage(err))
      await refreshClassroomStatus()
    } finally {
      setBackfillingNode(false)
    }
  }, [
    backfillingNode,
    canManageClassrooms,
    courseId,
    navigate,
    refreshClassroomStatus,
    selectedNode,
  ])

  const catalogSections = useMemo(() => {
    const graphNodes = graph?.nodes || []
    const graphEdges = graph?.edges || []
    const chapterNodes = graphNodes
      .filter((n) => n.kind === "chapter")
      .sort((a, b) => (a.order_index || 0) - (b.order_index || 0))

    const chaptersForCatalog =
      chapterNodes.length > 0
        ? chapterNodes
        : chapters.map((chapter, index) => ({
            id: `fallback-${chapter.id}`,
            kind: "chapter" as const,
            title: chapter.title,
            chapter_id: chapter.id,
            chapter_code: chapter.code,
            order_index: chapter.order_index || index + 1,
            summary: chapter.summary || "",
            study_suggestion: "",
            textbook_excerpt: "",
            key_points: chapter.key_points || [],
            grounded_on_textbook: true,
          }))

    return chaptersForCatalog.map((chapter) => {
      const childIds = new Set(
        graphEdges
          .filter((e) => e.source === chapter.id && e.relation === "contains")
          .map((e) => e.target)
      )
      const fromEdges = graphNodes
        .filter((n) => n.kind === "concept" && childIds.has(n.id))
        .sort((a, b) => (a.order_index || 0) - (b.order_index || 0))

      const fromChapterLink = graphNodes
        .filter(
          (n) =>
            n.kind === "concept" &&
            (n.chapter_id === chapter.chapter_id || n.chapter_code === chapter.chapter_code)
        )
        .sort((a, b) => (a.order_index || 0) - (b.order_index || 0))

      const sections = (fromEdges.length ? fromEdges : fromChapterLink).length
        ? fromEdges.length
          ? fromEdges
          : fromChapterLink
        : (chapter.key_points || []).map((title, index) => ({
            id: `${chapter.id}-kp-${index}`,
            kind: "concept" as const,
            title,
            chapter_id: chapter.chapter_id,
            chapter_code: chapter.chapter_code,
            order_index: index + 1,
            summary: "",
            study_suggestion: "",
            textbook_excerpt: "",
            key_points: [title],
            grounded_on_textbook: true,
          }))

      // de-dupe by id
      const unique = Array.from(new Map(sections.map((s) => [s.id, s])).values())
      return { chapter, sections: unique }
    })
  }, [chapters, graph])

  useEffect(() => {
    if (!catalogSections.length) return
    setExpandedChapterIds((prev) => {
      if (prev.size > 0) return prev
      return new Set(catalogSections.map((item) => item.chapter.id))
    })
  }, [catalogSections])

  const toggleChapterExpand = (chapterId: string) => {
    setExpandedChapterIds((prev) => {
      const next = new Set(prev)
      if (next.has(chapterId)) next.delete(chapterId)
      else next.add(chapterId)
      return next
    })
  }

  const filteredNodes = useMemo(() => {
    const q = nodeQuery.trim().toLowerCase()
    if (!q) return draftNodes
    return draftNodes.filter(
      (n) =>
        n.title.toLowerCase().includes(q) ||
        (n.summary || "").toLowerCase().includes(q) ||
        (n.kind || "").toLowerCase().includes(q)
    )
  }, [draftNodes, nodeQuery])

  const filteredEdges = useMemo(() => {
    const q = edgeQuery.trim().toLowerCase()
    const titleOf = (id: string) => draftNodes.find((n) => n.id === id)?.title || id
    if (!q) return draftEdges
    return draftEdges.filter((e) => {
      const blob = `${titleOf(e.source)} ${titleOf(e.target)} ${e.relation}`.toLowerCase()
      return blob.includes(q)
    })
  }, [draftEdges, draftNodes, edgeQuery])

  const saveDraft = async () => {
    setSaving(true)
    setError(null)
    try {
      const response = await api.put<CourseKnowledgeGraph>(`/api/courses/${courseId}/knowledge-graph`, {
        nodes: draftNodes,
        edges: draftEdges,
      })
      applyGraphToDraft(response.data)
      setMode("browse")
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  const addNode = () => {
    const id = `concept-manual-${Date.now()}`
    const chapter = chapters[0]
    setDraftNodes((prev) => [
      ...prev,
      {
        id,
        kind: "concept",
        title: "新知识点",
        chapter_id: chapter?.id,
        chapter_code: chapter?.code,
        order_index: prev.length + 1,
        summary: "请填写基于教材的摘要",
        study_suggestion: "请填写学习建议",
        textbook_excerpt: "",
        key_points: [],
        grounded_on_textbook: true,
        generation_source: "manual",
      },
    ])
    setSelectedId(id)
  }

  const updateNode = (id: string, patch: Partial<CourseKnowledgeGraphNode>) => {
    setDraftNodes((prev) => prev.map((n) => (n.id === id ? { ...n, ...patch } : n)))
  }

  const deleteNode = (id: string) => {
    setDraftNodes((prev) => prev.filter((n) => n.id !== id))
    setDraftEdges((prev) => prev.filter((e) => e.source !== id && e.target !== id))
    if (selectedId === id) setSelectedId(null)
  }

  const addEdge = () => {
    if (draftNodes.length < 2) return
    const source = draftNodes.find((n) => n.kind === "chapter")?.id || draftNodes[0].id
    const target = draftNodes.find((n) => n.id !== source)?.id || draftNodes[1]?.id
    if (!target) return
    const id = `e-manual-${Date.now()}`
    setDraftEdges((prev) => [...prev, { id, source, target, relation: "contains" }])
  }

  const updateEdge = (id: string, patch: Partial<CourseKnowledgeGraphEdge>) => {
    setDraftEdges((prev) => prev.map((e) => (e.id === id ? { ...e, ...patch } : e)))
  }

  const deleteEdge = (id: string) => {
    setDraftEdges((prev) => prev.filter((e) => e.id !== id))
  }

  return (
    <section className="fixed inset-0 z-[110] flex flex-col bg-[#f4f6f8]">
      {/* 悬浮顶栏：尽量不占主体高度 */}
      <div className="pointer-events-none absolute inset-x-0 top-0 z-30 flex items-start justify-between gap-3 p-3 sm:p-4">
        <div className="pointer-events-auto flex min-w-0 flex-wrap items-center gap-2">
          <div className="flex min-w-0 items-center gap-2 rounded-2xl border border-slate-200/80 bg-white/90 px-2 py-2 shadow-sm backdrop-blur">
            {onBack ? (
              <button
                type="button"
                onClick={onBack}
                className="inline-flex h-9 w-9 items-center justify-center rounded-xl text-slate-600 hover:bg-slate-100"
                title="返回"
              >
                <ArrowLeft className="h-4 w-4" />
              </button>
            ) : null}
            <div className="min-w-0 pr-2">
              <p className="truncate text-sm font-semibold text-slate-900">{courseTitle}</p>
              <p className="truncate text-[11px] text-slate-500">
                {graph?.nodes?.length || 0} 节点 · {graph?.edges?.length || 0} 关系
              </p>
            </div>
          </div>

          {/* 课程统计胶囊：班级数仅教师端 */}
          <div className="inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white/90 px-1.5 py-1.5 shadow-sm backdrop-blur">
            <div className="min-w-[3.25rem] rounded-full bg-slate-50 px-3 py-1.5 text-center">
              <p className="text-base font-semibold leading-none text-slate-900">
                {chapterCount ?? chapters.length}
              </p>
              <p className="mt-1 text-[11px] text-slate-500">章节</p>
            </div>
            <div className="min-w-[3.25rem] rounded-full bg-slate-50 px-3 py-1.5 text-center">
              <p className="text-base font-semibold leading-none text-slate-900">{exerciseCount ?? 0}</p>
              <p className="mt-1 text-[11px] text-slate-500">练习</p>
            </div>
            {canManage ? (
              <div className="min-w-[3.25rem] rounded-full bg-slate-50 px-3 py-1.5 text-center">
                <p className="text-base font-semibold leading-none text-slate-900">
                  {classCount == null || classCount === 0 ? "全" : classCount}
                </p>
                <p className="mt-1 text-[11px] text-slate-500">班级数</p>
              </div>
            ) : null}
          </div>
        </div>

        <div className="pointer-events-auto flex flex-wrap items-center justify-end gap-2">
          {hasTextbook && onPreviewTextbook ? (
            <button
              type="button"
              onClick={onPreviewTextbook}
              className="inline-flex h-9 items-center rounded-xl border border-slate-200 bg-white/90 px-3 text-sm font-medium text-slate-700 shadow-sm backdrop-blur hover:bg-white"
            >
              预览教材
            </button>
          ) : null}
          {canManage ? (
            <>
              <div className="inline-flex rounded-xl border border-slate-200 bg-white/90 p-0.5 shadow-sm backdrop-blur">
                <button
                  type="button"
                  onClick={() => setMode("browse")}
                  className={cn(
                    "rounded-[0.7rem] px-3 py-1.5 text-sm font-medium",
                    mode === "browse" ? "bg-slate-900 text-white" : "text-slate-500"
                  )}
                >
                  图谱浏览
                </button>
                <button
                  type="button"
                  onClick={() => setMode("manage")}
                  className={cn(
                    "rounded-[0.7rem] px-3 py-1.5 text-sm font-medium",
                    mode === "manage" ? "bg-slate-900 text-white" : "text-slate-500"
                  )}
                >
                  节点管理
                </button>
              </div>
              <button
                type="button"
                onClick={() => void loadGraph("rebuild")}
                disabled={rebuilding || loading}
                className="inline-flex h-9 items-center gap-1.5 rounded-xl border border-slate-200 bg-white/90 px-3 text-sm font-medium text-slate-700 shadow-sm backdrop-blur hover:bg-white disabled:opacity-60"
              >
                {rebuilding ? <Loader2 className="h-4 w-4 animate-spin" /> : <RefreshCw className="h-4 w-4" />}
                按教材重抽
              </button>
            </>
          ) : null}
        </div>
      </div>

      {mode === "browse" ? (
        <div className="relative flex min-h-0 flex-1 pt-16">
          <aside
            className={cn(
              "relative z-20 flex-shrink-0 border-r border-slate-200/80 bg-white/95 shadow-[4px_0_24px_rgba(15,23,42,0.04)] backdrop-blur transition-all",
              catalogOpen ? "w-60" : "w-11"
            )}
          >
            <div className="flex items-center justify-between px-2 py-3">
              {catalogOpen ? <p className="px-1 text-xs font-semibold text-slate-500">章节目录</p> : null}
              <button
                type="button"
                onClick={() => setCatalogOpen((v) => !v)}
                className="inline-flex h-7 w-7 items-center justify-center rounded-lg text-slate-500 hover:bg-slate-100"
                title={catalogOpen ? "收起目录" : "展开目录"}
              >
                {catalogOpen ? <ChevronLeft className="h-4 w-4" /> : <ChevronRight className="h-4 w-4" />}
              </button>
            </div>
            {catalogOpen ? (
              <div className="max-h-[calc(100%-3rem)] space-y-1 overflow-y-auto px-2 pb-4">
                {catalogSections.map(({ chapter, sections }, index) => {
                  const isChapterSelected = selectedId === chapter.id
                  const expanded = expandedChapterIds.has(chapter.id)
                  const containsSelected =
                    !!selectedNode &&
                    selectedNode.kind === "concept" &&
                    (selectedNode.chapter_id === chapter.chapter_id ||
                      selectedNode.chapter_code === chapter.chapter_code ||
                      sections.some((s) => s.id === selectedNode.id))
                  return (
                    <div key={chapter.id} className="space-y-0.5">
                      <div
                        className={cn(
                          "flex w-full items-start gap-1 rounded-xl px-1.5 py-1.5 text-left text-sm transition",
                          isChapterSelected || containsSelected
                            ? "bg-emerald-50 text-emerald-900"
                            : "text-slate-700 hover:bg-slate-50"
                        )}
                      >
                        <button
                          type="button"
                          onClick={() => toggleChapterExpand(chapter.id)}
                          className="mt-0.5 inline-flex h-5 w-5 flex-shrink-0 items-center justify-center rounded text-slate-400 hover:bg-white/80 hover:text-slate-600"
                          title={expanded ? "收起小节" : "展开小节"}
                        >
                          {expanded ? (
                            <ChevronLeft className="h-3.5 w-3.5 -rotate-90" />
                          ) : (
                            <ChevronRight className="h-3.5 w-3.5" />
                          )}
                        </button>
                        <button
                          type="button"
                          onClick={() => setSelectedId(chapter.id)}
                          className="min-w-0 flex-1 text-left"
                        >
                          <span className="mr-1.5 text-xs font-semibold text-slate-400">
                            {String(index + 1).padStart(2, "0")}
                          </span>
                          <span className="font-medium">{chapter.title}</span>
                        </button>
                      </div>
                      {expanded && sections.length > 0 ? (
                        <div className="ml-4 space-y-0.5 border-l border-slate-200 pl-2">
                          {sections.map((section, sectionIndex) => {
                            const isSectionSelected = selectedId === section.id
                            return (
                              <button
                                key={section.id}
                                type="button"
                                onClick={() => {
                                  if (graph?.nodes?.some((n) => n.id === section.id)) {
                                    setSelectedId(section.id)
                                  } else {
                                    setSelectedId(chapter.id)
                                  }
                                }}
                                className={cn(
                                  "flex w-full items-start gap-1.5 rounded-lg px-2 py-1.5 text-left text-xs transition",
                                  isSectionSelected
                                    ? "bg-sky-50 font-medium text-sky-800"
                                    : "text-slate-600 hover:bg-slate-50"
                                )}
                              >
                                <span className="mt-0.5 text-[10px] text-slate-400">
                                  {index + 1}.{sectionIndex + 1}
                                </span>
                                <span className="line-clamp-2">{section.title}</span>
                              </button>
                            )
                          })}
                        </div>
                      ) : null}
                    </div>
                  )
                })}
              </div>
            ) : null}
          </aside>

          <div className="relative min-h-0 min-w-0 flex-1">
            {loading && (
              <div className="absolute inset-0 z-10 flex items-center justify-center bg-[#f4f6f8]/70">
                <div className="flex items-center gap-2 text-sm text-slate-500">
                  <Loader2 className="h-4 w-4 animate-spin" />
                  正在根据教材生成知识图谱...
                </div>
              </div>
            )}
            {error && !loading && (
              <div className="absolute inset-0 z-10 flex flex-col items-center justify-center gap-3 px-6 text-center">
                <p className="text-sm text-slate-600">{error}</p>
                <button
                  type="button"
                  onClick={() => void loadGraph("load")}
                  className="rounded-xl bg-slate-900 px-4 py-2 text-sm font-medium text-white"
                >
                  重试
                </button>
              </div>
            )}
            <ReactFlowProvider>
              <GraphCanvas
                nodes={nodes}
                edges={edges}
                onNodesChange={onNodesChange}
                onEdgesChange={onEdgesChange}
                onSelect={setSelectedId}
              />
            </ReactFlowProvider>

            {selectedNode ? (
              <div
                className="absolute bottom-4 right-4 z-20 flex max-h-[calc(100%-5.5rem)] w-[min(22rem,calc(100%-2rem))] flex-col overflow-hidden rounded-2xl border border-slate-200 bg-white/95 shadow-xl backdrop-blur"
                onWheel={(e) => e.stopPropagation()}
              >
                <div className="flex shrink-0 items-start justify-between gap-3 border-b border-slate-100 px-4 pb-3 pt-4">
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-1.5">
                      <span className="rounded-full bg-slate-100 px-2 py-0.5 text-[11px] font-semibold text-slate-600">
                        {kindLabel(selectedNode.kind)}
                      </span>
                      {selectedNode.grounded_on_textbook ? (
                        <span className="rounded-full bg-emerald-50 px-2 py-0.5 text-[11px] font-semibold text-emerald-700">
                          教材锚定
                        </span>
                      ) : null}
                    </div>
                    <h3 className="mt-2 text-base font-semibold text-slate-900">{selectedNode.title}</h3>
                    {selectedPath.length > 0 ? (
                      <p className="mt-1 line-clamp-2 text-xs leading-5 text-slate-500">
                        {selectedPath.join(" › ")}
                      </p>
                    ) : null}
                  </div>
                  <button
                    type="button"
                    onClick={() => setSelectedId(null)}
                    className="rounded-lg p-1 text-slate-400 hover:bg-slate-100 hover:text-slate-600"
                  >
                    <X className="h-4 w-4" />
                  </button>
                </div>

                <div className="min-h-0 flex-1 space-y-3 overflow-y-auto overscroll-contain px-4 py-3">
                  <div>
                    <p className="text-[11px] font-semibold uppercase tracking-[0.14em] text-slate-400">摘要</p>
                    <p className="mt-1 text-sm leading-6 text-slate-700">{selectedNode.summary || "暂无摘要"}</p>
                  </div>
                  {Array.isArray(selectedNode.key_points) && selectedNode.key_points.length > 0 ? (
                    <div>
                      <p className="text-[11px] font-semibold uppercase tracking-[0.14em] text-slate-400">核心法则</p>
                      <ul className="mt-1.5 space-y-1.5">
                        {selectedNode.key_points
                          .map((p) => String(p || "").trim())
                          .filter(Boolean)
                          .slice(0, 6)
                          .map((point) => (
                            <li key={point} className="flex gap-2 text-sm leading-6 text-slate-700">
                              <span className="mt-2 h-1.5 w-1.5 shrink-0 rounded-full bg-emerald-500" />
                              <span>{point}</span>
                            </li>
                          ))}
                      </ul>
                    </div>
                  ) : null}
                  <div className="rounded-xl bg-emerald-50/80 p-3">
                    <p className="flex items-center gap-1.5 text-[11px] font-semibold text-emerald-700">
                      <Sparkles className="h-3.5 w-3.5" />
                      学习建议
                    </p>
                    <div className="mt-1 space-y-1.5 text-sm leading-6 text-emerald-950/90">
                      {(selectedNode.study_suggestion || "先理解教材对应内容，再进入练习巩固。")
                        .split(/(?=①|②|③|④|⑤)/)
                        .map((part) => part.trim())
                        .filter(Boolean)
                        .map((part) => (
                          <p key={part}>{part}</p>
                        ))}
                    </div>
                  </div>
                </div>

                {(selectedNode.kind === "concept" && aiInteractiveClassroomEnabled) || selectedNode.chapter_id ? (
                  <div className="shrink-0 space-y-2 border-t border-slate-100 px-4 pb-4 pt-3">
                    {selectedNode.kind === "concept" && aiInteractiveClassroomEnabled ? (
                      <>
                        <button
                          type="button"
                          data-testid="course-open-classroom"
                          onClick={() => void handleOpenInteractiveClassroom()}
                          disabled={openingClassroom || backfillingNode}
                          className="inline-flex h-10 w-full items-center justify-center gap-1.5 rounded-xl bg-gradient-to-r from-teal-600 to-sky-600 text-sm font-semibold text-white hover:from-teal-500 hover:to-sky-500 disabled:opacity-60"
                        >
                          {openingClassroom ? (
                            <Loader2 className="h-4 w-4 animate-spin" />
                          ) : (
                            <Presentation className="h-4 w-4" />
                          )}
                          {openingClassroom ? "正在打开…" : "进入 AI 互动课堂"}
                        </button>
                        {canManageClassrooms && classroomStatus !== "ready" ? (
                          <button
                            type="button"
                            data-testid="course-backfill-single-classroom"
                            onClick={() => void handleBackfillSingleClassroom()}
                            disabled={backfillingNode || openingClassroom}
                            className="inline-flex h-10 w-full items-center justify-center gap-1.5 rounded-xl border border-teal-200 bg-teal-50 text-sm font-semibold text-teal-700 hover:bg-teal-100 disabled:opacity-60"
                          >
                            {backfillingNode ? (
                              <Loader2 className="h-4 w-4 animate-spin" />
                            ) : (
                              <RefreshCw className="h-4 w-4" />
                            )}
                            {backfillingNode ? "单补生成中…" : "单补课堂"}
                          </button>
                        ) : null}
                        {classroomError ? (
                          <p className="text-center text-xs text-rose-600">{classroomError}</p>
                        ) : classroomStatus === "ready" ? (
                          <p className="text-center text-xs text-emerald-600">互动课堂已就绪</p>
                        ) : classroomStatus === "missing" || classroomStatus === "failed" || classroomStatus === "pending" ? (
                          <p className="text-center text-xs text-slate-500">
                            {canManageClassrooms ? "互动课堂尚未就绪，可单补当前知识点" : "互动课堂尚未生成"}
                          </p>
                        ) : null}
                      </>
                    ) : null}
                    {selectedNode.chapter_id ? (
                      <button
                        type="button"
                        onClick={() => onOpenChapter(selectedNode.chapter_id!)}
                        className="inline-flex h-10 w-full items-center justify-center gap-1.5 rounded-xl bg-slate-900 text-sm font-semibold text-white hover:bg-slate-800"
                      >
                        进入本章学习
                        <ChevronRight className="h-4 w-4" />
                      </button>
                    ) : null}
                  </div>
                ) : null}
              </div>
            ) : null}
          </div>
        </div>
      ) : (
        <div className="grid min-h-0 flex-1 gap-4 overflow-hidden p-4 pt-20 lg:grid-cols-2">
          <div className="flex min-h-0 flex-col rounded-2xl border border-slate-200 bg-white shadow-sm">
            <div className="flex items-center justify-between gap-2 border-b border-slate-100 px-4 py-3">
              <div className="flex items-center gap-2 text-slate-800">
                <Network className="h-4 w-4 text-emerald-600" />
                <h3 className="text-sm font-semibold">节点管理</h3>
              </div>
              <button
                type="button"
                onClick={addNode}
                className="inline-flex h-8 items-center gap-1 rounded-lg bg-slate-900 px-2.5 text-xs font-semibold text-white"
              >
                <Plus className="h-3.5 w-3.5" />
                添加节点
              </button>
            </div>
            <div className="border-b border-slate-100 px-4 py-2">
              <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2">
                <Search className="h-4 w-4 text-slate-400" />
                <input
                  value={nodeQuery}
                  onChange={(e) => setNodeQuery(e.target.value)}
                  placeholder="搜索节点标题或摘要"
                  className="w-full bg-transparent text-sm outline-none"
                />
              </div>
            </div>
            <div className="min-h-0 flex-1 space-y-2 overflow-y-auto p-3">
              {filteredNodes.map((node) => (
                <div key={node.id} className="rounded-xl border border-slate-200 bg-slate-50/60 p-3">
                  <div className="flex items-start gap-2">
                    <div className="min-w-0 flex-1 space-y-2">
                      <div className="flex flex-wrap items-center gap-2">
                        <select
                          value={node.kind}
                          onChange={(e) => updateNode(node.id, { kind: e.target.value })}
                          className="rounded-lg border border-slate-200 bg-white px-2 py-1 text-xs"
                        >
                          <option value="course">课程</option>
                          <option value="chapter">章节</option>
                          <option value="concept">知识点</option>
                        </select>
                        <input
                          value={node.title}
                          onChange={(e) => updateNode(node.id, { title: e.target.value })}
                          className="min-w-0 flex-1 rounded-lg border border-slate-200 bg-white px-2 py-1 text-sm font-medium"
                        />
                      </div>
                      <textarea
                        value={node.summary || ""}
                        onChange={(e) => updateNode(node.id, { summary: e.target.value })}
                        rows={2}
                        placeholder="摘要（基于教材）"
                        className="w-full rounded-lg border border-slate-200 bg-white px-2 py-1.5 text-xs leading-5 text-slate-600"
                      />
                      <textarea
                        value={node.study_suggestion || ""}
                        onChange={(e) => updateNode(node.id, { study_suggestion: e.target.value })}
                        rows={2}
                        placeholder="学习建议"
                        className="w-full rounded-lg border border-slate-200 bg-white px-2 py-1.5 text-xs leading-5 text-slate-600"
                      />
                      <select
                        value={node.chapter_id || ""}
                        onChange={(e) => {
                          const chapter = chapters.find((c) => c.id === e.target.value)
                          updateNode(node.id, {
                            chapter_id: chapter?.id,
                            chapter_code: chapter?.code,
                          })
                        }}
                        className="w-full rounded-lg border border-slate-200 bg-white px-2 py-1 text-xs"
                      >
                        <option value="">关联章节（可选）</option>
                        {chapters.map((chapter) => (
                          <option key={chapter.id} value={chapter.id}>
                            {chapter.title}
                          </option>
                        ))}
                      </select>
                    </div>
                    <button
                      type="button"
                      onClick={() => deleteNode(node.id)}
                      className="rounded-lg p-1.5 text-rose-500 hover:bg-rose-50"
                      title="删除节点"
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>
              ))}
            </div>
          </div>

          <div className="flex min-h-0 flex-col rounded-2xl border border-slate-200 bg-white shadow-sm">
            <div className="flex items-center justify-between gap-2 border-b border-slate-100 px-4 py-3">
              <div className="flex items-center gap-2 text-slate-800">
                <Link2 className="h-4 w-4 text-emerald-600" />
                <h3 className="text-sm font-semibold">关系管理</h3>
              </div>
              <button
                type="button"
                onClick={addEdge}
                className="inline-flex h-8 items-center gap-1 rounded-lg bg-slate-900 px-2.5 text-xs font-semibold text-white"
              >
                <Plus className="h-3.5 w-3.5" />
                添加关系
              </button>
            </div>
            <div className="border-b border-slate-100 px-4 py-2">
              <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2">
                <Search className="h-4 w-4 text-slate-400" />
                <input
                  value={edgeQuery}
                  onChange={(e) => setEdgeQuery(e.target.value)}
                  placeholder="搜索关系类型或节点名"
                  className="w-full bg-transparent text-sm outline-none"
                />
              </div>
            </div>
            <div className="min-h-0 flex-1 space-y-2 overflow-y-auto p-3">
              {filteredEdges.map((edge) => (
                <div key={edge.id} className="rounded-xl border border-slate-200 bg-slate-50/60 p-3">
                  <div className="flex items-start gap-2">
                    <div className="min-w-0 flex-1 space-y-2">
                      <div className="grid gap-2 sm:grid-cols-2">
                        <select
                          value={edge.source}
                          onChange={(e) => updateEdge(edge.id, { source: e.target.value })}
                          className="rounded-lg border border-slate-200 bg-white px-2 py-1.5 text-xs"
                        >
                          {draftNodes.map((n) => (
                            <option key={n.id} value={n.id}>
                              {n.title}
                            </option>
                          ))}
                        </select>
                        <select
                          value={edge.target}
                          onChange={(e) => updateEdge(edge.id, { target: e.target.value })}
                          className="rounded-lg border border-slate-200 bg-white px-2 py-1.5 text-xs"
                        >
                          {draftNodes.map((n) => (
                            <option key={n.id} value={n.id}>
                              {n.title}
                            </option>
                          ))}
                        </select>
                      </div>
                      <select
                        value={edge.relation}
                        onChange={(e) => updateEdge(edge.id, { relation: e.target.value })}
                        className="w-full rounded-lg border border-slate-200 bg-white px-2 py-1.5 text-xs"
                      >
                        <option value="contains">contains</option>
                        <option value="precedes">precedes</option>
                        <option value="related_to">related_to</option>
                        <option value="prerequisite">prerequisite</option>
                      </select>
                    </div>
                    <button
                      type="button"
                      onClick={() => deleteEdge(edge.id)}
                      className="rounded-lg p-1.5 text-rose-500 hover:bg-rose-50"
                      title="删除关系"
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>
              ))}
            </div>
          </div>

          <div className="flex items-center justify-between gap-3 rounded-2xl border border-slate-200 bg-white px-4 py-3 shadow-sm lg:col-span-2">
            <p className="text-sm text-slate-500">
              {error ? <span className="text-rose-600">{error}</span> : "修改后保存，将写回本课教材知识图谱。"}
            </p>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={() => {
                  if (graph) applyGraphToDraft(graph)
                  setMode("browse")
                }}
                className="rounded-xl border border-slate-200 bg-white px-4 py-2 text-sm font-medium text-slate-700"
              >
                取消
              </button>
              <button
                type="button"
                onClick={() => void saveDraft()}
                disabled={saving}
                className="inline-flex items-center gap-1.5 rounded-xl bg-slate-900 px-4 py-2 text-sm font-semibold text-white disabled:opacity-60"
              >
                {saving ? <Loader2 className="h-4 w-4 animate-spin" /> : <Pencil className="h-4 w-4" />}
                保存图谱
              </button>
            </div>
          </div>
        </div>
      )}
    </section>
  )
}

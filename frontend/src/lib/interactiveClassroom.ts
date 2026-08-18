/**
 * AI 互动课堂 API 客户端
 */

import axios from "axios"

import { api } from "./api"

export type ClassroomSourceType = "concept_task" | "course_concept"
export type ClassroomStatus = "pending" | "generating" | "ready" | "failed"
export type ClassroomSceneType = "slide" | "quiz" | "diagram" | "simulation"

export interface ClassroomOutlineScene {
  id: string
  type: ClassroomSceneType
  title: string
  goal?: string
  key_points?: string[]
  estimated_minutes?: number
  diagram_type?: "flowchart" | "mindmap" | "hierarchy" | "system"
  key_variables?: string[]
  quiz_config?: { question_count: number; difficulty: "easy" | "medium" | "hard" }
}

export interface ClassroomOutline {
  course_title: string
  language?: string
  scenes: ClassroomOutlineScene[]
}

export interface ClassroomQuizOption {
  label: string
  text: string
}

export interface ClassroomQuizQuestion {
  id: string
  type: "single" | "multiple"
  question: string
  options: ClassroomQuizOption[]
  answer: string[]
  analysis?: string
  points?: number
}

export interface ClassroomSlideScene {
  id: string
  type: "slide"
  title: string
  bullets: string[]
  speaker_notes?: string
  key_formula?: string | null
}

export interface ClassroomQuizScene {
  id: string
  type: "quiz"
  title: string
  questions: ClassroomQuizQuestion[]
}

export interface ClassroomDiagramNode {
  id: string
  label: string
  details?: string
}

export interface ClassroomDiagramEdge {
  from: string
  to: string
  label?: string
}

export interface ClassroomDiagramScene {
  id: string
  type: "diagram"
  title: string
  description?: string
  layout?: "flowchart" | "mindmap" | "hierarchy" | "system"
  nodes: ClassroomDiagramNode[]
  edges: ClassroomDiagramEdge[]
  reveal_order?: string[]
}

export interface ClassroomSimulationVariable {
  name: string
  label: string
  min: number
  max: number
  default: number
  unit?: string
}

export interface ClassroomSimulationDerivedOutput {
  name: string
  label: string
  expression: string
  unit?: string
}

export interface ClassroomSimulationPreset {
  name: string
  values: Record<string, number>
}

export interface ClassroomSimulationChart {
  /** curve：连续折线；histogram：柱状（离散质量更贴合） */
  type: "curve" | "histogram"
  /** 横轴变量（播放/单步沿此轴推进） */
  x_variable: string
  /** 纵轴对应的 derived_outputs.name */
  y_output: string
  /** histogram 分箱上限（连续轴时使用） */
  bins?: number
}

export interface ClassroomSimulationScene {
  id: string
  type: "simulation"
  title: string
  concept: string
  description?: string
  variables: ClassroomSimulationVariable[]
  formula_hint?: string | null
  derived_outputs?: ClassroomSimulationDerivedOutput[]
  presets?: ClassroomSimulationPreset[]
  chart?: ClassroomSimulationChart | null
  /** 锚定的本课知识点（与不相干实验隔离） */
  grounded_key_point?: string | null
  observation_prompt?: string
}

export type ClassroomScene =
  | ClassroomSlideScene
  | ClassroomQuizScene
  | ClassroomDiagramScene
  | ClassroomSimulationScene

/** 多选判分：集合相等（与顺序无关） */
export function arraysEqualAsSet(a: string[], b: string[]): boolean {
  if (a.length !== b.length) return false
  const sa = new Set(a)
  return b.every((x) => sa.has(x))
}

export function gradeClassroomQuiz(
  questions: ClassroomQuizQuestion[],
  answers: Record<string, string[]>
): { score: number; maxScore: number; correctCount: number; results: Record<string, boolean> } {
  let score = 0
  let maxScore = 0
  let correctCount = 0
  const results: Record<string, boolean> = {}
  for (const q of questions) {
    const pts = Math.max(1, Number(q.points) || 1)
    maxScore += pts
    const ok = arraysEqualAsSet(answers[q.id] || [], q.answer || [])
    results[q.id] = ok
    if (ok) {
      score += pts
      correctCount += 1
    }
  }
  return { score, maxScore, correctCount, results }
}

/**
 * 安全算术表达式求值：仅支持变量、数字与 + - * / ( ) ^
 */
export function evalSafeExpression(expression: string, vars: Record<string, number>): number | null {
  const expr = (expression || "").trim()
  if (!expr || !/^[0-9A-Za-z_+\-*/().^\s]+$/.test(expr)) return null

  // ^ → **
  let transformed = expr.replace(/\^/g, "**")
  // 替换变量（按长度降序，避免前缀冲突）
  const names = Object.keys(vars).sort((a, b) => b.length - a.length)
  for (const name of names) {
    const re = new RegExp(`\\b${name}\\b`, "g")
    transformed = transformed.replace(re, String(vars[name]))
  }
  if (/[A-Za-z_]/.test(transformed)) return null
  try {
    // eslint-disable-next-line no-new-func
    const value = Function(`"use strict"; return (${transformed});`)()
    return typeof value === "number" && Number.isFinite(value) ? value : null
  } catch {
    return null
  }
}

/** 解析 simulation 图配置；缺省时按变量启发式补齐（兼容旧会话） */
export function resolveSimulationChart(
  scene: Pick<ClassroomSimulationScene, "variables" | "derived_outputs" | "chart">
): ClassroomSimulationChart | null {
  const variables = scene.variables || []
  const derived = scene.derived_outputs || []
  if (!variables.length || !derived.length) return null

  const preferred = new Set(["t", "time", "n", "k", "x", "steps", "epoch"])
  const pickX = () => {
    const hit = variables.find((v) => {
      const name = v.name.toLowerCase()
      return preferred.has(name) || /时间|次数|步数|样本/.test(v.label || "")
    })
    return (hit || variables[0]).name
  }

  const raw = scene.chart
  const x_variable =
    raw?.x_variable && variables.some((v) => v.name === raw.x_variable)
      ? raw.x_variable
      : pickX()
  const y_output =
    raw?.y_output && derived.some((d) => d.name === raw.y_output)
      ? raw.y_output
      : derived[0].name

  let type: "curve" | "histogram" = raw?.type === "histogram" || raw?.type === "curve" ? raw.type : "curve"
  if (!raw?.type) {
    const xv = variables.find((v) => v.name === x_variable)
    if (xv) {
      const span = xv.max - xv.min
      const looksDiscrete = span <= 40 && Math.abs(xv.min - Math.round(xv.min)) < 1e-6
      if (looksDiscrete && span >= 2) type = "histogram"
    }
  }

  const bins = Math.max(4, Math.min(40, Number(raw?.bins) || 12))
  return { type, x_variable, y_output, bins }
}

export interface SimulationSeriesPoint {
  x: number
  y: number
}

/** 按 chart 配置采样曲线或直方图数据点 */
export function buildSimulationSeries(
  scene: Pick<ClassroomSimulationScene, "variables" | "derived_outputs" | "chart">,
  values: Record<string, number>,
  chart?: ClassroomSimulationChart | null
): SimulationSeriesPoint[] {
  const resolved = chart || resolveSimulationChart(scene)
  if (!resolved) return []
  const xVar = (scene.variables || []).find((v) => v.name === resolved.x_variable)
  const yOut = (scene.derived_outputs || []).find((d) => d.name === resolved.y_output)
  if (!xVar || !yOut) return []

  const points: SimulationSeriesPoint[] = []
  if (resolved.type === "histogram") {
    const span = xVar.max - xVar.min
    const useIntegers = span <= 40 && Math.abs(xVar.min - Math.round(xVar.min)) < 1e-6
    if (useIntegers) {
      const start = Math.ceil(xVar.min)
      const end = Math.floor(xVar.max)
      for (let x = start; x <= end; x += 1) {
        const y = evalSafeExpression(yOut.expression, { ...values, [xVar.name]: x })
        points.push({ x, y: y ?? 0 })
      }
    } else {
      const bins = resolved.bins || 12
      for (let i = 0; i < bins; i++) {
        const x = xVar.min + ((i + 0.5) / bins) * span
        const y = evalSafeExpression(yOut.expression, { ...values, [xVar.name]: x })
        points.push({ x, y: y ?? 0 })
      }
    }
    return points
  }

  const steps = 48
  for (let i = 0; i <= steps; i++) {
    const x = xVar.min + ((xVar.max - xVar.min) * i) / steps
    const y = evalSafeExpression(yOut.expression, { ...values, [xVar.name]: x })
    points.push({ x, y: y ?? 0 })
  }
  return points
}

export interface ClassroomSession {
  id: string
  source_type: ClassroomSourceType
  source_scope_key: string
  title: string
  subject?: string | null
  status: ClassroomStatus
  error_message?: string | null
  outline?: ClassroomOutline | null
  scenes?: ClassroomScene[] | null
  course_id?: string | null
  node_id?: string | null
  created_at?: string | null
  updated_at?: string | null
}

export interface CreateClassroomSessionPayload {
  source_type: ClassroomSourceType
  title: string
  subject?: string
  description?: string
  chapter_title?: string
  study_suggestion?: string
  key_points?: string[]
  markmap_markdown?: string | null
  concept_map?: unknown
  textbook_excerpt?: string
  article_content?: string
  task_id?: string
  concept_scope_key?: string
  course_id?: string
  node_id?: string
  force_new?: boolean
}

export interface CourseClassroomList {
  course_id: string
  sessions: ClassroomSession[]
  generation?: {
    status?: string
    total?: number
    done?: number
    failed?: number
  } | null
}

export async function createClassroomSession(
  payload: CreateClassroomSessionPayload
): Promise<ClassroomSession> {
  const { data } = await api.post<ClassroomSession>("/api/interactive-classroom/sessions", payload)
  return data
}

export async function getClassroomSession(sessionId: string): Promise<ClassroomSession> {
  const { data } = await api.get<ClassroomSession>(`/api/interactive-classroom/sessions/${sessionId}`)
  return data
}

export async function getCourseNodeClassroom(
  courseId: string,
  nodeId: string
): Promise<ClassroomSession> {
  const { data } = await api.get<ClassroomSession>(
    `/api/interactive-classroom/by-course/${courseId}/node/${encodeURIComponent(nodeId)}`
  )
  return data
}

export async function listCourseClassrooms(courseId: string): Promise<CourseClassroomList> {
  const { data } = await api.get<CourseClassroomList>(
    `/api/interactive-classroom/by-course/${courseId}`
  )
  return data
}

export async function generateClassroomSession(sessionId: string): Promise<ClassroomSession> {
  const { data } = await api.post<ClassroomSession>(
    `/api/interactive-classroom/sessions/${sessionId}/generate`,
    {},
    { timeout: 180000 }
  )
  return data
}

export async function regenerateClassroomSession(sessionId: string): Promise<ClassroomSession> {
  const { data } = await api.post<ClassroomSession>(
    `/api/interactive-classroom/sessions/${sessionId}/regenerate`,
    {},
    { timeout: 180000 }
  )
  return data
}

/** 教师专属：下载互动课堂 PPTX（学生调用会 403） */
export async function exportClassroomPptx(sessionId: string): Promise<void> {
  try {
    const { data, headers } = await api.get<Blob>(
      `/api/interactive-classroom/sessions/${sessionId}/export-pptx`,
      { responseType: "blob", timeout: 60000 }
    )
    await downloadBlobResponse(data, headers, "classroom.pptx")
  } catch (err) {
    throw await rethrowBlobApiError(err)
  }
}

/** 教师专属：下载互动课堂 ZIP（可再导入） */
export async function exportClassroomZip(sessionId: string): Promise<void> {
  try {
    const { data, headers } = await api.get<Blob>(
      `/api/interactive-classroom/sessions/${sessionId}/export-zip`,
      { responseType: "blob", timeout: 60000 }
    )
    await downloadBlobResponse(data, headers, "classroom.stuai-classroom.zip")
  } catch (err) {
    throw await rethrowBlobApiError(err)
  }
}

/** 教师专属：将 ZIP 回灌到指定课堂会话 */
export async function importClassroomZip(
  sessionId: string,
  file: File
): Promise<ClassroomSession> {
  const form = new FormData()
  form.append("file", file)
  const { data } = await api.post<ClassroomSession>(
    `/api/interactive-classroom/sessions/${sessionId}/import-zip`,
    form,
    {
      timeout: 60000,
      headers: { "Content-Type": "multipart/form-data" },
    }
  )
  return data
}

async function downloadBlobResponse(
  data: Blob,
  headers: Record<string, unknown>,
  fallbackName: string
) {
  let filename = fallbackName
  const disposition = String(headers["content-disposition"] || "")
  const utf8 = /filename\*=UTF-8''([^;]+)/i.exec(disposition)
  const plain = /filename=\"?([^\";]+)\"?/i.exec(disposition)
  if (utf8?.[1]) {
    try {
      filename = decodeURIComponent(utf8[1])
    } catch {
      filename = utf8[1]
    }
  } else if (plain?.[1]) {
    filename = plain[1]
  }
  const url = URL.createObjectURL(data)
  const a = document.createElement("a")
  a.href = url
  a.download = filename
  document.body.appendChild(a)
  a.click()
  a.remove()
  URL.revokeObjectURL(url)
}

async function rethrowBlobApiError(err: unknown): Promise<never> {
  if (axios.isAxiosError(err) && err.response?.data instanceof Blob) {
    try {
      const text = await err.response.data.text()
      const parsed = JSON.parse(text) as { detail?: unknown }
      const detail = parsed.detail
      if (typeof detail === "string" && detail.trim()) {
        throw new Error(detail)
      }
      if (detail && typeof detail === "object" && "message" in detail) {
        const msg = (detail as { message?: unknown }).message
        if (typeof msg === "string" && msg.trim()) throw new Error(msg)
      }
    } catch (inner) {
      if (inner instanceof Error && inner.message && !(inner instanceof SyntaxError)) {
        throw inner
      }
    }
  }
  throw err
}

export async function generateCourseNodeClassroom(
  courseId: string,
  nodeId: string,
  force = false
): Promise<ClassroomSession> {
  const { data } = await api.post<ClassroomSession>(
    `/api/interactive-classroom/by-course/${courseId}/node/${encodeURIComponent(nodeId)}/generate`,
    {},
    { params: { force }, timeout: 180000 }
  )
  return data
}

export async function generateCourseInteractiveClassrooms(
  courseId: string,
  options: { force?: boolean; nodeIds?: string[]; existingOnly?: boolean } = {}
): Promise<{
  accepted: boolean
  already_ready?: boolean
  course_id: string
  message?: string
  stats: {
    total: number
    done: number
    failed: number
    queued?: number
    skipped?: number
    pending?: number
    generating?: number
  }
  generation?: {
    status?: string
    total?: number
    done?: number
    failed?: number
    pending?: number
    generating?: number
    error_hint?: string | null
    failure_samples?: string[]
  } | null
}> {
  const { force = false, nodeIds, existingOnly = true } = options
  const body =
    nodeIds !== undefined
      ? { node_ids: nodeIds }
      : { existing_only: existingOnly }
  const { data } = await api.post(
    `/api/courses/${courseId}/interactive-classrooms/generate`,
    body,
    { params: { force }, timeout: 120000 }
  )
  return data
}

export async function cancelCourseInteractiveClassrooms(
  courseId: string,
  prunePending = true
): Promise<{
  accepted: boolean
  was_running: boolean
  pruned: number
  message: string
  generation?: {
    status?: string
    total?: number
    done?: number
    failed?: number
  } | null
}> {
  const { data } = await api.post(
    `/api/courses/${courseId}/interactive-classrooms/cancel`,
    {},
    { params: { prune_pending: prunePending } }
  )
  return data
}

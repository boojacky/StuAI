import { useCallback, useEffect, useMemo, useState } from "react"
import { useNavigate, useParams } from "react-router-dom"
import {
  ArrowLeft,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Download,
  FolderArchive,
  GitBranch,
  Loader2,
  Pause,
  Play,
  Presentation,
  RefreshCw,
  RotateCcw,
  SkipForward,
  SlidersHorizontal,
  Sparkles,
  Upload,
} from "lucide-react"

import { getApiErrorMessage } from "@/lib/api"
import {
  arraysEqualAsSet,
  buildSimulationSeries,
  evalSafeExpression,
  exportClassroomPptx,
  exportClassroomZip,
  generateClassroomSession,
  getClassroomSession,
  gradeClassroomQuiz,
  importClassroomZip,
  regenerateClassroomSession,
  resolveSimulationChart,
  type ClassroomDiagramScene,
  type ClassroomQuizQuestion,
  type ClassroomQuizScene,
  type ClassroomScene,
  type ClassroomSession,
  type ClassroomSimulationScene,
} from "@/lib/interactiveClassroom"
import { navigateBack } from "@/lib/navigateBack"
import { MarkdownWithMathLive } from "@/components/ui/MarkdownWithMathLive"
import { useAuthStore } from "@/stores/auth"

function isSlide(scene: ClassroomScene): scene is Extract<ClassroomScene, { type: "slide" }> {
  return scene.type === "slide"
}

function isQuiz(scene: ClassroomScene): scene is ClassroomQuizScene {
  return scene.type === "quiz"
}

function isDiagram(scene: ClassroomScene): scene is ClassroomDiagramScene {
  return scene.type === "diagram"
}

function isSimulation(scene: ClassroomScene): scene is ClassroomSimulationScene {
  return scene.type === "simulation"
}

function sceneTypeLabel(scene: ClassroomScene): string {
  switch (scene.type) {
    case "quiz":
      return "随堂测"
    case "diagram":
      return "概念图"
    case "simulation":
      return "模拟实验"
    default:
      return "讲解页"
  }
}

function SceneTypeIcon({ type }: { type: ClassroomScene["type"] }) {
  if (type === "quiz") return <CheckCircle2 className="h-3.5 w-3.5" />
  if (type === "diagram") return <GitBranch className="h-3.5 w-3.5" />
  if (type === "simulation") return <SlidersHorizontal className="h-3.5 w-3.5" />
  return <Presentation className="h-3.5 w-3.5" />
}

function Formula({ content, className }: { content: string; className?: string }) {
  return (
    <div className={className}>
      <MarkdownWithMathLive content={content} />
    </div>
  )
}

function DiagramBlock({ scene }: { scene: ClassroomDiagramScene }) {
  const nodes = scene.nodes || []
  const edges = scene.edges || []
  const order = scene.reveal_order?.length ? scene.reveal_order : nodes.map((n) => n.id)
  const [step, setStep] = useState(0)
  const [activeId, setActiveId] = useState<string | null>(null)

  const visibleIds = useMemo(() => new Set(order.slice(0, Math.max(1, step + 1))), [order, step])
  const visibleNodes = nodes.filter((n) => visibleIds.has(n.id))
  const visibleEdges = edges.filter((e) => visibleIds.has(e.from) && visibleIds.has(e.to))

  const cols = Math.min(3, Math.max(1, Math.ceil(Math.sqrt(Math.max(visibleNodes.length, 1)))))
  const cellW = 150
  const cellH = 78
  const pad = 28
  const positions = new Map<string, { x: number; y: number }>()

  if (scene.layout === "hierarchy") {
    const children = new Map<string, string[]>()
    const indeg = new Map<string, number>()
    visibleNodes.forEach((n) => indeg.set(n.id, 0))
    visibleEdges.forEach((e) => {
      children.set(e.from, [...(children.get(e.from) || []), e.to])
      indeg.set(e.to, (indeg.get(e.to) || 0) + 1)
    })
    const roots = visibleNodes.filter((n) => (indeg.get(n.id) || 0) === 0).map((n) => n.id)
    const layers: string[][] = []
    let frontier = roots.length ? roots : visibleNodes.map((n) => n.id)
    const seen = new Set<string>()
    while (frontier.length) {
      layers.push(frontier)
      frontier.forEach((id) => seen.add(id))
      const next: string[] = []
      for (const id of frontier) {
        for (const c of children.get(id) || []) {
          if (!seen.has(c) && !next.includes(c)) next.push(c)
        }
      }
      frontier = next
      if (layers.length > 8) break
    }
    layers.forEach((layer, row) => {
      layer.forEach((id, col) => {
        const count = Math.max(layer.length, 1)
        positions.set(id, {
          x: pad + ((col + 0.5) * (cols * cellW)) / count,
          y: pad + row * cellH + cellH / 2,
        })
      })
    })
  } else {
    visibleNodes.forEach((node, idx) => {
      const col = idx % cols
      const row = Math.floor(idx / cols)
      positions.set(node.id, {
        x: pad + col * cellW + cellW / 2,
        y: pad + row * cellH + cellH / 2,
      })
    })
  }

  const rows =
    scene.layout === "hierarchy"
      ? Math.max(1, Math.ceil(visibleNodes.length / Math.max(cols, 1)))
      : Math.ceil(visibleNodes.length / cols) || 1
  const width = pad * 2 + cols * cellW
  const height = pad * 2 + rows * cellH
  const active = nodes.find((n) => n.id === activeId)

  return (
    <div className="space-y-4">
      {scene.description ? <p className="text-sm leading-7 text-slate-600">{scene.description}</p> : null}
      <div className="overflow-x-auto rounded-2xl border border-slate-200 bg-slate-50/80 p-4">
        <svg
          viewBox={`0 0 ${width} ${height}`}
          className="mx-auto min-w-[280px] max-w-full"
          role="img"
          aria-label={scene.title}
        >
          <defs>
            <marker id="arrowhead" markerWidth="8" markerHeight="8" refX="6" refY="3" orient="auto">
              <polygon points="0 0, 8 3, 0 6" fill="#0d9488" />
            </marker>
          </defs>
          {visibleEdges.map((edge, idx) => {
            const from = positions.get(edge.from)
            const to = positions.get(edge.to)
            if (!from || !to) return null
            const dx = to.x - from.x
            const dy = to.y - from.y
            const len = Math.hypot(dx, dy) || 1
            const shrink = 28
            const x1 = from.x + (dx / len) * shrink
            const y1 = from.y + (dy / len) * shrink
            const x2 = to.x - (dx / len) * shrink
            const y2 = to.y - (dy / len) * shrink
            return (
              <g key={`${edge.from}-${edge.to}-${idx}`}>
                <line
                  x1={x1}
                  y1={y1}
                  x2={x2}
                  y2={y2}
                  stroke="#0d9488"
                  strokeWidth="2"
                  markerEnd="url(#arrowhead)"
                />
                {edge.label ? (
                  <text
                    x={(x1 + x2) / 2}
                    y={(y1 + y2) / 2 - 6}
                    textAnchor="middle"
                    className="fill-slate-500 text-[10px]"
                  >
                    {edge.label}
                  </text>
                ) : null}
              </g>
            )
          })}
          {visibleNodes.map((node) => {
            const pos = positions.get(node.id)
            if (!pos) return null
            const selected = activeId === node.id
            return (
              <g
                key={node.id}
                className="cursor-pointer"
                onClick={() => setActiveId(node.id)}
              >
                <rect
                  x={pos.x - 58}
                  y={pos.y - 22}
                  width="116"
                  height="44"
                  rx="10"
                  fill={selected ? "#ccfbf1" : "#ffffff"}
                  stroke={selected ? "#0f766e" : "#14b8a6"}
                  strokeWidth="2"
                />
                <text
                  x={pos.x}
                  y={pos.y + 4}
                  textAnchor="middle"
                  className="fill-slate-800 text-[11px] font-semibold"
                >
                  {node.label.length > 10 ? `${node.label.slice(0, 9)}…` : node.label}
                </text>
              </g>
            )
          })}
        </svg>
      </div>
      {active ? (
        <div className="rounded-2xl border border-teal-100 bg-teal-50/70 px-4 py-3 text-sm text-teal-950">
          <p className="font-semibold">{active.label}</p>
          <p className="mt-1 leading-6 text-teal-900/90">{active.details || "点击其它节点查看说明"}</p>
        </div>
      ) : null}
      <div className="flex flex-wrap items-center gap-2">
        <button
          type="button"
          disabled={step <= 0}
          onClick={() => setStep((s) => Math.max(0, s - 1))}
          className="inline-flex h-9 items-center rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 disabled:opacity-40"
        >
          上一步
        </button>
        <button
          type="button"
          disabled={step >= order.length - 1}
          onClick={() => setStep((s) => Math.min(order.length - 1, s + 1))}
          className="inline-flex h-9 items-center rounded-xl bg-teal-600 px-3 text-xs font-semibold text-white disabled:opacity-40"
        >
          揭示下一步
        </button>
        <span className="text-xs text-slate-500">
          已显示 {Math.min(step + 1, order.length)}/{order.length} 个节点
        </span>
      </div>
    </div>
  )
}

function SimulationChart({
  series,
  chartType,
  xValue,
  xLabel,
  yLabel,
}: {
  series: { x: number; y: number }[]
  chartType: "curve" | "histogram"
  xValue: number
  xLabel: string
  yLabel: string
}) {
  if (series.length < 2) return null

  const padL = 36
  const padR = 12
  const padT = 14
  const padB = 28
  const W = 360
  const H = 180
  const plotW = W - padL - padR
  const plotH = H - padT - padB

  const xs = series.map((p) => p.x)
  const ys = series.map((p) => p.y)
  const xMin = Math.min(...xs)
  const xMax = Math.max(...xs)
  const yMin = Math.min(0, ...ys)
  const yMax = Math.max(...ys, 1e-6)
  const xSpan = xMax - xMin || 1
  const ySpan = yMax - yMin || 1

  const sx = (x: number) => padL + ((x - xMin) / xSpan) * plotW
  const sy = (y: number) => padT + plotH - ((y - yMin) / ySpan) * plotH

  const yTicks = [yMin, (yMin + yMax) / 2, yMax]
  const xTicks = [xMin, (xMin + xMax) / 2, xMax]
  const markerX = Math.min(xMax, Math.max(xMin, xValue))

  return (
    <div className="rounded-2xl border border-slate-200 bg-white px-3 py-3">
      <div className="mb-1 flex items-center justify-between gap-2 px-1">
        <p className="text-xs font-semibold text-slate-500">
          {chartType === "histogram" ? "分布 / 柱状图" : "趋势曲线"}
        </p>
        <p className="truncate text-[11px] text-slate-400">
          {yLabel} · {xLabel}
        </p>
      </div>
      <svg viewBox={`0 0 ${W} ${H}`} className="h-44 w-full" role="img" aria-label={`${yLabel} 随 ${xLabel} 变化`}>
        {yTicks.map((t, i) => (
          <g key={`y-${i}`}>
            <line
              x1={padL}
              x2={W - padR}
              y1={sy(t)}
              y2={sy(t)}
              stroke="#e2e8f0"
              strokeWidth="1"
            />
            <text x={padL - 6} y={sy(t) + 3} textAnchor="end" className="fill-slate-400" fontSize="9">
              {Math.abs(t) >= 100 || Math.abs(t) < 0.01 ? t.toExponential(1) : t.toFixed(2)}
            </text>
          </g>
        ))}
        {xTicks.map((t, i) => (
          <text key={`x-${i}`} x={sx(t)} y={H - 8} textAnchor="middle" className="fill-slate-400" fontSize="9">
            {Math.abs(t) >= 100 ? t.toFixed(0) : t.toFixed(1)}
          </text>
        ))}
        <line x1={padL} y1={padT} x2={padL} y2={padT + plotH} stroke="#94a3b8" strokeWidth="1.2" />
        <line
          x1={padL}
          y1={padT + plotH}
          x2={W - padR}
          y2={padT + plotH}
          stroke="#94a3b8"
          strokeWidth="1.2"
        />

        {chartType === "histogram"
          ? series.map((p, i) => {
              const barW = Math.max(4, (plotW / series.length) * 0.72)
              const x = sx(p.x) - barW / 2
              const y0 = sy(0)
              const y1 = sy(p.y)
              const top = Math.min(y0, y1)
              const h = Math.abs(y0 - y1) || 1
              const active = Math.abs(p.x - markerX) <= xSpan / (series.length * 2)
              return (
                <rect
                  key={i}
                  x={x}
                  y={top}
                  width={barW}
                  height={h}
                  rx={2}
                  fill={active ? "#0f766e" : "#5eead4"}
                  opacity={active ? 1 : 0.75}
                />
              )
            })
          : (
            <polyline
              fill="none"
              stroke="#0d9488"
              strokeWidth="2.4"
              strokeLinejoin="round"
              strokeLinecap="round"
              points={series.map((p) => `${sx(p.x)},${sy(p.y)}`).join(" ")}
            />
          )}

        <line
          x1={sx(markerX)}
          x2={sx(markerX)}
          y1={padT}
          y2={padT + plotH}
          stroke="#f59e0b"
          strokeWidth="1.5"
          strokeDasharray="4 3"
        />
      </svg>
    </div>
  )
}

function SimulationBlock({ scene }: { scene: ClassroomSimulationScene }) {
  const variables = scene.variables || []
  const derived = scene.derived_outputs?.length
    ? scene.derived_outputs
    : [{ name: "y", label: "观察量", expression: variables[0]?.name || "0", unit: "" }]
  const defaults = Object.fromEntries(variables.map((v) => [v.name, v.default ?? v.min ?? 0]))
  const [values, setValues] = useState<Record<string, number>>(defaults)
  const [playing, setPlaying] = useState(false)
  const [speed, setSpeed] = useState<0.5 | 1 | 2>(1)

  const chart = useMemo(
    () => resolveSimulationChart({ ...scene, derived_outputs: derived }),
    [scene, derived]
  )
  const xVar = useMemo(
    () => (chart ? variables.find((v) => v.name === chart.x_variable) : null) || variables[0] || null,
    [chart, variables]
  )
  const yOut = useMemo(
    () => (chart ? derived.find((d) => d.name === chart.y_output) : null) || derived[0] || null,
    [chart, derived]
  )

  const outputs = useMemo(() => {
    return derived.map((d) => ({
      ...d,
      value: evalSafeExpression(d.expression, values),
    }))
  }, [derived, values])

  const series = useMemo(
    () => buildSimulationSeries({ ...scene, derived_outputs: derived }, values, chart),
    [scene, derived, values, chart]
  )

  useEffect(() => {
    if (!playing || !xVar) return
    const span = xVar.max - xVar.min
    if (span <= 0) {
      setPlaying(false)
      return
    }
    const durationMs = 8000 / speed
    const tickMs = 50
    const isHistogram = chart?.type === "histogram"
    const integerStep =
      isHistogram && span <= 40 && Math.abs(xVar.min - Math.round(xVar.min)) < 1e-6

    const id = window.setInterval(() => {
      setValues((prev) => {
        const cur = prev[xVar.name] ?? xVar.default
        if (integerStep) {
          const next = Math.min(xVar.max, Math.floor(cur) + 1)
          if (next >= xVar.max - 1e-9) {
            setPlaying(false)
            return { ...prev, [xVar.name]: xVar.max }
          }
          return { ...prev, [xVar.name]: next }
        }
        const delta = (span / durationMs) * tickMs
        const next = cur + delta
        if (next >= xVar.max) {
          setPlaying(false)
          return { ...prev, [xVar.name]: xVar.max }
        }
        return { ...prev, [xVar.name]: next }
      })
    }, integerStep ? Math.max(120, 400 / speed) : tickMs)

    return () => window.clearInterval(id)
  }, [playing, speed, xVar, chart?.type])

  const stepForward = () => {
    if (!xVar) return
    setPlaying(false)
    const span = xVar.max - xVar.min
    const integerStep = chart?.type === "histogram" && span <= 40
    setValues((prev) => {
      const cur = prev[xVar.name] ?? xVar.default
      if (integerStep) {
        return { ...prev, [xVar.name]: Math.min(xVar.max, Math.floor(cur) + 1) }
      }
      return { ...prev, [xVar.name]: Math.min(xVar.max, cur + span / 20) }
    })
  }

  const restartPlayback = () => {
    if (!xVar) return
    setValues((prev) => ({ ...prev, [xVar.name]: xVar.min }))
    setPlaying(true)
  }

  return (
    <div className="space-y-5">
      <div className="rounded-2xl border border-teal-100 bg-teal-50/60 px-4 py-3">
        <p className="text-sm font-semibold text-teal-900">{scene.concept}</p>
        {scene.grounded_key_point ? (
          <p className="mt-1 text-xs text-teal-700/90">
            配套知识点：{scene.grounded_key_point}
          </p>
        ) : null}
        {scene.description ? (
          <p className="mt-2 text-sm leading-7 text-teal-800/90">{scene.description}</p>
        ) : null}
      </div>
      {scene.formula_hint ? (
        <div className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-center">
          <Formula content={scene.formula_hint} />
        </div>
      ) : null}

      {(scene.presets || []).length > 0 ? (
        <div className="flex flex-wrap gap-2">
          {scene.presets!.map((preset) => (
            <button
              key={preset.name}
              type="button"
              onClick={() => {
                setPlaying(false)
                setValues((prev) => ({ ...prev, ...preset.values }))
              }}
              className="rounded-full border border-teal-200 bg-teal-50 px-3 py-1 text-xs font-semibold text-teal-800"
            >
              {preset.name}
            </button>
          ))}
          <button
            type="button"
            onClick={() => {
              setPlaying(false)
              setValues(defaults)
            }}
            className="inline-flex items-center gap-1 rounded-full border border-slate-200 bg-white px-3 py-1 text-xs font-semibold text-slate-600"
          >
            <RotateCcw className="h-3 w-3" />
            复位
          </button>
        </div>
      ) : (
        <button
          type="button"
          onClick={() => {
            setPlaying(false)
            setValues(defaults)
          }}
          className="inline-flex items-center gap-1 rounded-full border border-slate-200 bg-white px-3 py-1 text-xs font-semibold text-slate-600"
        >
          <RotateCcw className="h-3 w-3" />
          复位
        </button>
      )}

      {xVar ? (
        <div className="flex flex-wrap items-center gap-2 rounded-2xl border border-slate-200 bg-slate-50 px-3 py-2.5">
          <button
            type="button"
            onClick={() => {
              if (playing) {
                setPlaying(false)
                return
              }
              const cur = values[xVar.name] ?? xVar.default
              if (cur >= xVar.max - 1e-9) {
                restartPlayback()
              } else {
                setPlaying(true)
              }
            }}
            className="inline-flex items-center gap-1.5 rounded-lg bg-teal-700 px-3 py-1.5 text-xs font-semibold text-white hover:bg-teal-800"
          >
            {playing ? <Pause className="h-3.5 w-3.5" /> : <Play className="h-3.5 w-3.5" />}
            {playing ? "暂停" : "播放"}
          </button>
          <button
            type="button"
            onClick={stepForward}
            className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-100"
          >
            <SkipForward className="h-3.5 w-3.5" />
            单步
          </button>
          <div className="flex items-center gap-1 rounded-lg border border-slate-200 bg-white p-0.5">
            {([0.5, 1, 2] as const).map((s) => (
              <button
                key={s}
                type="button"
                onClick={() => setSpeed(s)}
                className={`rounded-md px-2 py-1 text-[11px] font-semibold ${
                  speed === s ? "bg-teal-100 text-teal-800" : "text-slate-500 hover:bg-slate-50"
                }`}
              >
                {s}×
              </button>
            ))}
          </div>
          <span className="ml-auto text-[11px] text-slate-500">
            沿「{xVar.label}」播放 · 当前{" "}
            <span className="font-semibold tabular-nums text-teal-700">
              {(values[xVar.name] ?? xVar.default).toFixed(2)}
              {xVar.unit ? ` ${xVar.unit}` : ""}
            </span>
          </span>
        </div>
      ) : null}

      {series.length > 1 && chart ? (
        <SimulationChart
          series={series}
          chartType={chart.type}
          xValue={xVar ? values[xVar.name] ?? xVar.default : 0}
          xLabel={xVar?.label || chart.x_variable}
          yLabel={yOut?.label || chart.y_output}
        />
      ) : null}

      {variables.length > 0 ? (
        <div className="space-y-4">
          {variables.map((v) => (
            <label key={v.name} className="block rounded-2xl border border-slate-200 bg-slate-50 px-4 py-4">
              <div className="mb-2 flex items-center justify-between text-sm font-semibold text-slate-800">
                <span>
                  {v.label}
                  {xVar?.name === v.name ? (
                    <span className="ml-2 text-[10px] font-medium text-amber-700">播放轴</span>
                  ) : null}
                </span>
                <span className="tabular-nums text-teal-700">
                  {(values[v.name] ?? v.default).toFixed(2)}
                  {v.unit ? ` ${v.unit}` : ""}
                </span>
              </div>
              <input
                type="range"
                min={v.min}
                max={v.max}
                step={(v.max - v.min) / 100 || 0.1}
                value={values[v.name] ?? v.default}
                onChange={(e) => {
                  setPlaying(false)
                  setValues((prev) => ({ ...prev, [v.name]: Number(e.target.value) }))
                }}
                className="w-full accent-teal-600"
              />
            </label>
          ))}
        </div>
      ) : (
        <p className="text-sm text-slate-500">本场景暂无可调参数。</p>
      )}

      <div className="grid gap-3 sm:grid-cols-2">
        {outputs.map((out) => (
          <div
            key={out.name}
            className="rounded-2xl border border-emerald-100 bg-emerald-50/70 px-4 py-4"
          >
            <p className="text-xs font-semibold uppercase tracking-wider text-emerald-700">
              {out.label}
            </p>
            <p className="mt-1 text-2xl font-bold tabular-nums text-emerald-950">
              {out.value == null ? "—" : out.value.toFixed(3)}
              {out.unit ? (
                <span className="ml-1 text-sm font-medium text-emerald-700">{out.unit}</span>
              ) : null}
            </p>
          </div>
        ))}
      </div>

      {scene.observation_prompt ? (
        <div className="rounded-2xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm leading-7 text-amber-900">
          <p className="mb-1 text-xs font-semibold uppercase tracking-wider text-amber-700">观察任务</p>
          {scene.observation_prompt}
        </div>
      ) : null}
    </div>
  )
}

function QuizBlock({
  question,
  selected,
  revealed,
  isCorrect,
  onToggle,
}: {
  question: ClassroomQuizQuestion
  selected: string[]
  revealed: boolean
  isCorrect?: boolean
  onToggle: (label: string) => void
}) {
  const correct = new Set(question.answer || [])
  return (
    <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm">
      <div className="flex flex-wrap items-start justify-between gap-2">
        <div className="min-w-0 flex-1 text-sm font-semibold leading-7 text-slate-900">
          <Formula content={question.question} />
        </div>
        <div className="flex items-center gap-2">
          {question.type === "multiple" ? (
            <span className="rounded-full bg-sky-50 px-2 py-0.5 text-[11px] font-semibold text-sky-700">
              多选
            </span>
          ) : null}
          {revealed ? (
            <span
              className={`rounded-full px-2 py-0.5 text-[11px] font-semibold ${
                isCorrect ? "bg-emerald-50 text-emerald-700" : "bg-rose-50 text-rose-700"
              }`}
            >
              {isCorrect ? "正确" : "再想想"}
            </span>
          ) : null}
        </div>
      </div>
      <div className="mt-4 space-y-2">
        {question.options.map((opt) => {
          const isSelected = selected.includes(opt.label)
          const isAns = correct.has(opt.label)
          let className =
            "w-full rounded-xl border px-4 py-3 text-left text-sm transition-colors "
          if (!revealed) {
            className += isSelected
              ? "border-teal-400 bg-teal-50 text-teal-900"
              : "border-slate-200 bg-slate-50 hover:border-teal-200"
          } else if (isAns) {
            className += "border-emerald-400 bg-emerald-50 text-emerald-900"
          } else if (isSelected) {
            className += "border-rose-300 bg-rose-50 text-rose-900"
          } else {
            className += "border-slate-200 bg-slate-50 text-slate-500"
          }
          return (
            <button
              key={`${question.id}-${opt.label}`}
              type="button"
              disabled={revealed}
              onClick={() => onToggle(opt.label)}
              className={className}
            >
              <span className="mr-2 font-bold">{opt.label}.</span>
              <span className="inline-block align-middle">
                <Formula content={opt.text} />
              </span>
            </button>
          )
        })}
      </div>
      {revealed && question.analysis ? (
        <div className="mt-4 rounded-xl bg-slate-50 px-4 py-3 text-sm leading-6 text-slate-600">
          <p className="mb-1 text-xs font-semibold uppercase tracking-wider text-slate-400">解析</p>
          <Formula content={question.analysis} />
        </div>
      ) : null}
    </div>
  )
}

export default function InteractiveClassroom() {
  const { sessionId = "" } = useParams()
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const isTeacherAccount = profile?.role === "teacher" || profile?.role === "admin"
  const [session, setSession] = useState<ClassroomSession | null>(null)
  const [loading, setLoading] = useState(true)
  const [generating, setGenerating] = useState(false)
  const [exporting, setExporting] = useState<"pptx" | "zip" | null>(null)
  const [importing, setImporting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [sceneIndex, setSceneIndex] = useState(0)
  const [answers, setAnswers] = useState<Record<string, string[]>>({})
  const [quizSubmitted, setQuizSubmitted] = useState(false)
  const [notesOpen, setNotesOpen] = useState(true)

  const scenes = useMemo(() => session?.scenes || [], [session])
  const current = scenes[sceneIndex] || null
  const isCourseClassroom = session?.source_type === "course_concept"
  const canManageGeneration = isTeacherAccount || !isCourseClassroom
  // 导出/导入仅教师：课程课堂与概念课堂都对学生隐藏
  const canExportClassroom =
    isTeacherAccount && session?.status === "ready" && Boolean(session.scenes?.length)
  const canImportClassroom = isTeacherAccount && Boolean(sessionId) && session?.status !== "generating"

  const quizGrade = useMemo(() => {
    if (!current || !isQuiz(current) || !quizSubmitted) return null
    return gradeClassroomQuiz(current.questions, answers)
  }, [answers, current, quizSubmitted])

  const load = useCallback(async () => {
    if (!sessionId) return
    setLoading(true)
    setError(null)
    try {
      let data = await getClassroomSession(sessionId)
      // 只在 pending 且尚无场景时自动生成一次；failed 不自动重试，避免烧额度
      const needsGenerate = data.status === "pending" && !data.scenes?.length
      if (needsGenerate && (data.source_type !== "course_concept" || isTeacherAccount)) {
        setGenerating(true)
        data = await generateClassroomSession(sessionId)
      } else if ((data.status === "pending" || data.status === "failed" || !data.scenes?.length) && data.source_type === "course_concept" && !isTeacherAccount) {
        setError(data.error_message || "互动课堂尚未就绪，请等待教师端完成生成")
        setSession(data)
        return
      } else if (data.status === "failed") {
        setError(data.error_message || "课堂生成失败，请点击「重生成」重试（会消耗额度）")
        setSession(data)
        return
      }
      setSession(data)
      setSceneIndex(0)
      setAnswers({})
      setQuizSubmitted(false)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setLoading(false)
      setGenerating(false)
    }
  }, [isTeacherAccount, sessionId])

  useEffect(() => {
    void load()
  }, [load])

  useEffect(() => {
    setQuizSubmitted(false)
  }, [sceneIndex])

  const handleRegenerate = async () => {
    if (!sessionId || generating || !canManageGeneration) return
    setGenerating(true)
    setError(null)
    try {
      const data = await regenerateClassroomSession(sessionId)
      setSession(data)
      setSceneIndex(0)
      setAnswers({})
      setQuizSubmitted(false)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setGenerating(false)
    }
  }

  const handleExportPptx = async () => {
    if (!sessionId || exporting || !canExportClassroom) return
    setExporting("pptx")
    setError(null)
    try {
      await exportClassroomPptx(sessionId)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setExporting(null)
    }
  }

  const handleExportZip = async () => {
    if (!sessionId || exporting || !canExportClassroom) return
    setExporting("zip")
    setError(null)
    try {
      await exportClassroomZip(sessionId)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setExporting(null)
    }
  }

  const handleImportZip = async (file: File | null) => {
    if (!sessionId || !file || importing || !canImportClassroom) return
    setImporting(true)
    setError(null)
    try {
      const data = await importClassroomZip(sessionId, file)
      setSession(data)
      setSceneIndex(0)
      setAnswers({})
      setQuizSubmitted(false)
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setImporting(false)
    }
  }

  const toggleAnswer = (question: ClassroomQuizQuestion, label: string) => {
    if (quizSubmitted) return
    setAnswers((prev) => {
      const currentAnswers = prev[question.id] || []
      if (question.type === "single") {
        return { ...prev, [question.id]: [label] }
      }
      const next = currentAnswers.includes(label)
        ? currentAnswers.filter((x) => x !== label)
        : [...currentAnswers, label]
      return { ...prev, [question.id]: next }
    })
  }

  const submitQuiz = (scene: ClassroomQuizScene) => {
    const unanswered = scene.questions.filter((q) => !(answers[q.id] || []).length)
    if (unanswered.length) {
      setError(`还有 ${unanswered.length} 题未作答`)
      return
    }
    setError(null)
    setQuizSubmitted(true)
  }

  return (
    <div className="min-h-screen bg-[linear-gradient(160deg,#f8fafc_0%,#ecfeff_42%,#f8fafc_100%)] text-slate-900">
      <header className="sticky top-0 z-20 border-b border-slate-200/80 bg-white/85 backdrop-blur">
        <div className="mx-auto flex h-14 max-w-5xl items-center justify-between gap-3 px-4">
          <button
            type="button"
            onClick={() => navigateBack(navigate, "/app/interactive-learning")}
            className="inline-flex items-center gap-1.5 rounded-lg px-2 py-1.5 text-sm text-slate-600 hover:bg-slate-100"
          >
            <ArrowLeft className="h-4 w-4" />
            返回
          </button>
          <div className="min-w-0 flex-1 text-center">
            <p className="truncate text-sm font-semibold">{session?.title || "AI 互动课堂"}</p>
            <p className="text-[11px] text-slate-500">
              {session?.subject || "学习课堂"} · 多场景互动
            </p>
          </div>
          <div className="flex shrink-0 items-center gap-1">
            {canExportClassroom ? (
              <>
                <button
                  type="button"
                  onClick={() => void handleExportPptx()}
                  disabled={Boolean(exporting) || importing || generating || loading}
                  title="导出 PPTX（仅教师）"
                  className="inline-flex items-center gap-1.5 rounded-lg px-2 py-1.5 text-sm text-slate-600 hover:bg-slate-100 disabled:opacity-50"
                >
                  <Download className={`h-4 w-4 ${exporting === "pptx" ? "animate-pulse" : ""}`} />
                  PPT
                </button>
                <button
                  type="button"
                  onClick={() => void handleExportZip()}
                  disabled={Boolean(exporting) || importing || generating || loading}
                  title="导出课堂 ZIP（可再导入，仅教师）"
                  className="inline-flex items-center gap-1.5 rounded-lg px-2 py-1.5 text-sm text-slate-600 hover:bg-slate-100 disabled:opacity-50"
                >
                  <FolderArchive className={`h-4 w-4 ${exporting === "zip" ? "animate-pulse" : ""}`} />
                  ZIP
                </button>
              </>
            ) : null}
            {canImportClassroom ? (
              <label
                title="导入课堂 ZIP（覆盖当前场景，不调 AI）"
                className={`inline-flex cursor-pointer items-center gap-1.5 rounded-lg px-2 py-1.5 text-sm text-slate-600 hover:bg-slate-100 ${
                  importing || Boolean(exporting) || generating || loading ? "pointer-events-none opacity-50" : ""
                }`}
              >
                <Upload className={`h-4 w-4 ${importing ? "animate-pulse" : ""}`} />
                导入
                <input
                  type="file"
                  accept=".zip,.stuai-classroom.zip,application/zip"
                  className="hidden"
                  disabled={importing || Boolean(exporting) || generating || loading}
                  onChange={(e) => {
                    const file = e.target.files?.[0] || null
                    e.target.value = ""
                    void handleImportZip(file)
                  }}
                />
              </label>
            ) : null}
            {canManageGeneration ? (
              <button
                type="button"
                onClick={() => void handleRegenerate()}
                disabled={generating || loading || importing}
                className="inline-flex items-center gap-1.5 rounded-lg px-2 py-1.5 text-sm text-slate-600 hover:bg-slate-100 disabled:opacity-50"
              >
                <RefreshCw className={`h-4 w-4 ${generating ? "animate-spin" : ""}`} />
                重生成
              </button>
            ) : !canExportClassroom && !canImportClassroom ? (
              <span className="w-8" />
            ) : null}
          </div>
        </div>
      </header>

      <main className="mx-auto max-w-5xl px-4 py-6">
        {(loading || generating) && (
          <div className="flex min-h-[50vh] flex-col items-center justify-center gap-4 rounded-3xl border border-teal-100 bg-white/80 p-10 shadow-sm">
            <Loader2 className="h-10 w-10 animate-spin text-teal-600" />
            <div className="text-center">
              <p className="text-lg font-semibold text-slate-900">
                {generating ? "正在生成互动课堂…" : "加载课堂中…"}
              </p>
              <p className="mt-2 text-sm text-slate-500">
                先生成大纲，再填充讲解页、概念图、模拟与随堂测，通常需要几十秒。
              </p>
            </div>
          </div>
        )}

        {!loading && !generating && error && !session && (
          <div className="rounded-3xl border border-rose-200 bg-rose-50 p-8 text-center">
            <p className="text-base font-semibold text-rose-800">课堂加载失败</p>
            <p className="mt-2 text-sm text-rose-700">{error}</p>
            <button
              type="button"
              onClick={() => void load()}
              className="mt-5 inline-flex h-10 items-center gap-2 rounded-xl bg-rose-700 px-4 text-sm font-semibold text-white"
            >
              <RefreshCw className="h-4 w-4" />
              重试
            </button>
          </div>
        )}

        {!loading && !generating && error && session && !current && (
          <div className="rounded-3xl border border-amber-200 bg-amber-50 p-8 text-center">
            <p className="text-base font-semibold text-amber-900">课堂暂不可用</p>
            <p className="mt-2 text-sm text-amber-800">{error}</p>
            {canManageGeneration ? (
              <button
                type="button"
                onClick={() => void handleRegenerate()}
                disabled={generating}
                className="mt-5 inline-flex h-10 items-center gap-2 rounded-xl bg-amber-700 px-4 text-sm font-semibold text-white disabled:opacity-50"
              >
                <RefreshCw className="h-4 w-4" />
                重新生成（消耗额度）
              </button>
            ) : (
              <p className="mt-3 text-sm text-amber-800">请联系教师在课程端生成后再学习</p>
            )}
          </div>
        )}

        {!loading && !generating && session && current && (
          <div className="space-y-5">
            {error ? (
              <div className="rounded-2xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">
                {error}
              </div>
            ) : null}
            <div className="flex flex-wrap items-center gap-2">
              {scenes.map((scene, idx) => (
                <button
                  key={scene.id}
                  type="button"
                  onClick={() => setSceneIndex(idx)}
                  className={`inline-flex items-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-semibold transition-colors ${
                    idx === sceneIndex
                      ? "bg-teal-600 text-white"
                      : "bg-white text-slate-600 ring-1 ring-slate-200 hover:bg-slate-50"
                  }`}
                >
                  <SceneTypeIcon type={scene.type} />
                  {idx + 1}. {scene.title}
                </button>
              ))}
            </div>

            <section className="overflow-hidden rounded-3xl border border-slate-200 bg-white shadow-[0_24px_80px_-48px_rgba(15,23,42,0.45)]">
              <div className="border-b border-slate-100 bg-[linear-gradient(120deg,#f0fdfa,#ffffff_55%,#f8fafc)] px-6 py-5">
                <div className="flex items-center gap-2 text-xs font-semibold uppercase tracking-[0.18em] text-teal-700">
                  <Sparkles className="h-3.5 w-3.5" />
                  {sceneTypeLabel(current)} · {sceneIndex + 1}/{scenes.length}
                </div>
                <h1 className="mt-2 text-2xl font-bold tracking-tight text-slate-900">{current.title}</h1>
              </div>

              <div className="space-y-5 px-6 py-6">
                {isSlide(current) && (
                  <>
                    <ul className="space-y-3">
                      {current.bullets.map((bullet) => (
                        <li
                          key={bullet}
                          className="flex gap-3 rounded-2xl bg-slate-50 px-4 py-3 text-base leading-7 text-slate-800"
                        >
                          <span className="mt-2 h-2 w-2 shrink-0 rounded-full bg-teal-500" />
                          <div className="min-w-0 flex-1">
                            <Formula content={bullet} />
                          </div>
                        </li>
                      ))}
                    </ul>
                    {current.key_formula ? (
                      <div className="rounded-2xl border border-teal-100 bg-teal-50/70 px-4 py-3 text-center text-lg">
                        <Formula content={current.key_formula} />
                      </div>
                    ) : null}
                    {current.speaker_notes ? (
                      <div className="rounded-2xl border border-slate-200 bg-slate-50/80">
                        <button
                          type="button"
                          onClick={() => setNotesOpen((v) => !v)}
                          className="flex w-full items-center justify-between px-4 py-3 text-left text-sm font-semibold text-slate-700"
                        >
                          教师口播稿
                          <span className="text-xs font-medium text-slate-400">
                            {notesOpen ? "收起" : "展开"}
                          </span>
                        </button>
                        {notesOpen ? (
                          <div className="border-t border-slate-200 px-4 py-3 text-sm leading-7 text-slate-600">
                            <Formula content={current.speaker_notes} />
                          </div>
                        ) : null}
                      </div>
                    ) : null}
                  </>
                )}

                {isDiagram(current) && <DiagramBlock key={current.id} scene={current} />}

                {isSimulation(current) && <SimulationBlock key={current.id} scene={current} />}

                {isQuiz(current) && (
                  <div className="space-y-4">
                    {quizGrade ? (
                      <div className="rounded-2xl border border-teal-100 bg-teal-50 px-4 py-3 text-sm text-teal-950">
                        得分{" "}
                        <span className="text-lg font-bold">
                          {quizGrade.score}/{quizGrade.maxScore}
                        </span>
                        ，答对 {quizGrade.correctCount}/{current.questions.length} 题
                      </div>
                    ) : null}
                    {current.questions.map((q) => (
                      <QuizBlock
                        key={q.id}
                        question={q}
                        selected={answers[q.id] || []}
                        revealed={quizSubmitted}
                        isCorrect={
                          quizSubmitted
                            ? arraysEqualAsSet(answers[q.id] || [], q.answer || [])
                            : undefined
                        }
                        onToggle={(label) => toggleAnswer(q, label)}
                      />
                    ))}
                    <div className="flex flex-wrap gap-2">
                      {!quizSubmitted ? (
                        <button
                          type="button"
                          onClick={() => submitQuiz(current)}
                          className="inline-flex h-11 items-center justify-center rounded-xl bg-teal-600 px-5 text-sm font-semibold text-white hover:bg-teal-500"
                        >
                          提交并查看解析
                        </button>
                      ) : (
                        <button
                          type="button"
                          onClick={() => {
                            setAnswers({})
                            setQuizSubmitted(false)
                            setError(null)
                          }}
                          className="inline-flex h-11 items-center justify-center gap-1.5 rounded-xl border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-700"
                        >
                          <RotateCcw className="h-4 w-4" />
                          重做
                        </button>
                      )}
                    </div>
                  </div>
                )}
              </div>
            </section>

            <div className="flex items-center justify-between gap-3">
              <button
                type="button"
                disabled={sceneIndex <= 0}
                onClick={() => setSceneIndex((i) => Math.max(0, i - 1))}
                className="inline-flex h-11 items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 disabled:opacity-40"
              >
                <ChevronLeft className="h-4 w-4" />
                上一页
              </button>
              <p className="text-xs text-slate-500">
                {session.outline?.scenes?.length
                  ? `大纲 ${session.outline.scenes.length} 场 · 已生成 ${scenes.length} 场`
                  : `共 ${scenes.length} 场`}
              </p>
              <button
                type="button"
                disabled={sceneIndex >= scenes.length - 1}
                onClick={() => setSceneIndex((i) => Math.min(scenes.length - 1, i + 1))}
                className="inline-flex h-11 items-center gap-1.5 rounded-xl bg-slate-900 px-4 text-sm font-semibold text-white disabled:opacity-40"
              >
                下一页
                <ChevronRight className="h-4 w-4" />
              </button>
            </div>
          </div>
        )}

        {!loading && !generating && !error && session && !current && (
          <div className="rounded-3xl border border-amber-200 bg-amber-50 p-8 text-center">
            <p className="font-semibold text-amber-900">课堂尚无可用场景</p>
            {canManageGeneration ? (
              <button
                type="button"
                onClick={() => void handleRegenerate()}
                className="mt-4 inline-flex h-10 items-center gap-2 rounded-xl bg-amber-700 px-4 text-sm font-semibold text-white"
              >
                <RefreshCw className="h-4 w-4" />
                重新生成
              </button>
            ) : (
              <p className="mt-3 text-sm text-amber-800">请等待教师完成生成后再学习</p>
            )}
          </div>
        )}
      </main>
    </div>
  )
}

/**
 * mathviz 精选实验目录（课标重合子集，非整仓）。
 * 打开路径：/mathviz{path}（由 nginx 挂载 mathviz 静态包）
 */

export type MathvizAudience = "primary" | "junior" | "senior" | "college"

export type MathvizExperiment = {
  id: string
  path: string
  title: string
  description: string
  /** 适合学段标签，用于过滤偏难实验 */
  ageRange: string
  audience: MathvizAudience[]
  /** 匹配章节标题 / 摘要 / 知识点 */
  keywords: string[]
}

/** 先精选课标友好实验；小学「可能性」只挂掷骰子，不挂概率分布 */
export const MATHVIZ_CURATED: MathvizExperiment[] = [
  {
    id: "fractions",
    path: "/fractions",
    title: "分数可视化",
    description: "饼图、条形图理解分数的比较与运算。",
    ageRange: "小学",
    audience: ["primary", "junior"],
    keywords: ["分数", "小数", "百分数", "约分", "通分"],
  },
  {
    id: "basic-arithmetic",
    path: "/basic-arithmetic",
    title: "加减乘除可视化",
    description: "用方块和数轴理解四则运算。",
    ageRange: "小学",
    audience: ["primary"],
    keywords: ["乘法", "除法", "加法", "减法", "四则", "运算", "小数乘", "小数除"],
  },
  {
    id: "geometry-shapes",
    path: "/geometry-shapes",
    title: "基础几何图形",
    description: "常见平面图形的面积与周长。",
    ageRange: "小学",
    audience: ["primary", "junior"],
    keywords: ["面积", "周长", "多边形", "三角形", "长方形", "正方形", "图形", "位置", "方向"],
  },
  {
    id: "sequences",
    path: "/sequences",
    title: "数列与规律",
    description: "找规律、数列通项的直观理解。",
    ageRange: "小学/初中",
    audience: ["primary", "junior"],
    keywords: ["植树", "数列", "规律", "等差", "通项", "数学广角"],
  },
  {
    id: "dice-probability",
    path: "/dice-probability",
    title: "掷骰子与可能性",
    description: "用掷骰模拟感受「可能、不可能、一定」。",
    ageRange: "小学",
    audience: ["primary", "junior"],
    keywords: ["可能性", "可能", "不可能", "一定", "机会", "随机事件", "骰子", "古典概率"],
  },
  {
    id: "linear-function",
    path: "/linear-function",
    title: "一次函数",
    description: "斜率、截距与直线图像。",
    ageRange: "初中",
    audience: ["junior", "senior"],
    keywords: ["一次函数", "直线", "斜率", "截距", "正比例"],
  },
  {
    id: "inequalities",
    path: "/inequalities",
    title: "不等式直观",
    description: "比较大小与不等式的数轴表示。",
    ageRange: "小学/初中",
    audience: ["primary", "junior"],
    keywords: ["方程", "简易方程", "解方程", "等式", "不等式", "未知数"],
  },
  {
    id: "quadratic-function",
    path: "/quadratic-function",
    title: "二次函数",
    description: "抛物线顶点、对称轴与根。",
    ageRange: "初中",
    audience: ["junior", "senior"],
    keywords: ["二次函数", "抛物线", "一元二次"],
  },
  {
    id: "pythagorean",
    path: "/pythagorean",
    title: "勾股定理",
    description: "直角三角形边长关系与几何直观。",
    ageRange: "初中",
    audience: ["junior", "senior"],
    keywords: ["勾股", "直角三角形", "毕达哥拉斯"],
  },
  {
    id: "similar-triangles",
    path: "/similar-triangles",
    title: "相似三角形",
    description: "相似比与对应边角关系。",
    ageRange: "初中",
    audience: ["junior", "senior"],
    keywords: ["相似", "比例", "对应边"],
  },
  {
    id: "probability",
    path: "/probability",
    title: "概率分布",
    description: "正态、二项等分布的形态与参数（偏中学/大学）。",
    ageRange: "高中/大学",
    audience: ["senior", "college"],
    keywords: ["概率分布", "正态分布", "二项分布", "泊松", "密度函数"],
  },
  {
    id: "trigonometry",
    path: "/trigonometry",
    title: "三角函数",
    description: "正弦、余弦与单位圆。",
    ageRange: "高中",
    audience: ["senior", "college"],
    keywords: ["三角", "正弦", "余弦", "正切", "单位圆"],
  },
  {
    id: "calculus",
    path: "/calculus",
    title: "微积分直观",
    description: "导数（切线）与积分（面积）的几何意义。",
    ageRange: "高中/大学",
    audience: ["senior", "college"],
    keywords: ["导数", "微分", "积分", "微积分", "极限"],
  },
  {
    id: "stats-basics",
    path: "/stats-basics",
    title: "统计初步",
    description: "均值、方差与数据分布直观。",
    ageRange: "初中/高中",
    audience: ["junior", "senior", "college"],
    keywords: ["统计", "平均", "方差", "数据", "图表"],
  },
]

export function mathvizExperimentUrl(path: string): string {
  const normalized = path.startsWith("/") ? path : `/${path}`
  // embed=1：宿主（StuAI 章节名片）只打开指定实验，隐藏 mathviz 侧栏目录
  // v=：避免 iframe 长期缓存旧包
  return `/mathviz${normalized}?embed=1&v=embed-2`
}

export function detectMathvizAudience(...texts: Array<string | null | undefined>): MathvizAudience {
  const blob = texts.filter(Boolean).join(" ")
  if (/大学|高等数学|概率论与数理统计|微积分|线性代数/.test(blob)) return "college"
  if (/高中|高考|必修|选择性必修/.test(blob)) return "senior"
  if (/初中|七年级|八年级|九年级|中考/.test(blob)) return "junior"
  if (/小学|一年级|二年级|三年级|四年级|五年级|六年级|义务教育/.test(blob)) return "primary"
  return "junior"
}

function scoreExperiment(haystack: string, experiment: MathvizExperiment): number {
  let score = 0
  for (const keyword of experiment.keywords) {
    if (!keyword) continue
    if (haystack.includes(keyword.toLowerCase())) {
      // 长词更准：如「可能性」优先于「可能」
      score += Math.min(6, Math.max(2, keyword.length))
    }
  }
  return score
}

/**
 * 按学段 + 章节标题/摘要/知识点匹配精选实验。
 * 小学不会匹配到「概率分布」等偏难专题。
 */
export function matchMathvizExperiments(input: {
  title?: string | null
  summary?: string | null
  keyPoints?: string[] | null
  courseTitle?: string | null
  max?: number
}): MathvizExperiment[] {
  const max = input.max ?? 3
  const audience = detectMathvizAudience(input.courseTitle, input.title, input.summary)
  const haystack = [
    input.title || "",
    input.summary || "",
    ...(input.keyPoints || []),
  ]
    .join(" ")
    .toLowerCase()

  const pool = MATHVIZ_CURATED.filter((item) => item.audience.includes(audience))

  const ranked = pool
    .map((item) => ({ item, score: scoreExperiment(haystack, item) }))
    .filter((row) => row.score > 0)
    .sort((a, b) => b.score - a.score || a.item.title.localeCompare(b.item.title, "zh"))

  if (ranked.length > 0) {
    return ranked.slice(0, max).map((row) => row.item)
  }

  // 兜底：当前学段入门实验
  const fallbackIds =
    audience === "primary"
      ? ["dice-probability", "fractions", "basic-arithmetic", "geometry-shapes"]
      : audience === "junior"
        ? ["geometry-shapes", "linear-function", "pythagorean"]
        : ["trigonometry", "calculus", "stats-basics"]

  return pool
    .filter((item) => fallbackIds.includes(item.id))
    .slice(0, Math.min(2, max))
}

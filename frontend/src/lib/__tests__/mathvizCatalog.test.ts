import { describe, expect, it } from "vitest"

import { detectMathvizAudience, matchMathvizExperiments } from "@/lib/mathvizCatalog"

describe("matchMathvizExperiments", () => {
  it("maps grade5 可能性 to dice lab, not probability distribution", () => {
    const hits = matchMathvizExperiments({
      courseTitle: "义务教育教科书 · 数学五年级上册",
      title: "可能性",
      summary: "感受随机事件发生的可能性",
      keyPoints: ["可能", "不可能", "一定"],
      max: 3,
    })
    expect(hits.some((h) => h.id === "dice-probability")).toBe(true)
    expect(hits.some((h) => h.id === "probability")).toBe(false)
  })

  it("matches decimal multiplication to arithmetic/fractions for primary", () => {
    const hits = matchMathvizExperiments({
      courseTitle: "义务教育教科书 · 数学五年级上册",
      title: "小数乘法",
      keyPoints: ["积的变化规律"],
      max: 3,
    })
    expect(hits.some((h) => h.id === "basic-arithmetic" || h.id === "fractions")).toBe(true)
  })

  it("allows probability distribution for college probability courses", () => {
    const hits = matchMathvizExperiments({
      courseTitle: "概率论与数理统计",
      title: "第一章 随机事件与概率",
      keyPoints: ["概率分布", "随机变量"],
      max: 3,
    })
    expect(hits.some((h) => h.id === "probability")).toBe(true)
  })

  it("detects primary audience from 义务教育/五年级", () => {
    expect(detectMathvizAudience("义务教育教科书 · 数学五年级上册")).toBe("primary")
  })
})

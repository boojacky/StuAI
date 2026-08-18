import { describe, expect, it } from "vitest"

import { pageKeyForPath } from "./platformPage"

describe("pageKeyForPath", () => {
  it("映射主页面", () => {
    expect(pageKeyForPath("/app/dashboard")).toBe("dashboard")
    expect(pageKeyForPath("/app/community")).toBe("community")
    expect(pageKeyForPath("/app/question-bank")).toBe("question_bank")
    expect(pageKeyForPath("/app/stats")).toBe("stats")
    expect(pageKeyForPath("/app/profile")).toBe("profile")
    expect(pageKeyForPath("/app/class-insights")).toBe("class_insights")
    expect(pageKeyForPath("/app/join-class")).toBe("join_class")
    expect(pageKeyForPath("/app/concept-learning/t1")).toBe("concept")
    expect(pageKeyForPath("/app/interactive-classroom/s1")).toBe("classroom")
    expect(pageKeyForPath("/practice/foo")).toBe("practice")
    expect(pageKeyForPath("/app/teacher/courses")).toBe("courses")
  })

  it("区分课程列表 / 详情 / 章节", () => {
    expect(pageKeyForPath("/app/interactive-learning")).toBe("courses")
    expect(pageKeyForPath("/app/interactive-learning/c1")).toBe("course_detail")
    expect(pageKeyForPath("/app/interactive-learning/c1/ch1")).toBe("chapter")
  })

  it("未知路径返回 undefined", () => {
    expect(pageKeyForPath("/login")).toBeUndefined()
    expect(pageKeyForPath("/app/unknown")).toBeUndefined()
  })
})

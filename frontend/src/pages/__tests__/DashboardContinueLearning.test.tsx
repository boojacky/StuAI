import { beforeEach, describe, expect, it, vi } from "vitest"
import { render, screen, waitFor } from "@testing-library/react"
import userEvent from "@testing-library/user-event"

import Dashboard from "@/pages/Dashboard"

const { mockNavigate, mockApiGet, mockSubjects } = vi.hoisted(() => ({
  mockNavigate: vi.fn(),
  mockApiGet: vi.fn(),
  mockSubjects: [
    {
      id: "python",
      key: "python",
      name: "Python 编程",
    },
  ],
}))

vi.mock("react-router-dom", async () => {
  const actual = await vi.importActual<typeof import("react-router-dom")>("react-router-dom")
  return {
    ...actual,
    useNavigate: () => mockNavigate,
  }
})

vi.mock("@/stores/auth", () => ({
  useAuthStore: vi.fn((selector) =>
    selector({
      profile: {
        user_id: "test-user",
        ability_tags: {},
        class_name: "Python 一班",
        portrait: { nickname: "Tester" },
      },
    })
  ),
}))

vi.mock("@/stores/subject", () => ({
  useSubjectStore: vi.fn((selector) =>
    selector({
      currentSubjectId: "python",
      subjects: mockSubjects,
    })
  ),
}))

vi.mock("@/pages/TeacherOverview", () => ({
  default: () => <div data-testid="teacher-overview" />,
}))

vi.mock("@/lib/api", () => ({
  api: {
    get: mockApiGet,
    post: vi.fn(),
  },
  getApiErrorMessage: (err: unknown) => String(err),
}))

describe("Dashboard 学生主页", () => {
  beforeEach(() => {
    vi.clearAllMocks()
    mockApiGet.mockImplementation((url: string) => {
      if (url.startsWith("/api/reporting/dashboard/")) {
        return Promise.resolve({
          data: {
            radar: { data: [], overall_score: 0 },
            stats: {
              completed_exercises: 3,
              streak_days: 2,
              accuracy_rate: 0.8,
              total_study_minutes: 90,
            },
            recommendations: [],
            next_lesson: null,
            next_lesson_title: "继续 Python 基础语法",
          },
        })
      }
      if (url === "/api/courses") {
        return Promise.resolve({
          data: {
            courses: [
              {
                id: "c1",
                title: "Python 入门",
                description: "基础语法",
                status: "published",
                class_scope: [],
                template_version: "1",
                downloadable: false,
                knowledge_graph_status: "ready",
                owner_user_id: "t1",
                chapter_count: 4,
                exercise_count: 12,
                can_manage: false,
              },
            ],
            total: 1,
          },
        })
      }
      if (url === "/api/llm-config/status") {
        return Promise.resolve({
          data: {
            connected: true,
            model: "mock-model",
            message: "ok",
            latency_ms: 10,
          },
        })
      }
      return Promise.resolve({ data: {} })
    })
  })

  it("聚焦班级课程入口并跳转", async () => {
    const user = userEvent.setup()
    render(<Dashboard />)

    expect(await screen.findByTestId("dashboard-focus-hero")).toBeInTheDocument()
    expect(screen.getByText("你好，Tester")).toBeInTheDocument()
    expect(screen.getByText(/继续 Python 基础语法|继续学习《Python 入门》/)).toBeInTheDocument()

    await user.click(screen.getByRole("button", { name: /班级课程/ }))

    expect(mockNavigate).toHaveBeenCalledWith("/app/interactive-learning")
  })

  it("当系统 LLM 未启用时应展示更明确的首页提示", async () => {
    mockApiGet.mockImplementation((url: string) => {
      if (url.startsWith("/api/reporting/dashboard/")) {
        return Promise.resolve({
          data: {
            radar: { data: [], overall_score: 0 },
            stats: {
              completed_exercises: 0,
              streak_days: 0,
              accuracy_rate: 0,
              total_study_minutes: 0,
            },
            recommendations: [],
            next_lesson: null,
            next_lesson_title: null,
          },
        })
      }
      if (url === "/api/courses") {
        return Promise.resolve({ data: { courses: [], total: 0 } })
      }
      if (url === "/api/llm-config/status") {
        return Promise.resolve({
          data: {
            connected: false,
            model: "",
            message: "系统 LLM 未启用或未配置 API Key",
            latency_ms: 0,
          },
        })
      }
      if (url === "/api/llm-config/") {
        return Promise.resolve({ data: { configs: [], total: 0 } })
      }
      return Promise.resolve({ data: {} })
    })

    render(<Dashboard />)

    expect(await screen.findByText("未找到可用 LLM 配置")).toBeInTheDocument()
    expect(screen.getByText("系统 LLM 未启用或未配置 API Key；当前账号也没有启用中的个人 LLM 配置")).toBeInTheDocument()
  })

  it("当个人 LLM 已启用时不展示系统 LLM 首页红色提示", async () => {
    mockApiGet.mockImplementation((url: string) => {
      if (url.startsWith("/api/reporting/dashboard/")) {
        return Promise.resolve({
          data: {
            radar: { data: [], overall_score: 0 },
            stats: {
              completed_exercises: 0,
              streak_days: 0,
              accuracy_rate: 0,
              total_study_minutes: 0,
            },
            recommendations: [],
            next_lesson: null,
            next_lesson_title: null,
          },
        })
      }
      if (url === "/api/courses") {
        return Promise.resolve({ data: { courses: [], total: 0 } })
      }
      if (url === "/api/llm-config/status") {
        return Promise.resolve({
          data: {
            connected: false,
            model: "",
            message: "系统 LLM 未启用或未配置 API Key",
            latency_ms: 0,
          },
        })
      }
      if (url === "/api/llm-config/") {
        return Promise.resolve({
          data: {
            total: 1,
            configs: [
              {
                id: "cfg-1",
                user_id: "user-1",
                model_role: "default",
                api_base_url: "https://api.example.com/v1",
                model_name: "user-model",
                temperature: 0.3,
                max_tokens: 512,
                timeout_seconds: 45,
                is_active: true,
                created_at: "2026-04-16T00:00:00Z",
                updated_at: "2026-04-16T00:00:00Z",
                api_key_masked: "sk-***",
              },
            ],
          },
        })
      }
      return Promise.resolve({ data: {} })
    })

    render(<Dashboard />)

    await waitFor(() => {
      expect(screen.queryByText("未找到可用 LLM 配置")).not.toBeInTheDocument()
    })
  })
})

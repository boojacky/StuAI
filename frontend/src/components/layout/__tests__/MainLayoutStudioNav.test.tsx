import { describe, it, expect, vi, beforeEach } from "vitest"
import { render, screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { MemoryRouter, Route, Routes } from "react-router-dom"

import MainLayout from "@/components/layout/MainLayout"

const mockNavigate = vi.fn()
const mockLogout = vi.fn()
const mockSetChatOpen = vi.fn()
const mockSetPanelCollapsed = vi.fn()
const mockSetOnboardingCompleted = vi.fn()

vi.mock("react-router-dom", async () => {
  const actual = await vi.importActual<typeof import("react-router-dom")>("react-router-dom")

  return {
    ...actual,
    useNavigate: () => mockNavigate,
  }
})

vi.mock("@/components/onboarding/OnboardingModal", () => ({
  default: () => null,
}))

vi.mock("@/components/navigation/SubjectSwitcher", () => ({
  SubjectSwitcher: () => <div>SubjectSwitcher</div>,
}))

vi.mock("@/components/navigation/NotificationPanel", () => ({
  default: () => null,
}))

vi.mock("@/stores/auth", () => ({
  useAuthStore: Object.assign(
    vi.fn((selector: (state: unknown) => unknown) =>
      selector({
        logout: mockLogout,
        profile: {
          user_id: "u-1",
          ability_tags: { logic: 80 },
          class_name: "Python 一班",
          portrait: {
            nickname: "Tester",
            learning_stage: "intermediate",
            onboarding_completed: "true",
          },
        },
        onboardingCompleted: true,
        setOnboardingCompleted: mockSetOnboardingCompleted,
      })
    ),
    {
      getState: () => ({
        profile: {
          user_id: "u-1",
          portrait: { nickname: "Tester" },
        },
      }),
    }
  ),
}))

vi.mock("@/stores/chat", () => ({
  useChatStore: vi.fn((selector: (state: unknown) => unknown) =>
    selector({
      hideGlobalButton: false,
      setOpen: mockSetChatOpen,
      setPanelCollapsed: mockSetPanelCollapsed,
    })
  ),
}))

vi.mock("@/stores/subject", () => ({
  useSubjectStore: vi.fn((selector: (state: unknown) => unknown) =>
    selector({
      currentSubjectId: "python",
      fetchSubjects: vi.fn(),
    })
  ),
}))

function renderMainLayout() {
  return render(
    <MemoryRouter initialEntries={["/app/dashboard"]}>
      <Routes>
        <Route path="/app" element={<MainLayout />}>
          <Route path="dashboard" element={<div>Dashboard</div>} />
        </Route>
      </Routes>
    </MemoryRouter>
  )
}

describe("MainLayout 学生端导航", () => {
  beforeEach(() => {
    vi.clearAllMocks()
  })

  it("shows focused student nav and navigates to 我的学情", async () => {
    renderMainLayout()
    const user = userEvent.setup()

    expect(screen.getByTestId("main-sidebar")).toHaveAttribute("data-surface", "learning-rail")
    expect(screen.getByRole("button", { name: "学习主页" })).toBeInTheDocument()
    expect(screen.getByRole("button", { name: "班级课程" })).toBeInTheDocument()
    expect(screen.getByRole("button", { name: "我的学情" })).toBeInTheDocument()
    expect(screen.getByRole("button", { name: "学习社区" })).toBeInTheDocument()
    expect(screen.getByRole("button", { name: "个人中心" })).toBeInTheDocument()
    expect(screen.queryByRole("button", { name: "学习工作台" })).not.toBeInTheDocument()
    expect(screen.queryByRole("button", { name: "学习方向" })).not.toBeInTheDocument()

    await user.click(screen.getByRole("button", { name: "我的学情" }))

    expect(mockNavigate).toHaveBeenCalledWith("/app/stats")
  })
})

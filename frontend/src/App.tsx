import { BrowserRouter as Router, Routes, Route, Navigate, useLocation } from "react-router-dom"
import { Toaster } from "sonner"
import Login from "@/pages/Login"
import Register from "@/pages/Register"
import Dashboard from "@/pages/Dashboard"
import QuestionBank from "@/pages/QuestionBank"
import Practice from "@/pages/Practice"
import MainLayout from "@/components/layout/MainLayout"
import ProblemList from "@/pages/ProblemList"
import Stats from "@/pages/Stats"
import MasteryReview from "@/pages/MasteryReview"
import Profile from "@/pages/Profile"
import ConceptLearning from "@/pages/ConceptLearning"
import InteractiveClassroom from "@/pages/InteractiveClassroom"
import PromptLab from "@/pages/PromptLab"
import InteractiveLearning from "@/pages/InteractiveLearning"
import CourseDetail from "@/pages/CourseDetail"
import ChapterDetail from "@/pages/ChapterDetail"
import TeacherCourses from "@/pages/TeacherCourses"
import Community from "@/pages/Community"
import ClassInsights from "@/pages/ClassInsights"
import ClassJoinRequests from "@/pages/ClassJoinRequests"
import JoinClass from "@/pages/JoinClass"
import { RequireAuth } from "@/components/auth/RequireAuth"
import UnifiedAIPanel from "@/components/ai-chat/UnifiedAIPanel"
import { useAIPanelTopOffset } from "@/lib/aiPanelAnchor"
import { useAuthStore } from "@/stores/auth"
import { useChatStore } from "@/stores/chat"

function TeacherStatsRedirect() {
  const profile = useAuthStore((s) => s.profile)
  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"
  if (isTeacher) return <Navigate to="/app/class-insights" replace />
  return <Stats />
}

export function RoutedUnifiedAIPanel() {
  const location = useLocation()
  const pathname = location.pathname
  const topOffset = useAIPanelTopOffset(pathname)
  const hideGlobalButton = useChatStore((s) => s.hideGlobalButton)

  if (pathname === "/login" || pathname === "/register") {
    return null
  }

  if (hideGlobalButton) {
    return null
  }

  return <UnifiedAIPanel topOffset={topOffset} bottomOffset={16} />
}

function PromptLabRoute() {
  const profile = useAuthStore((s) => s.profile)
  const isTeacherAccount = profile?.role === "teacher" || profile?.role === "admin"

  if (!import.meta.env.DEV || !isTeacherAccount) {
    return <Navigate to="/app/dashboard" replace />
  }

  return <PromptLab />
}

function App() {
  return (
    <>
      <Router future={{ v7_startTransition: true, v7_relativeSplatPath: true }}>
        <Routes>
          <Route path="/" element={<Navigate to="/login" replace />} />
          <Route path="/login" element={<Login />} />
          <Route path="/register" element={<Register />} />

          {/* 旧能力测试入口已废弃 */}
          <Route path="/assessment" element={<Navigate to="/app/interactive-learning" replace />} />

          <Route
            path="/app"
            element={
              <RequireAuth>
                <MainLayout />
              </RequireAuth>
            }
          >
            <Route index element={<Navigate to="/app/dashboard" replace />} />
            <Route path="dashboard" element={<Dashboard />} />
            {/* 旧学科体系入口统一导向班级课程 */}
            <Route path="subjects" element={<Navigate to="/app/interactive-learning" replace />} />
            <Route path="subject/:subjectId" element={<Navigate to="/app/interactive-learning" replace />} />
            <Route path="studio/:subjectId" element={<Navigate to="/app/interactive-learning" replace />} />
            <Route path="prompt-lab" element={<PromptLabRoute />} />
            <Route path="ai-learning-path" element={<Navigate to="/app/interactive-learning" replace />} />
            <Route path="ai-learning-path/plan/:pathId" element={<Navigate to="/app/interactive-learning" replace />} />
            <Route path="question-bank" element={<QuestionBank />} />
            <Route path="problems" element={<ProblemList />} />
            <Route path="stats" element={<TeacherStatsRedirect />} />
            <Route path="mastery-review" element={<MasteryReview />} />
            <Route path="profile" element={<Profile />} />
            <Route path="community" element={<Community />} />
            <Route path="class-insights" element={<ClassInsights />} />
            <Route path="class-join-requests" element={<ClassJoinRequests />} />
            <Route path="join-class" element={<JoinClass />} />
            <Route path="teacher/courses" element={<TeacherCourses />} />
            <Route path="interactive-learning" element={<InteractiveLearning />} />
            <Route path="interactive-learning/:courseId" element={<CourseDetail />} />
            <Route path="interactive-learning/:courseId/:chapterId" element={<ChapterDetail />} />
            <Route path="assessment" element={<Navigate to="/app/interactive-learning" replace />} />
          </Route>

          <Route
            path="/app/concept-learning/:taskId"
            element={
              <RequireAuth>
                <ConceptLearning />
              </RequireAuth>
            }
          />

          <Route
            path="/app/interactive-classroom/:sessionId"
            element={
              <RequireAuth>
                <InteractiveClassroom />
              </RequireAuth>
            }
          />

          <Route
            path="/practice/:topic"
            element={
              <RequireAuth>
                <Practice />
              </RequireAuth>
            }
          />
          <Route
            path="/learn/:topic"
            element={
              <RequireAuth>
                <Practice />
              </RequireAuth>
            }
          />

          <Route path="/dashboard" element={<Navigate to="/app/dashboard" replace />} />
          <Route path="/learning-path" element={<Navigate to="/app/interactive-learning" replace />} />
        </Routes>
        <RoutedUnifiedAIPanel />
      </Router>
      <Toaster
        position="top-center"
        richColors
        expand={false}
        duration={3000}
      />
    </>
  )
}

export default App

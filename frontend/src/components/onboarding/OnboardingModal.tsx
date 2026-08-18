import { useState } from "react"
import { Modal } from "@/components/ui/modal"
import { useAuthStore } from "@/stores/auth"
import { api, getApiErrorMessage } from "@/lib/api"
import { CLASS_OPTIONS } from "@/lib/classOptions"
import { useNavigate } from "react-router-dom"
import {
  Sparkles,
  User,
  Users,
  Zap,
  ChevronRight,
  ChevronLeft,
} from "lucide-react"

interface OnboardingModalProps {
  open: boolean
  onComplete: () => void
}

/** 0 欢迎 → 1 昵称 → 2 选班 → 完成 */
const TOTAL_STEPS = 3

export default function OnboardingModal({ open, onComplete }: OnboardingModalProps) {
  const navigate = useNavigate()
  const profile = useAuthStore((s) => s.profile)
  const setProfile = useAuthStore((s) => s.setProfile)

  const isTeacher = profile?.role === "teacher" || profile?.role === "admin"

  const [step, setStep] = useState(0)
  const [nickname, setNickname] = useState("")
  const [selectedClass, setSelectedClass] = useState("")
  const [managedClasses, setManagedClasses] = useState<string[]>([])
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const toggleManagedClass = (name: string) => {
    setManagedClasses((prev) =>
      prev.includes(name) ? prev.filter((c) => c !== name) : [...prev, name],
    )
  }

  const handleSave = async () => {
    if (!profile?.user_id) return
    setSaving(true)
    setError(null)

    try {
      const body: Record<string, unknown> = {
        nickname,
        onboarding_completed: true,
      }
      if (isTeacher) {
        body.managed_classes = managedClasses
      } else {
        body.class_name = selectedClass
      }

      const res = await api.put(`/api/profile`, body, { params: { user_id: profile.user_id } })

      setProfile({
        ...profile,
        ...(res.data || {}),
        class_name: isTeacher ? profile.class_name : selectedClass,
        managed_classes: isTeacher ? managedClasses : (profile.managed_classes || []),
        portrait: {
          ...profile.portrait,
          ...(res.data?.portrait || {}),
          nickname,
          onboarding_completed: "true",
        },
      })

      onComplete()
      navigate(isTeacher ? "/app/class-insights" : "/app/interactive-learning")
    } catch (err) {
      setError(getApiErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  const canProceed = () => {
    if (step === 1) return nickname.trim().length >= 2
    if (step === 2) {
      return isTeacher ? managedClasses.length > 0 : selectedClass !== ""
    }
    return true
  }

  const renderStep = () => {
    switch (step) {
      case 0:
        return (
          <div className="text-center py-8">
            <div className="relative inline-block mb-6">
              <div className="h-24 w-24 rounded-2xl bg-gradient-to-br from-brand-green via-emerald-500 to-teal-500 flex items-center justify-center shadow-xl">
                <Sparkles className="h-12 w-12 text-white" />
              </div>
              <div className="absolute -bottom-2 -right-2 h-10 w-10 bg-brand-orange rounded-xl flex items-center justify-center shadow-lg animate-pulse">
                <Zap className="h-5 w-5 text-white" />
              </div>
            </div>
            <h2 className="text-3xl font-bold text-gray-900 mb-3">欢迎来到 StuAI!</h2>
            <p className="text-gray-600 max-w-md mx-auto leading-relaxed">
              老师 AI 出题与班级管理，学生练习与学习的教学平台。<br />
              先设置昵称并选择班级，即可开始使用。
            </p>
          </div>
        )

      case 1:
        return (
          <div className="py-6">
            <div className="flex items-center gap-4 mb-6">
              <div className="h-14 w-14 rounded-2xl bg-gradient-to-br from-brand-blue to-indigo-500 flex items-center justify-center shadow-lg">
                <User className="h-7 w-7 text-white" />
              </div>
              <div>
                <h2 className="text-2xl font-bold text-gray-900">创建您的身份</h2>
                <p className="text-gray-500 text-sm">选择一个昵称，方便老师与同学识别你</p>
              </div>
            </div>
            <div className="space-y-4">
              <div className="relative">
                <input
                  type="text"
                  value={nickname}
                  onChange={(e) => setNickname(e.target.value)}
                  placeholder="输入您的昵称..."
                  maxLength={20}
                  className="w-full px-5 py-4 bg-gray-50 border-2 border-gray-200 rounded-xl text-lg focus:ring-4 focus:ring-brand-green/20 focus:border-brand-green outline-none transition-all"
                />
                <span className="absolute right-4 top-1/2 -translate-y-1/2 text-sm text-gray-400">
                  {nickname.length}/20
                </span>
              </div>
              <p className="text-xs text-gray-400 px-1">2-20个字符，可以是中英文或数字</p>
            </div>
          </div>
        )

      case 2:
        return (
          <div className="py-6">
            <div className="flex items-center gap-4 mb-6">
              <div className="h-14 w-14 rounded-2xl bg-gradient-to-br from-sky-500 to-cyan-600 flex items-center justify-center shadow-lg">
                <Users className="h-7 w-7 text-white" />
              </div>
              <div>
                <h2 className="text-2xl font-bold text-gray-900">
                  {isTeacher ? "选择管辖班级" : "选择所在班级"}
                </h2>
                <p className="text-gray-500 text-sm">
                  {isTeacher
                    ? "可多选；选错了之后可在个人中心重新调整"
                    : "只能选择一个班级，之后如需换班可走换班申请"}
                </p>
              </div>
            </div>
            <div className="grid grid-cols-2 sm:grid-cols-5 gap-2">
              {CLASS_OPTIONS.map((name) => {
                const active = isTeacher
                  ? managedClasses.includes(name)
                  : selectedClass === name
                return (
                  <button
                    key={name}
                    type="button"
                    onClick={() => {
                      if (isTeacher) toggleManagedClass(name)
                      else setSelectedClass(name)
                    }}
                    className={`rounded-xl border-2 px-3 py-3 text-sm font-semibold transition ${
                      active
                        ? "border-brand-green bg-brand-green-light text-emerald-800"
                        : "border-gray-200 text-gray-700 hover:border-gray-300 hover:bg-gray-50"
                    }`}
                  >
                    {name}
                  </button>
                )
              })}
            </div>
            {isTeacher && managedClasses.length > 0 && (
              <p className="mt-3 text-xs text-slate-500">
                已选：{managedClasses.join("、")}
              </p>
            )}
            {error && (
              <div className="mt-4 p-3 bg-red-50 border border-red-200 rounded-lg text-red-600 text-sm">
                {error}
              </div>
            )}
          </div>
        )

      default:
        return null
    }
  }

  const isLastSetupStep = step === TOTAL_STEPS - 1

  return (
    <Modal
      open={open}
      onClose={() => {}}
      showCloseButton={false}
      closeOnOverlayClick={false}
      className="w-full max-w-lg mx-4 p-0 overflow-hidden"
    >
      <div className="flex flex-col max-h-[85vh]">
        {step > 0 && (
          <div className="flex items-center justify-center gap-2 pt-6 mb-2 shrink-0">
            {[1, 2].map((s) => (
              <div
                key={s}
                className={`h-2 rounded-full transition-all ${
                  s <= step ? "w-8 bg-brand-green" : "w-2 bg-gray-200"
                }`}
              />
            ))}
          </div>
        )}

        <div className="flex-1 overflow-y-auto px-6 py-2 no-scrollbar">
          {renderStep()}
        </div>

        <div className="flex items-center justify-between px-6 py-6 border-t border-gray-100 shrink-0 bg-white rounded-b-2xl">
          {step > 0 ? (
            <button
              type="button"
              onClick={() => setStep(step - 1)}
              className="flex items-center gap-2 px-4 py-2 text-gray-600 hover:text-gray-900 transition-colors"
            >
              <ChevronLeft className="h-4 w-4" />
              上一步
            </button>
          ) : (
            <div />
          )}

          {isLastSetupStep ? (
            <button
              type="button"
              onClick={() => void handleSave()}
              disabled={!canProceed() || saving}
              className="flex items-center gap-2 px-6 py-3 bg-brand-green hover:bg-brand-green-dark text-white rounded-xl font-medium transition-all active:scale-95 disabled:opacity-50 disabled:cursor-not-allowed shadow-md"
            >
              {saving ? "保存中..." : "完成设置"}
              <ChevronRight className="h-4 w-4" />
            </button>
          ) : (
            <button
              type="button"
              onClick={() => setStep(step + 1)}
              disabled={!canProceed()}
              className="flex items-center gap-2 px-6 py-3 bg-brand-green hover:bg-brand-green-dark text-white rounded-xl font-medium transition-all active:scale-95 disabled:opacity-50 disabled:cursor-not-allowed shadow-md"
            >
              {step === 0 ? "开始设置" : "下一步"}
              <ChevronRight className="h-4 w-4" />
            </button>
          )}
        </div>
      </div>
    </Modal>
  )
}

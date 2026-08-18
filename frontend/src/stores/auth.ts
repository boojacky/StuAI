import { create } from "zustand"
import { persist } from "zustand/middleware"

import type { ProfileResponse } from "@/lib/backendTypes"
import { sessionJSONStorage } from "@/lib/sessionStorage"
import { useSubjectStore } from "@/stores/subject"

type AuthState = {
  token: string | null
  profile: ProfileResponse | null
  onboardingCompleted: boolean
  setToken: (token: string) => void
  setProfile: (profile: ProfileResponse) => void
  setOnboardingCompleted: (completed: boolean) => void
  logout: () => void
}

function resetUserScopedClientState(nextUserId?: string | null) {
  // 动态导入，避免与 notification store 形成静态循环依赖
  void import("@/stores/notification").then(({ useNotificationStore }) => {
    const store = useNotificationStore.getState()
    store.clearAll()
    if (nextUserId) store.bindOwner(String(nextUserId))
  })
}

export const useAuthStore = create<AuthState>()(
  persist(
    (set, get) => ({
      token: null,
      profile: null,
      onboardingCompleted: false,
      setToken: (token) => set({ token }),
      setProfile: (profile) => {
        const prevId = get().profile?.user_id
        const nextId = profile?.user_id
        if (prevId && nextId && String(prevId) !== String(nextId)) {
          resetUserScopedClientState(String(nextId))
        } else if (nextId) {
          void import("@/stores/notification").then(({ useNotificationStore }) => {
            useNotificationStore.getState().bindOwner(String(nextId))
          })
        }
        const completed = profile?.portrait?.onboarding_completed === "true"
        set({ profile, onboardingCompleted: completed })
      },
      setOnboardingCompleted: (completed) => set({ onboardingCompleted: completed }),
      logout: () => {
        useSubjectStore.getState().reset()
        resetUserScopedClientState(null)
        set({ token: null, profile: null, onboardingCompleted: false })
      },
    }),
    {
      name: "auth-store-v4",
      storage: sessionJSONStorage,
    },
  ),
)

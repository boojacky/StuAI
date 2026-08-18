export interface LearningStudioFlags {
  /** 概念学习 / 课程图谱中的「AI 互动课堂」入口 */
  aiInteractiveClassroom: boolean
}

export const LEARNING_STUDIO_FLAGS_STORAGE_KEY = "learning-studio.flags"

export const DEFAULT_LEARNING_STUDIO_FLAGS: LearningStudioFlags = {
  aiInteractiveClassroom: true,
}

function normalizeFlags(raw: unknown): LearningStudioFlags {
  if (!raw || typeof raw !== "object") {
    return { ...DEFAULT_LEARNING_STUDIO_FLAGS }
  }

  const flags = raw as Partial<LearningStudioFlags>
  return {
    aiInteractiveClassroom:
      typeof flags.aiInteractiveClassroom === "boolean"
        ? flags.aiInteractiveClassroom
        : DEFAULT_LEARNING_STUDIO_FLAGS.aiInteractiveClassroom,
  }
}

export function getLearningStudioFlags(): LearningStudioFlags {
  if (typeof window === "undefined") {
    return { ...DEFAULT_LEARNING_STUDIO_FLAGS }
  }

  try {
    const raw = window.localStorage.getItem(LEARNING_STUDIO_FLAGS_STORAGE_KEY)
    if (!raw) return { ...DEFAULT_LEARNING_STUDIO_FLAGS }
    return normalizeFlags(JSON.parse(raw))
  } catch {
    return { ...DEFAULT_LEARNING_STUDIO_FLAGS }
  }
}

export function setLearningStudioFlags(next: Partial<LearningStudioFlags>) {
  if (typeof window === "undefined") return
  const merged = { ...getLearningStudioFlags(), ...next }
  window.localStorage.setItem(LEARNING_STUDIO_FLAGS_STORAGE_KEY, JSON.stringify(merged))
}

export function isAiInteractiveClassroomEnabled() {
  return getLearningStudioFlags().aiInteractiveClassroom
}

export function setAiInteractiveClassroomEnabled(enabled: boolean) {
  setLearningStudioFlags({ aiInteractiveClassroom: enabled })
}

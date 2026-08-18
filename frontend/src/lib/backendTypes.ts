export type UUID = string

export type ProfileResponse = {
  user_id: UUID
  email?: string | null
  phone?: string | null
  role: "student" | "teacher" | "admin" | string
  class_name?: string | null
  managed_classes?: string[]
  pace_preference: string | null
  ability_tags: Record<string, number>
  portrait: Record<string, string>
  created_at?: string | null
  last_login?: string | null
}

export type AuthResponse = {
  access_token: string
  token_type: string
  user: ProfileResponse
}

// ==================== Course Types ====================

export type CourseExercise = {
  id: UUID
  item_type: "mcq" | "fill_blank" | "short_answer" | "essay" | "coding" | string
  stem: string
  options?: Array<{ label?: string; key?: string; text: string; is_correct?: boolean }> | null
  answer_key?: unknown
  rubric?: unknown
  hints?: string[] | null
  explanation?: string | null
  difficulty: number
  order_index: number
}

export type CourseReviewItem = {
  id: UUID
  course_id: UUID
  chapter_id: UUID
  exercise_id: UUID
  course_title: string
  chapter_title: string
  interval_index: number
  next_review_at?: string | null
  review_count: number
  last_wrong_response?: string | null
  exercise: CourseExercise
}

export type CourseReviewsDueResponse = {
  due_count: number
  items: CourseReviewItem[]
}

export type CourseReviewSubmitResponse = {
  id: UUID
  is_correct: boolean
  mastered: boolean
  interval_index: number
  next_review_at?: string | null
  due_count: number
  answer_key?: unknown
  explanation?: string | null
  correct_option_labels?: string[] | null
}

export type CourseReviewSummary = {
  due_count: number
  queued_count?: number
  mastered_count?: number
}

export type CourseContentOrigin = {
  mode?: string
  is_thin?: boolean
  grounded_on_textbook?: boolean
  source_file_name?: string | null
  char_count?: number
  label?: string
}

export type CourseChapterSummary = {
  id: UUID
  code: string
  title: string
  summary?: string | null
  learning_objectives: string[]
  key_points: string[]
  estimated_minutes: number
  order_index: number
  exercise_count: number
}

export type CourseChapterDetail = CourseChapterSummary & {
  content?: string | null
  activities: string[]
  exercises: CourseExercise[]
  content_origin?: CourseContentOrigin | null
}

export type CourseSummary = {
  id: UUID
  title: string
  description?: string | null
  status: "draft" | "published" | string
  class_scope: string[]
  template_version: string
  downloadable: boolean
  knowledge_graph_status: string
  classroom_status?: "none" | "pending" | "generating" | "ready" | "partial" | "failed" | string
  classroom_done?: number
  classroom_total?: number
  classroom_failed?: number
  classroom_pending?: number
  classroom_generating?: number
  classroom_error_hint?: string | null
  owner_user_id: UUID
  source_file_name?: string | null
  source_mime_type?: string | null
  has_textbook?: boolean
  chapter_count: number
  exercise_count: number
  can_manage: boolean
  created_at?: string | null
  updated_at?: string | null
  published_at?: string | null
}

export type CourseDetail = CourseSummary & {
  ai_layout?: Record<string, unknown> | null
  source_outline?: Record<string, unknown> | null
  chapters: CourseChapterSummary[]
}

export type CourseKnowledgeGraphNode = {
  id: string
  kind: "course" | "chapter" | "concept" | string
  title: string
  chapter_id?: string | null
  chapter_code?: string | null
  order_index?: number
  summary?: string
  study_suggestion?: string
  textbook_excerpt?: string
  key_points?: string[]
  grounded_on_textbook?: boolean
  generation_source?: string | null
}

export type CourseKnowledgeGraphEdge = {
  id: string
  source: string
  target: string
  relation: string
}

export type CourseKnowledgeGraph = {
  course_id: UUID
  status: string
  grounded_on_textbook: boolean
  generation_source?: string | null
  source_chars?: number
  generated_at?: string | null
  nodes: CourseKnowledgeGraphNode[]
  edges: CourseKnowledgeGraphEdge[]
}

export type CourseListResponse = {
  courses: CourseSummary[]
  total: number
}

export type CourseUploadPolicy = {
  allowed_extensions: string[]
  max_file_bytes: number
  max_batch_bytes: number
  max_files: number
  supports_folder_upload: boolean
}

export type CourseImportFile = {
  name: string
  size: number
  relative_path: string
  status: "queued" | "processing" | "processed" | "failed" | string
  error?: string | null
}

export type CourseImportTask = {
  task_id: string
  status: "queued" | "processing" | "completed" | "failed" | string
  progress: number
  message: string
  stage?: "queued" | "parse" | "layout" | "knowledge_graph" | "classroom" | "done" | "failed" | string
  classroom_done?: number
  classroom_total?: number
  classroom_failed?: number
  logs: string[]
  course_id?: UUID | null
  error?: string | null
  files: CourseImportFile[]
  created_at: string
  updated_at: string
}

export type CourseRewriteTask = {
  task_id: string
  course_id: UUID
  course_title: string
  status: "queued" | "processing" | "completed" | "failed" | "cancelled" | string
  progress: number
  message: string
  logs: string[]
  current_chapter?: string | null
  completed_chapters: number
  total_chapters: number
  error?: string | null
  created_at: string
  updated_at: string
}

export type KnowledgeNode = {
  code: string
  title: string
  difficulty: number
  duration_minutes: number
  prerequisites: string[]
  attributes: Record<string, string>
}

export type UserNodeState = {
  node_code: string
  status: string
  mastery: number
  latest_errors: string[]
}

export type LearningPathItem = {
  node: KnowledgeNode
  status: UserNodeState
}

export type Exercise = {
  id: UUID
  title: string
  exercise_type: string
  difficulty: number
  linked_nodes: string[]
  content: Record<string, unknown>
  subject_key?: string
}

export type ExerciseSubmissionResponse = {
  success: boolean
  status: "submitted" | "correct" | "wrong" | "error" | "timeout"
  score: number
  output: string
  expected_output?: string | null
  error?: string | null
  execution_time_ms: number
  error_tags: string[]
}

export type ExerciseRecommendationResponse = {
  items: Exercise[]
  rationale: string
}

export type TutorRequest = {
  prompt: string
  role?: string
  model?: string | null
  context_nodes?: string[]
  recent_errors?: string[]
}

export type TutorResponse = {
  message: string
  model_used: string
  guidance_only: boolean
  tips: string[]
  references: string[]
}

export type ProgressSummary = {
  total_minutes: number
  completed_nodes: number
  completed_exercises: number
  recent_activity: string[]
}

export type WeeklyReport = {
  highlights: string[]
  weaknesses: Record<string, string | number>
  recommendations: string[]
}

// ==================== LLM Configuration Types ====================

export type LLMConfigResponse = {
  id: string
  user_id: string
  model_role: string
  api_base_url: string
  model_name: string
  temperature: number
  max_tokens: number
  timeout_seconds: number
  is_active: boolean
  created_at: string
  updated_at: string
  api_key_masked: string
}

export type LLMConfigListResponse = {
  configs: LLMConfigResponse[]
  total: number
}

export type LLMConfigCreate = {
  api_base_url: string
  api_key: string
  model_name: string
  temperature?: number
  max_tokens?: number
  timeout_seconds?: number
}

export type LLMConfigUpdate = {
  api_base_url?: string
  api_key?: string
  model_name?: string
  temperature?: number
  max_tokens?: number
  timeout_seconds?: number
  is_active?: boolean
}

export type LLMConfigTestRequest = {
  config_id?: string
  api_base_url?: string
  api_key?: string
  model_name?: string
  temperature?: number
  max_tokens?: number
  timeout_seconds?: number
}

export type LLMConfigTestResponse = {
  success: boolean
  message: string
  latency_ms: number | null
  model_info: Record<string, unknown> | null
}

// ==================== Conversation Types ====================

export type ConversationContext = {
  knowledge_node_code?: string
  exercise_id?: string
  recent_errors?: string[]
  user_ability_tags?: Record<string, number>
}

export type ChatRequest = {
  session_id?: string
  message: string
  tutor_role?: string
  context?: ConversationContext
  request_direct_answer?: boolean
  scope_type?: "concept" | "practice" | "global"
  scope_id?: string
}

export type ChatResponse = {
  session_id: string
  message: string
  guidance_only: boolean
  hints: string[]
  follow_up_questions: string[]
  recommended_nodes: string[]
  model_used: string
  tokens_used: number | null
}

export type SessionResponse = {
  id: string
  user_id: string
  title: string | null
  role: string
  knowledge_node_code: string | null
  exercise_id: string | null
  scope_type: "concept" | "practice" | "global" | null
  scope_id: string | null
  is_active: boolean
  created_at: string
  updated_at: string
  message_count: number
}

export type SessionListResponse = {
  sessions: SessionResponse[]
  total: number
}

export type ChatMessage = {
  role: "user" | "assistant" | "system"
  content: string
  created_at?: string
}

export type SessionHistoryResponse = {
  session: SessionResponse
  messages: ChatMessage[]
}

// ==================== Code Execution Types ====================

export type CodeExecutionRequest = {
  code: string
  timeout?: number
}

export type CodeExecutionResponse = {
  success: boolean
  output: string
  error: string | null
  execution_time_ms: number
}

// ==================== Assessment Types ====================

export type AssessmentQuestion = {
  id: number
  category: string
  difficulty: number
  question: string
  options: string[]
  correct_answer: number
  explanation: string
}

export type AssessmentStartResponse = {
  assessment_id: string
  questions: AssessmentQuestion[]
  total_questions: number
  estimated_time_minutes: number
}

export type AssessmentSubmission = {
  assessment_id: string
  answers: Record<number, number>
}

export type AssessmentResult = {
  total_score: number
  level: string
  ability_tags: Record<string, number>
  recommendations: string[]
  summary: string
}

export type AssessmentResultResponse = {
  result: AssessmentResult
  ability_tags: Record<string, number>
  next_steps: string[]
}

// ==================== Dashboard/Reporting Types ====================

export type RadarDataPoint = {
  category: string
  score: number
  full_score: number
  chapter_id?: string | null
  has_attempts?: boolean
}

export type AbilityRadarResponse = {
  data: RadarDataPoint[]
  overall_score: number
  level: string
  summary: string
  course_id?: string | null
  course_title?: string | null
  available_courses?: Array<{ course_id: string; title: string }>
}

export type LearningStatsResponse = {
  total_exercises: number
  completed_exercises: number
  accuracy_rate: number
  total_study_minutes: number
  streak_days: number
  weekly_activity: number[]
}

export type RecommendedExercise = {
  id: string
  title: string
  difficulty: number
  category: string
  reason: string
}

export type DashboardDataResponse = {
  radar: AbilityRadarResponse
  stats: LearningStatsResponse
  recommendations: RecommendedExercise[]
  next_lesson: string | null
  next_lesson_title: string | null
}

// ==================== Community Types ====================

export type PostAuthor = {
  id: string
  nickname: string
  avatar: string
  role: string
}

export type CommunityPost = {
  id: string
  author: PostAuthor
  title: string
  content: string
  tags: string[]
  likes: number
  comments_count: number
  is_liked: boolean
  created_at: string
}

export type PostListResponse = {
  posts: CommunityPost[]
  total: number
  page: number
  page_size: number
}

export type PostComment = {
  id: string
  post_id: string
  author: PostAuthor
  content: string
  created_at: string
  likes: number
  is_liked?: boolean
  parent_id?: string | null
  replies?: PostComment[]
}

export type LikeResponse = {
  post_id: string
  likes: number
  is_liked: boolean
}

export type CommentListResponse = {
  comments: PostComment[]
  total: number
}

export type CreatePostRequest = {
  title: string
  content: string
  tags: string[]
}

export type CreateCommentRequest = {
  content: string
  parent_id?: string | null
}

export type UpdatePostRequest = {
  title?: string
  content?: string
  tags?: string[]
}

export type DeletePostResponse = {
  success: boolean
  message: string
}

// ==================== LLM Status Types ====================

export type SystemLLMStatusResponse = {
  connected: boolean
  model: string
  message: string
  latency_ms: number
}

export type DailyDetailItem = {
  date: string
  exercises_count: number
  correct_count: number
  study_minutes: number
}

export type DailyDetailResponse = {
  items: DailyDetailItem[]
  total_days: number
}

export type StudentChapterWeakFocus = {
  label: string
  wrong_count: number
  attempt_count: number
  error_rate: number
}

export type StudentChapterStat = {
  chapter_id: string
  chapter_title: string
  order_index: number
  attempts: number
  correct_count: number
  wrong_count: number
  accuracy_rate: number
  error_rate: number
  due_count?: number
  open_review_count?: number
  strength_level?: string
  insight?: string
  key_points?: string[]
  weak_focuses?: StudentChapterWeakFocus[]
}

export type StudentChapterStatsResponse = {
  course_id?: string | null
  course_title?: string | null
  chapters: StudentChapterStat[]
  available_courses?: Array<{ course_id: string; title: string }>
}

// ==================== Teacher Workspace Types ====================

export type TeacherClassOption = {
  class_name: string
  student_count: number
  active_7d: number
}

export type TeacherOverviewCourse = {
  id: UUID
  title: string
  status: string
  class_scope: string[]
  chapter_count: number
  exercise_count: number
  updated_at?: string | null
}

export type ReviewWeakChapter = {
  chapter_id: UUID
  chapter_title: string
  open_count: number
}

export type ClassReviewSummary = {
  due_count: number
  queued_count: number
  mastered_count: number
  weak_chapters: ReviewWeakChapter[]
}

export type ClassStudentRow = {
  user_id: UUID
  nickname: string
  class_name?: string | null
  exercise_count: number
  correct_count: number
  accuracy_rate: number
  study_minutes: number
  last_active_at?: string | null
  status: string
  due_count?: number
  queued_count?: number
  mastered_count?: number
  weak_chapters?: ReviewWeakChapter[]
}

export type TeacherOverviewResponse = {
  course_total: number
  course_published: number
  course_draft: number
  class_count: number
  student_count: number
  active_students_7d: number
  attempts_7d: number
  avg_accuracy_7d: number
  pending_community_posts: number
  pending_class_join?: number
  classes: TeacherClassOption[]
  recent_courses: TeacherOverviewCourse[]
  attention_students: ClassStudentRow[]
  attention_total?: number
}

export type AttentionStudentsResponse = {
  students: ClassStudentRow[]
  total: number
}

export type ClassCourseCoverage = {
  course_id: UUID
  title: string
  status: string
  chapter_count: number
  exercise_count: number
}

export type ClassChapterWeakFocus = {
  label: string
  wrong_count: number
  attempt_count: number
  error_rate: number
  sample_stem?: string
}

export type ClassChapterInsight = {
  course_id: UUID
  course_title: string
  chapter_id: UUID
  chapter_title: string
  order_index: number
  attempts: number
  correct_count: number
  wrong_count: number
  accuracy_rate: number
  error_rate: number
  students_attempted: number
  open_review_count: number
  due_count: number
  strength_level: string
  insight: string
  key_points?: string[]
  weak_focuses?: ClassChapterWeakFocus[]
}

export type ClassChapterStudentRow = {
  user_id: UUID
  nickname: string
  exercise_count: number
  correct_count: number
  wrong_count: number
  accuracy_rate: number
  due_count: number
  queued_count: number
  mastered_count: number
  last_active_at?: string | null
  status: string
}

export type ClassChapterStudentsResponse = {
  class_name: string
  chapter_id: UUID
  chapter_title: string
  course_id: UUID
  course_title: string
  strength_level: string
  accuracy_rate: number
  error_rate: number
  attempts: number
  correct_count: number
  wrong_count: number
  students_attempted: number
  due_count: number
  open_review_count: number
  chapter_exercise_total: number
  weak_focuses: ClassChapterWeakFocus[]
  students: ClassChapterStudentRow[]
}

export type ClassInsightsResponse = {
  class_name: string
  student_count: number
  active_7d: number
  inactive_students: number
  at_risk_students: number
  attempts_7d: number
  avg_accuracy: number
  avg_study_minutes: number
  courses: ClassCourseCoverage[]
  students: ClassStudentRow[]
  daily_activity: Array<{ date: string; attempts: number }>
  review?: ClassReviewSummary
  chapter_insights?: ClassChapterInsight[]
}

export type TeacherClassListResponse = {
  classes: TeacherClassOption[]
}

// ==================== Class Join Types ====================

export type ClassJoinTeacherOption = {
  user_id: UUID
  nickname: string
  email?: string | null
  managed_classes?: string[]
}

export type ClassJoinApplicationItem = {
  id: UUID
  student_user_id: UUID
  student_nickname: string
  student_email?: string | null
  target_teacher_id?: UUID | null
  target_teacher_nickname?: string
  class_name: string
  status: "pending" | "approved" | "rejected" | "cancelled" | string
  message?: string | null
  reject_reason?: string | null
  current_class_name?: string | null
  reviewed_by?: UUID | null
  reviewed_at?: string | null
  created_at: string
}

export type ClassJoinApplicationListResponse = {
  items: ClassJoinApplicationItem[]
  pending_count: number
}

export type ClassJoinMineResponse = {
  pending: ClassJoinApplicationItem | null
  history: ClassJoinApplicationItem[]
  current_class_name?: string | null
  class_options: string[]
  teachers: ClassJoinTeacherOption[]
}

export type PlatformNotificationItem = {
  id: UUID
  notification_type: string
  title: string
  message: string
  payload?: Record<string, unknown> | null
  is_read: boolean
  created_at: string
  actor_nickname?: string | null
}

export type PlatformNotificationListResponse = {
  notifications: PlatformNotificationItem[]
  unread_count: number
}


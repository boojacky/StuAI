--
-- PostgreSQL database dump
--

\restrict ntl0EcfvHu2B4cJ5xoDJhH88OnOGPEL8Tyee3bzpTyV2WyKg9WVnzO5VQHuLf0b

-- Dumped from database version 17.10 (Debian 17.10-1.pgdg12+1)
-- Dumped by pg_dump version 17.10 (Debian 17.10-1.pgdg12+1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: btree_gin; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS btree_gin WITH SCHEMA public;


--
-- Name: EXTENSION btree_gin; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION btree_gin IS 'support for indexing common datatypes in GIN';


--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- Name: vector; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS vector WITH SCHEMA public;


--
-- Name: EXTENSION vector; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION vector IS 'Vector similarity search for AI embeddings';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: achievement_badges; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.achievement_badges (
    id uuid NOT NULL,
    code character varying(64) NOT NULL,
    name character varying(128) NOT NULL,
    description text,
    criteria json,
    icon character varying(255),
    is_active boolean NOT NULL,
    created_at timestamp without time zone
);


--
-- Name: alembic_version; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alembic_version (
    version_num character varying(32) NOT NULL
);


--
-- Name: attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attempts (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    exercise_item_id uuid NOT NULL,
    response json,
    is_correct boolean,
    score integer,
    scoring_method character varying(32),
    llm_score_detail json,
    execution_result json,
    execution_time_ms integer,
    feedback text,
    duration_ms integer,
    created_at timestamp without time zone
);


--
-- Name: chapters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.chapters (
    id uuid NOT NULL,
    subject_id uuid NOT NULL,
    code character varying(64) NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    order_index integer NOT NULL,
    created_at timestamp without time zone
);


--
-- Name: class_join_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.class_join_applications (
    id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    class_name character varying(64) NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    message character varying(500),
    reject_reason character varying(500),
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    target_teacher_id uuid
);


--
-- Name: classroom_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.classroom_sessions (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    source_type character varying(32) NOT NULL,
    source_scope_key character varying(255) NOT NULL,
    title character varying(255) NOT NULL,
    subject character varying(64),
    status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    error_message text,
    seed_json json,
    outline_json json,
    scenes_json json,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: community_comment_likes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_comment_likes (
    id uuid NOT NULL,
    comment_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_comments (
    id uuid NOT NULL,
    post_id uuid NOT NULL,
    author_id uuid NOT NULL,
    content text NOT NULL,
    parent_id uuid,
    likes_count integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_notifications (
    id uuid NOT NULL,
    recipient_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    notification_type character varying(50) NOT NULL,
    post_id uuid NOT NULL,
    comment_id uuid,
    post_title character varying(200),
    comment_preview character varying(200),
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_post_likes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_post_likes (
    id uuid NOT NULL,
    post_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_posts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_posts (
    id uuid NOT NULL,
    author_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    content text NOT NULL,
    tags json,
    likes_count integer DEFAULT 0 NOT NULL,
    comments_count integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone
);


--
-- Name: concept_contents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.concept_contents (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    task_id character varying(64) NOT NULL,
    task_title character varying(255) NOT NULL,
    subject character varying(64),
    content text,
    reasoning text,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    learning_path_id character varying(64),
    learning_path_version integer,
    learning_path_version_name character varying(100),
    source_day integer,
    source_chapter_id character varying(64),
    source_chapter_title character varying(255),
    source_task_title character varying(255),
    source_scope_key character varying(255)
);


--
-- Name: conversation_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conversation_messages (
    id uuid NOT NULL,
    session_id uuid NOT NULL,
    role character varying(16) NOT NULL,
    content text NOT NULL,
    model_used character varying(128),
    tokens_used integer,
    created_at timestamp without time zone
);


--
-- Name: conversation_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conversation_sessions (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    title character varying(255),
    role character varying(32),
    knowledge_node_code character varying(64),
    exercise_id uuid,
    is_active boolean,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    scope_type character varying(32),
    scope_id character varying(128)
);


--
-- Name: course_attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.course_attempts (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    course_id uuid NOT NULL,
    chapter_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    response text,
    is_correct boolean,
    score integer,
    created_at timestamp without time zone,
    attachment_urls json,
    feedback text,
    grading_method character varying(32)
);


--
-- Name: course_chapters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.course_chapters (
    id uuid NOT NULL,
    course_id uuid NOT NULL,
    code character varying(64) NOT NULL,
    title character varying(255) NOT NULL,
    summary text,
    content text,
    learning_objectives json,
    key_points json,
    activities json,
    estimated_minutes integer DEFAULT 30 NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: course_exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.course_exercises (
    id uuid NOT NULL,
    course_id uuid NOT NULL,
    chapter_id uuid NOT NULL,
    item_type character varying(32) DEFAULT 'mcq'::character varying NOT NULL,
    stem text NOT NULL,
    options json,
    answer_key json,
    rubric json,
    hints json,
    difficulty integer DEFAULT 2 NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    llm_generation_meta json,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: course_review_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.course_review_items (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    course_id uuid NOT NULL,
    chapter_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    interval_index integer DEFAULT 0 NOT NULL,
    consecutive_correct integer DEFAULT 0 NOT NULL,
    consecutive_wrong integer DEFAULT 0 NOT NULL,
    review_count integer DEFAULT 0 NOT NULL,
    next_review_at timestamp without time zone NOT NULL,
    last_result character varying(16),
    mastered boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: course_source_chunks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.course_source_chunks (
    id uuid NOT NULL,
    course_id uuid NOT NULL,
    chunk_index integer NOT NULL,
    content text NOT NULL,
    source_file character varying(255),
    char_start integer,
    char_end integer,
    created_at timestamp without time zone
);


--
-- Name: courses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.courses (
    id uuid NOT NULL,
    owner_user_id uuid NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    status character varying(32) DEFAULT 'draft'::character varying NOT NULL,
    class_scope json,
    template_version character varying(32) DEFAULT 'standard-v1'::character varying NOT NULL,
    ai_layout json,
    source_outline json,
    source_file_name character varying(255),
    source_mime_type character varying(128),
    protected_file_path character varying(512),
    downloadable boolean DEFAULT false NOT NULL,
    knowledge_graph_status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    published_at timestamp without time zone
);


--
-- Name: exercise_hint_cache; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercise_hint_cache (
    id uuid NOT NULL,
    exercise_item_id uuid NOT NULL,
    hint_level integer NOT NULL,
    hint_text text NOT NULL,
    model character varying(64),
    prompt_hash character varying(64),
    created_at timestamp without time zone
);


--
-- Name: exercise_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercise_items (
    id uuid NOT NULL,
    subject_id uuid NOT NULL,
    knowledge_node_id uuid,
    chapter_id uuid,
    source_annotation character varying(255),
    item_type character varying(32) NOT NULL,
    stem text NOT NULL,
    options json,
    answer_key json,
    rubric json,
    hints json,
    initial_code text,
    expected_output text,
    test_cases json,
    difficulty integer NOT NULL,
    estimated_seconds integer,
    tags json,
    llm_generation_meta json,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    question_group_id uuid,
    source_type character varying(32),
    source_task_id character varying(64)
);


--
-- Name: exercise_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercise_results (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    status character varying(32) NOT NULL,
    score integer,
    error_tags json,
    submitted_at timestamp without time zone
);


--
-- Name: exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercises (
    id uuid NOT NULL,
    title character varying(255) NOT NULL,
    exercise_type character varying(32) NOT NULL,
    difficulty integer,
    linked_nodes json,
    content json,
    answer json
);


--
-- Name: knowledge_nodes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.knowledge_nodes (
    id uuid NOT NULL,
    code character varying(64) NOT NULL,
    title character varying(255) NOT NULL,
    difficulty integer,
    duration_minutes integer,
    prerequisites json,
    attributes json,
    subject_id uuid,
    chapter_id uuid,
    description text,
    order_index integer NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: learning_path_clarification_message; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.learning_path_clarification_message (
    id uuid NOT NULL,
    session_id uuid NOT NULL,
    role character varying(16) NOT NULL,
    message_type character varying(32) NOT NULL,
    content text NOT NULL,
    structured_payload json,
    turn_index integer NOT NULL,
    created_at timestamp without time zone NOT NULL
);


--
-- Name: learning_path_clarification_session; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.learning_path_clarification_session (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    subject_key character varying(64) NOT NULL,
    status character varying(32) NOT NULL,
    current_turn_index integer NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: learning_path_generation_context; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.learning_path_generation_context (
    id uuid NOT NULL,
    session_id uuid NOT NULL,
    goal_summary text NOT NULL,
    constraints_json json NOT NULL,
    prompt_inputs_json json NOT NULL,
    generated_path_id uuid,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: learning_path_preference_snapshot; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.learning_path_preference_snapshot (
    id uuid NOT NULL,
    session_id uuid NOT NULL,
    known_node_ids json NOT NULL,
    target_node_ids json NOT NULL,
    avoid_node_ids json NOT NULL,
    free_text_notes text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: learning_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.learning_tasks (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    title character varying(255) NOT NULL,
    task_type character varying(32) NOT NULL,
    payload json,
    due_date timestamp without time zone,
    status character varying(32),
    created_at timestamp without time zone
);


--
-- Name: platform_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.platform_notifications (
    id uuid NOT NULL,
    recipient_id uuid NOT NULL,
    actor_id uuid,
    notification_type character varying(50) NOT NULL,
    title character varying(200) NOT NULL,
    message character varying(500) NOT NULL,
    payload json,
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone NOT NULL
);


--
-- Name: question_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.question_groups (
    id uuid NOT NULL,
    user_id uuid,
    source_type character varying(32) NOT NULL,
    source_task_id character varying(64) NOT NULL,
    source_annotation character varying(255),
    subject_id uuid,
    title character varying(255),
    description text,
    status character varying(32) NOT NULL,
    item_count integer NOT NULL,
    last_synced_at timestamp without time zone,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    learning_path_id character varying(64),
    learning_path_version integer,
    learning_path_version_name character varying(100),
    source_day integer,
    source_chapter_id character varying(64),
    source_chapter_title character varying(255),
    source_task_title character varying(255),
    source_scope_key character varying(255)
);


--
-- Name: question_recommendations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.question_recommendations (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    exercise_item_id uuid NOT NULL,
    score integer NOT NULL,
    reason_code character varying(64),
    reason_detail json,
    source character varying(32),
    generated_at timestamp without time zone,
    expires_at timestamp without time zone
);


--
-- Name: subject_skill_map; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.subject_skill_map (
    id uuid NOT NULL,
    subject_key character varying(64) NOT NULL,
    version integer NOT NULL,
    tree_json json NOT NULL,
    is_active boolean NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: subjects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.subjects (
    id uuid NOT NULL,
    key character varying(64) NOT NULL,
    name character varying(128) NOT NULL,
    icon character varying(255),
    description text,
    is_active boolean NOT NULL,
    created_at timestamp without time zone
);


--
-- Name: user_achievements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_achievements (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    badge_id uuid NOT NULL,
    awarded_at timestamp without time zone,
    meta json
);


--
-- Name: user_behavior_memory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_behavior_memory (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    behavior_type character varying(64) NOT NULL,
    context character varying(255),
    event_metadata json,
    created_at timestamp without time zone NOT NULL
);


--
-- Name: user_context_memory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_context_memory (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    context_type character varying(64) NOT NULL,
    context_data json NOT NULL,
    expires_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_exercise_progress; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_exercise_progress (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    exercise_item_id uuid NOT NULL,
    status character varying(32) NOT NULL,
    attempts_count integer NOT NULL,
    correct_count integer NOT NULL,
    wrong_count integer NOT NULL,
    last_attempt_at timestamp without time zone,
    last_correct_at timestamp without time zone,
    last_wrong_at timestamp without time zone,
    mastery_score integer NOT NULL,
    next_review_at timestamp without time zone,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_gamification_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_gamification_profiles (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    level integer NOT NULL,
    xp integer NOT NULL,
    total_points integer NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_interaction_memory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_interaction_memory (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    interaction_type character varying(64) NOT NULL,
    question text NOT NULL,
    response text NOT NULL,
    context json,
    is_helpful boolean,
    feedback_text text,
    model_used character varying(64),
    created_at timestamp without time zone NOT NULL
);


--
-- Name: user_learning_paths; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_learning_paths (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    goal character varying(255) NOT NULL,
    total_days integer NOT NULL,
    daily_minutes integer NOT NULL,
    data json NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    subject_key character varying(50) NOT NULL,
    version integer NOT NULL,
    is_active boolean NOT NULL,
    version_name character varying(100),
    archived_at timestamp without time zone
);


--
-- Name: user_learning_pattern; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_learning_pattern (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    pattern_type character varying(64) NOT NULL,
    pattern_description text NOT NULL,
    pattern_data json,
    evidence_count integer NOT NULL,
    confidence double precision NOT NULL,
    first_observed_at timestamp without time zone NOT NULL,
    last_observed_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_llm_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_llm_configs (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    model_role character varying(32) NOT NULL,
    api_base_url character varying(512) NOT NULL,
    api_key_encrypted text NOT NULL,
    model_name character varying(128) NOT NULL,
    temperature integer,
    max_tokens integer,
    timeout_seconds integer,
    is_active boolean,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_node_masteries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_node_masteries (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    knowledge_node_id uuid NOT NULL,
    mastery integer NOT NULL,
    status character varying(32) NOT NULL,
    practice_count integer NOT NULL,
    correct_count integer NOT NULL,
    last_practiced_at timestamp without time zone,
    evidence json,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_node_states; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_node_states (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    node_code character varying(64) NOT NULL,
    status character varying(32),
    mastery integer,
    updated_at timestamp without time zone,
    latest_errors json
);


--
-- Name: user_practice_streaks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_practice_streaks (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    subject_id uuid,
    current_streak_days integer NOT NULL,
    longest_streak_days integer NOT NULL,
    last_practice_date date,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_preference_memory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_preference_memory (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    preference_key character varying(128) NOT NULL,
    preference_value text NOT NULL,
    confidence_score double precision NOT NULL,
    evidence_count integer NOT NULL,
    last_observed_at timestamp without time zone NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_profiles (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    preferences json,
    portrait json,
    updated_at timestamp without time zone
);


--
-- Name: user_question_group_stats; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_question_group_stats (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    question_group_id uuid NOT NULL,
    attempts_count integer NOT NULL,
    correct_count integer NOT NULL,
    wrong_count integer NOT NULL,
    accuracy_rate integer,
    completed_count integer NOT NULL,
    total_count integer NOT NULL,
    last_practiced_at timestamp without time zone,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_skill_tree_snapshot; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_skill_tree_snapshot (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    subject_key character varying(64) NOT NULL,
    name character varying(128) NOT NULL,
    base_version integer NOT NULL,
    tree_json json NOT NULL,
    is_active boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_subject_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_subject_profiles (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    subject_id uuid NOT NULL,
    level character varying(32),
    pace_preference character varying(32),
    goal text,
    onboarding_status character varying(32) NOT NULL,
    diagnostic_summary json,
    ability_tags json,
    active_learning_path_id uuid,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: user_subject_skill_expansion_node; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_subject_skill_expansion_node (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    subject_key character varying(64) NOT NULL,
    parent_node_id character varying(255) NOT NULL,
    node_id character varying(255) NOT NULL,
    label character varying(255) NOT NULL,
    description text NOT NULL,
    tags json NOT NULL,
    order_index integer NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_wrong_questions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_wrong_questions (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    exercise_item_id uuid NOT NULL,
    wrong_count integer NOT NULL,
    last_wrong_at timestamp without time zone,
    resolved_at timestamp without time zone,
    last_attempt_id uuid,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid NOT NULL,
    email character varying(255),
    phone character varying(32),
    hashed_password character varying(255),
    created_at timestamp without time zone,
    pace_preference character varying(32),
    survey_answers json,
    ability_tags json,
    last_login timestamp without time zone,
    role character varying(32) DEFAULT 'student'::character varying NOT NULL,
    class_name character varying(64),
    managed_classes json
);


--
-- Name: weaknesses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.weaknesses (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    node_code character varying(64) NOT NULL,
    error_tag character varying(128),
    count integer,
    updated_at timestamp without time zone
);


--
-- Data for Name: achievement_badges; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.achievement_badges (id, code, name, description, criteria, icon, is_active, created_at) FROM stdin;
\.


--
-- Data for Name: alembic_version; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.alembic_version (version_num) FROM stdin;
x3y4z5a6b7c8
\.


--
-- Data for Name: attempts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attempts (id, user_id, exercise_item_id, response, is_correct, score, scoring_method, llm_score_detail, execution_result, execution_time_ms, feedback, duration_ms, created_at) FROM stdin;
\.


--
-- Data for Name: chapters; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.chapters (id, subject_id, code, title, description, order_index, created_at) FROM stdin;
\.


--
-- Data for Name: class_join_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.class_join_applications (id, student_user_id, class_name, status, message, reject_reason, reviewed_by, reviewed_at, created_at, updated_at, target_teacher_id) FROM stdin;
\.


--
-- Data for Name: classroom_sessions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.classroom_sessions (id, user_id, source_type, source_scope_key, title, subject, status, error_message, seed_json, outline_json, scenes_json, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: community_comment_likes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_comment_likes (id, comment_id, user_id, created_at) FROM stdin;
\.


--
-- Data for Name: community_comments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_comments (id, post_id, author_id, content, parent_id, likes_count, created_at) FROM stdin;
\.


--
-- Data for Name: community_notifications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_notifications (id, recipient_id, actor_id, notification_type, post_id, comment_id, post_title, comment_preview, is_read, created_at) FROM stdin;
\.


--
-- Data for Name: community_post_likes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_post_likes (id, post_id, user_id, created_at) FROM stdin;
\.


--
-- Data for Name: community_posts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_posts (id, author_id, title, content, tags, likes_count, comments_count, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: concept_contents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.concept_contents (id, user_id, task_id, task_title, subject, content, reasoning, created_at, updated_at, learning_path_id, learning_path_version, learning_path_version_name, source_day, source_chapter_id, source_chapter_title, source_task_title, source_scope_key) FROM stdin;
\.


--
-- Data for Name: conversation_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.conversation_messages (id, session_id, role, content, model_used, tokens_used, created_at) FROM stdin;
\.


--
-- Data for Name: conversation_sessions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.conversation_sessions (id, user_id, title, role, knowledge_node_code, exercise_id, is_active, created_at, updated_at, scope_type, scope_id) FROM stdin;
\.


--
-- Data for Name: course_attempts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.course_attempts (id, user_id, course_id, chapter_id, exercise_id, response, is_correct, score, created_at, attachment_urls, feedback, grading_method) FROM stdin;
\.


--
-- Data for Name: course_chapters; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.course_chapters (id, course_id, code, title, summary, content, learning_objectives, key_points, activities, estimated_minutes, order_index, created_at, updated_at) FROM stdin;
be1aac29-6805-4916-878c-3670837bf554	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch1	时、分、秒	本单元认识比分更小的时间单位“秒”，掌握分与秒的进率关系（1分=60秒），学会进行时、分、秒之间的简单换算，并能计算简单的经过时间。	## 学习导入\n\n同学们，我们每天的生活都离不开时间。我们学过“时”和“分”，知道1时=60分。可是，当我们看体育比赛时，运动员跑得飞快，计时器上会显示“9秒58”这样的成绩；新年倒计时时，大家会一起喊“10、9、8、7……1”。这些时候，用“分”来计量时间就太长了，我们需要一个更小的时间单位——**秒**。今天，我们就来认识“秒”，并学会用它来计量很短的时间。\n\n## 核心定义与定理\n\n### 1. 秒的认识\n\n计量很短的时间，常用**秒**。秒是比分更小的时间单位。\n\n钟面上有三根针：时针、分针和秒针。其中**最长最细**的那根针就是**秒针**。秒针走1小格的时间是1秒。\n\n**1秒有多长？** 钟表“滴答”一声就是1秒。眨一下眼睛大约也是1秒。\n\n### 2. 分与秒的关系\n\n观察钟面，秒针走一圈，分针正好走1小格。\n\n秒针走一圈是60小格，也就是60秒；分针走1小格是1分钟。所以：\n\n$$1\\text{分}=60\\text{秒}$$\n\n反过来，\n\n$$60\\text{秒}=1\\text{分}$$\n\n### 3. 时间单位换算\n\n我们已经知道：\n\n$$1\\text{时}=60\\text{分}$$\n\n结合上面的关系，我们可以进行时、分、秒之间的换算。\n\n例如：\n\n- 2时是多少分？因为1时=60分，2时就是2个60分，所以 $2\\text{时}=120\\text{分}$。\n- 3分是多少秒？因为1分=60秒，3分就是3个60秒，所以 $3\\text{分}=180\\text{秒}$。\n- 1分40秒是多少秒？1分是60秒，再加上40秒，就是 $60+40=100$ 秒。\n\n### 4. 经过时间的计算\n\n生活中，我们经常要知道从某个时刻到另一个时刻经过了多长时间。比如：小明早上8:05从家出发，8:20到达学校，他走了多长时间？\n\n我们可以这样想：从8:05到8:20，分针从数字1走到了数字4，走了3个大格，每个大格是5分钟，所以经过了 $3\\times 5=15$ 分钟。\n\n也可以用减法计算：\n\n$$8\\text{时}20\\text{分}-8\\text{时}5\\text{分}=15\\text{分}$$\n\n注意：计算经过时间时，如果“分”不够减，要向“时”借1时当作60分。\n\n## 典型公式与推导\n\n### 时间单位换算的通用方法\n\n把高级单位换成低级单位时，要**乘以进率**；把低级单位换成高级单位时，要**除以进率**。\n\n例如：\n\n- 4时=（ ）分：因为 $1\\text{时}=60\\text{分}$，所以 $4\\text{时}=4\\times 60=240\\text{分}$。\n- 120秒=（ ）分：因为 $60\\text{秒}=1\\text{分}$，所以 $120\\text{秒}=120\\div 60=2\\text{分}$。\n\n### 经过时间的计算\n\n如果两个时刻都在上午（或都在下午），可以直接用后面的时刻减去前面的时刻。\n\n例如：上午9:30到上午10:15，经过了多长时间？\n\n$$10\\text{时}15\\text{分}-9\\text{时}30\\text{分}$$分不够减，向时借1时，变成$9\\text{时}75\\text{分}$，再减：\n\n$$9\\text{时}75\\text{分}-9\\text{时}30\\text{分}=45\\text{分}$$\n\n所以经过了45分钟。\n\n## 例题思路\n\n**例1：** 填一填：3分=（ ）秒，1时30分=（ ）分。\n\n**思路：** 3分是3个60秒，$3\\times 60=180$，所以填180。1时30分，先把1时换成60分，再加上30分，$60+30=90$，所以填90。\n\n**例2：** 小明从家到学校要走15分钟，他7:45从家出发，几时几分到达学校？\n\n**思路：** 从7:45开始，过15分钟。45分加15分等于60分，60分就是1小时，所以7时加1小时是8时，分钟变成0分。因此到达时间是8:00。\n\n**例3：** 一列地铁9:15从始发站开出，全程需要35分钟，什么时候到达终点站？\n\n**思路：** 9:15开始，过35分钟。15分加35分等于50分，没有满60分，所以时间还是9时，分钟是50分。因此到达时间是9:50。\n\n## 易错点\n\n1. **单位混淆**：有的同学会把“秒”和“分”搞混，比如把1分写成10秒。要记住：1分=60秒，不是10秒。\n2. **换算错误**：把高级单位换成低级单位时，应该乘以进率，有的同学却除以进率。比如2时=（ ）分，应该算 $2\\times 60=120$，而不是 $2\\div 60$。\n3. **经过时间计算时忘记借位**：比如计算9:30到10:15，有的同学直接算 $15-30$ 不够减，就乱写。应该先向“时”借1时，变成9:75再减。\n4. **时刻与时间混淆**：时刻表示“什么时候”，如8:05；时间表示“有多长”，如15分钟。两者不能混用。\n\n## 小结\n\n通过本单元的学习，我们认识了时间单位“秒”，知道了：\n\n- 秒针走1小格是1秒，秒针走一圈是60秒。\n- $1\\text{分}=60\\text{秒}$，$1\\text{时}=60\\text{分}$。\n- 会进行时、分、秒之间的换算。\n- 会计算简单的经过时间。\n\n同学们，时间是非常宝贵的，我们要珍惜每一分每一秒，合理安排时间，做时间的小主人！	["\\u80fd\\u8bf4\\u51fa\\u949f\\u9762\\u4e0a\\u79d2\\u9488\\u7684\\u7279\\u70b9\\uff0c\\u77e5\\u9053\\u79d2\\u9488\\u8d701\\u5c0f\\u683c\\u662f1\\u79d2\\u3002", "\\u80fd\\u8bf4\\u51fa1\\u5206=60\\u79d2\\uff0c\\u5e76\\u80fd\\u8fdb\\u884c\\u7b80\\u5355\\u7684\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6362\\u7b97\\u3002", "\\u80fd\\u8ba1\\u7b97\\u7b80\\u5355\\u7684\\u7ecf\\u8fc7\\u65f6\\u95f4\\uff0c\\u5982\\u4ece8:05\\u52308:20\\u7ecf\\u8fc715\\u5206\\u949f\\u3002", "\\u80fd\\u6839\\u636e\\u751f\\u6d3b\\u5b9e\\u9645\\u9009\\u62e9\\u5408\\u9002\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\uff08\\u65f6\\u3001\\u5206\\u3001\\u79d2\\uff09\\u3002"]	["\\u79d2\\u7684\\u8ba4\\u8bc6", "\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\uff081\\u5206=60\\u79d2\\uff09", "\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97", "\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97"]	["\\u6d3b\\u52a81\\uff1a\\u89c2\\u5bdf\\u949f\\u9762\\uff0c\\u6307\\u51fa\\u79d2\\u9488\\uff0c\\u5e76\\u8ddf\\u7740\\u79d2\\u9488\\u7684\\u8d70\\u52a8\\u6570\\u4e00\\u65701\\u79d2\\u6709\\u591a\\u957f\\u3002", "\\u6d3b\\u52a82\\uff1a\\u5c0f\\u7ec4\\u5408\\u4f5c\\uff0c\\u7528\\u79d2\\u8868\\u6d4b\\u91cf30\\u79d2\\u5185\\u80fd\\u5b8c\\u6210\\u7684\\u4e8b\\u60c5\\uff08\\u5982\\u5199\\u6570\\u5b57\\u3001\\u6df1\\u547c\\u5438\\uff09\\uff0c\\u611f\\u53d730\\u79d2\\u7684\\u957f\\u5ea6\\u3002", "\\u6d3b\\u52a83\\uff1a\\u8bb0\\u5f55\\u81ea\\u5df1\\u5b8c\\u6210\\u67d0\\u4ef6\\u4e8b\\uff08\\u5982\\u8bfb\\u4e00\\u9996\\u53e4\\u8bd7\\uff09\\u5927\\u7ea6\\u9700\\u8981\\u7684\\u65f6\\u95f4\\uff0c\\u5e76\\u548c\\u5b9e\\u9645\\u65f6\\u95f4\\u6bd4\\u8f83\\u3002", "\\u6d3b\\u52a84\\uff1a\\u6839\\u636e\\u5b66\\u6821\\u4f5c\\u606f\\u65f6\\u95f4\\u8868\\uff0c\\u8ba1\\u7b97\\u7b2c\\u4e00\\u8282\\u8bfe\\u7684\\u65f6\\u957f\\uff0c\\u5e76\\u5224\\u65ad\\u67d0\\u4e2a\\u65f6\\u523b\\u540c\\u5b66\\u4eec\\u5728\\u505a\\u4ec0\\u4e48\\u3002"]	45	1	2026-08-13 11:05:10.767888	2026-08-13 11:05:10.767894
275d340a-e2e0-4976-9241-9140bd43f4f3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch2	万以内的加法和减法（一）	本单元学习两位数加、减两位数的口算，几百几十加、减几百几十的笔算，以及用估算解决实际问题。口算时把两位数拆成整十数和一位数分别相加减，笔算时相同数位对齐，从个位算起，估算时把数看成接近的整十数或整百数。	## 学习导入\n\n同学们，学校组织去植物园参观啦！一年级有35人，二年级有39人，三年级有44人，四年级有34人。每辆车有70个座位，一年级和二年级的同学坐一辆车，座位够吗？要解决这个问题，我们需要计算35+39等于多少。这就是我们今天要学习的“万以内的加法和减法（一）”。在这个单元里，我们会学习两位数加、减两位数的口算，几百几十加、减几百几十的笔算，还会学习用估算来快速判断结果。\n\n## 核心定义与定理\n\n### 1. 两位数加、减两位数的口算\n\n口算两位数加两位数时，可以把两个数都拆成整十数和一位数，分别相加，再把结果合并。例如：\n\n$$35+34 = 30+30+5+4 = 60+9 = 69$$\n\n也可以只拆一个数：\n\n$$35+34 = 35+30+4 = 65+4 = 69$$\n\n口算两位数减两位数时，同样可以拆数。例如：\n\n$$45-34 = 45-30-4 = 15-4 = 11$$\n\n**适用条件**：两个数都是两位数，且都在100以内。\n\n### 2. 几百几十加、减几百几十的笔算\n\n笔算几百几十加、减几百几十时，要把相同数位对齐，从个位算起。例如：\n\n$$380+550 = 930$$\n\n竖式如下：\n\n```\n  380\n+ 550\n-----\n  930\n```\n\n计算时，个位0+0=0，十位8+5=13，写3向百位进1，百位3+5+1=9。\n\n减法例如：\n\n$$550-380 = 170$$\n\n竖式如下：\n\n```\n  550\n- 380\n-----\n  170\n```\n\n个位0-0=0，十位5-8不够减，从百位退1当10，15-8=7，百位5-1-3=1。\n\n**适用条件**：两个数都是几百几十的数（整十数），且都在1000以内。\n\n### 3. 估算策略\n\n估算时，可以把数看成接近的整十数或整百数，再进行计算。例如：\n\n判断223+234是否大于445，可以把223看成220，234看成230，\n\n$$220+230=450 > 445$$\n\n所以223+234一定大于450，坐不下。\n\n估算时，要根据实际情况选择估大还是估小。\n\n## 典型分布/公式\n\n本单元没有复杂的公式，但有几个重要的计算法则：\n\n- 口算加法：拆数相加\n- 口算减法：拆数相减\n- 笔算加法：相同数位对齐，从个位加起，满十进一\n- 笔算减法：相同数位对齐，从个位减起，不够减时退一当十\n\n## 例题思路\n\n**例1**：口算39+44。\n\n思路：把44拆成40和4，先算39+40=79，再算79+4=83。所以39+44=83。\n\n**例2**：笔算380+550。\n\n思路：列竖式，相同数位对齐，从个位加起。个位0+0=0，十位8+5=13，写3进1，百位3+5+1=9，所以结果是930。\n\n**例3**：估算：妈妈想买一件187元的衣服和一条245元的裤子，400元够吗？\n\n思路：把187看成180，245看成240，180+240=420，420>400，所以400元不够。\n\n## 易错点\n\n1. **口算时忘记进位或退位**：例如计算35+38时，个位5+8=13，要写3进1，十位3+3+1=7，结果是73，不能写成68。\n2. **笔算时数位没对齐**：例如计算380+55时，要把55的个位和380的个位对齐，十位和十位对齐，不能把5写在百位上。\n3. **估算时没有根据实际情况调整**：例如判断座位够不够时，如果估小了还够，那一定够；如果估大了还不够，那一定不够。要根据问题选择估大还是估小。\n\n## 小结\n\n本单元我们学习了两位数加、减两位数的口算方法，掌握了拆数计算的技巧；还学习了几百几十加、减几百几十的笔算方法，注意相同数位对齐，从个位算起；同时学会了用估算解决实际问题，能够根据情境选择合适的估算策略。这些知识在日常生活和后续学习中都非常有用。	["\\u80fd\\u6b63\\u786e\\u53e3\\u7b97\\u4e24\\u4f4d\\u6570\\u52a0\\u3001\\u51cf\\u4e24\\u4f4d\\u6570\\uff08\\u4e0d\\u8fdb\\u4f4d\\u3001\\u8fdb\\u4f4d\\u3001\\u4e0d\\u9000\\u4f4d\\u3001\\u9000\\u4f4d\\uff09\\u3002", "\\u80fd\\u6b63\\u786e\\u7b14\\u7b97\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u3001\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\uff08\\u4e0d\\u8fdb\\u4f4d\\u3001\\u8fdb\\u4f4d\\u3001\\u4e0d\\u9000\\u4f4d\\u3001\\u9000\\u4f4d\\uff09\\u3002", "\\u80fd\\u7ed3\\u5408\\u5177\\u4f53\\u60c5\\u5883\\u8fdb\\u884c\\u4f30\\u7b97\\uff0c\\u5e76\\u8bf4\\u660e\\u4f30\\u7b97\\u601d\\u8def\\u3002", "\\u80fd\\u8fd0\\u7528\\u6240\\u5b66\\u77e5\\u8bc6\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u5b9e\\u9645\\u95ee\\u9898\\u3002"]	["\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09", "\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09", "\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09", "\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09", "\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff08\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09"]	["\\u53e3\\u7b97\\u7ec3\\u4e60\\uff1a\\u968f\\u673a\\u51fa\\u4e24\\u4f4d\\u6570\\u52a0\\u51cf\\u6cd5\\u5361\\u7247\\uff0c\\u5b66\\u751f\\u62a2\\u7b54\\u3002", "\\u7b14\\u7b97\\u7ec3\\u4e60\\uff1a\\u5b8c\\u6210\\u8bfe\\u672c\\u4e0a\\u7684\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u9898\\u3002", "\\u4f30\\u7b97\\u6e38\\u620f\\uff1a\\u7ed9\\u51fa\\u8d2d\\u7269\\u60c5\\u5883\\uff0c\\u8ba9\\u5b66\\u751f\\u5224\\u65ad\\u94b1\\u591f\\u4e0d\\u591f\\u3002", "\\u5c0f\\u7ec4\\u8ba8\\u8bba\\uff1a\\u4ea4\\u6d41\\u4e0d\\u540c\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\u3002"]	45	2	2026-08-13 11:05:10.770418	2026-08-13 11:05:10.770423
d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch3	测量	本单元学习毫米、分米、千米和吨等长度与质量单位，掌握相邻单位间的进率及换算方法，能根据物体实际选择合适的单位，并运用估算解决简单实际问题。	## 学习导入\n\n同学们，我们已经学过用厘米和米来测量物体的长度。比如，量一支铅笔的长度，大约十几厘米；量教室的长，大约七八米。可是，当我们要量一枚硬币的厚度、一张身份证的厚度时，用厘米作单位还合适吗？当我们要量从家到学校的路程时，用米作单位又显得太麻烦了。同样，称一袋大米、一辆卡车的载重量，用千克作单位也不够用。今天，我们就来认识一些新的长度单位——毫米、分米、千米，以及新的质量单位——吨。\n\n## 核心定义与定理\n\n### 1. 毫米的认识\n\n**定义**：量比较短的物体的长度，或者要求量得比较精确时，可以用毫米（mm）作单位。\n\n在直尺上，1厘米中间有10个小格，每一个小格的长度就是1毫米。因此：\n\n$$1\\text{厘米}=10\\text{毫米}$$\n\n**适用条件**：测量很薄的物体（如硬币、身份证、玻璃）或需要精确测量时使用。\n\n**生活实例**：身份证大约厚1毫米，10张纸叠起来大约厚1毫米。\n\n### 2. 分米的认识\n\n**定义**：量物体的长度有时也用分米（dm）作单位。在直尺上，10厘米的长度就是1分米。\n\n$$1\\text{分米}=10\\text{厘米}$$\n\n想一想：1米等于多少分米？因为1米=100厘米，100厘米里面有10个10厘米，所以：\n\n$$1\\text{米}=10\\text{分米}$$\n\n**适用条件**：测量课桌的高度、凳子的高度等中等长度的物体时，用分米比较方便。\n\n### 3. 千米的认识\n\n**定义**：计量比较长的路程，通常用千米（km）作单位。千米也叫“公里”。\n\n运动场的跑道，通常1圈是400米，2圈半是1000米。1000米用较大的单位表示就是1千米。\n\n$$1\\text{千米}=1000\\text{米}$$\n\n**适用条件**：测量两地之间的距离、公路的长度、马拉松比赛的路程等。\n\n**生活实例**：学校操场跑道一圈400米，跑2圈半就是1千米；从家到学校大约有1千米。\n\n### 4. 吨的认识\n\n**定义**：计量较重的或大宗物品的质量，通常用吨（t）作单位。\n\n每袋粮食重100千克，10袋重1000千克，也就是1吨。\n\n$$1\\text{吨}=1000\\text{千克}$$\n\n**适用条件**：称量卡车载重、大象体重、一车煤的质量等。\n\n**生活实例**：一头非洲象重6000千克，也就是6吨；一辆卡车载质量5吨，也就是5000千克。\n\n## 典型公式与换算\n\n### 长度单位换算\n\n我们学过的长度单位从大到小排列为：千米、米、分米、厘米、毫米。相邻两个单位之间的进率如下：\n\n$$1\\text{千米}=1000\\text{米}$$1\\text{米}=10\\text{分米}$$1\\text{分米}=10\\text{厘米}$$1\\text{厘米}=10\\text{毫米}$$**换算方法**：\n\n- 高级单位换算成低级单位：乘进率。例如：3米 = 3 \\times 10 = 30分米。\n- 低级单位换算成高级单位：除以进率。例如：5000米 = 5000 \\div 1000 = 5千米。\n\n**例题**：\n\n（1）3厘米 = （ ）毫米\n\n想：1厘米是10毫米，3厘米是3个10毫米，所以3厘米 = 30毫米。\n\n（2）70厘米 = （ ）分米\n\n想：10厘米是1分米，70厘米里面有7个10厘米，所以70厘米 = 7分米。\n\n（3）8千米 = （ ）米\n\n想：1千米是1000米，8千米是8个1000米，所以8千米 = 8000米。\n\n（4）6000米 = （ ）千米\n\n想：1000米是1千米，6000米里面有6个1000米，所以6000米 = 6千米。\n\n### 质量单位换算\n\n质量单位从大到小排列为：吨、千克、克。相邻单位之间的进率：$$1\\text{吨}=1000\\text{千克}$$1\\text{千克}=1000\\text{克}$$\n\n**换算方法**：\n\n- 吨换算成千克：乘1000。例如：4吨 = 4 × 1000 = 4000千克。\n- 千克换算成吨：除以1000。例如：3000千克 = 3000 ÷ 1000 = 3吨。\n\n**例题**：\n\n（1）4吨 = （ ）千克\n\n想：1吨是1000千克，4吨是4个1000千克，所以4吨 = 4000千克。\n\n（2）3000千克 = （ ）吨\n\n想：1000千克是1吨，3000千克里面有3个1000千克，所以3000千克 = 3吨。\n\n## 例题思路\n\n**例1**：把一根长2米的木料，锯成同样长的4根做凳子腿。这个凳子的高大约是多少？\n\n**思路**：\n\n1. 先统一单位：2米 = 20分米（因为1米=10分米）。\n2. 把20分米平均分成4份，每份是20 ÷ 4 = 5分米。\n3. 所以凳子的高大约是5分米。\n\n**例2**：一根长4分米的绳子，对折后再对折，每段绳子有多长？\n\n**思路**：\n\n1. 对折一次，绳子变成2段，每段长4 ÷ 2 = 2分米。\n2. 再对折一次，每段再变成原来的一半，2 ÷ 2 = 1分米。\n3. 所以每段绳子长1分米。也可以这样想：对折两次，绳子被平均分成4段，每段长4 ÷ 4 = 1分米。\n\n**例3**：跑道一圈长400米，小明跑了5圈，他一共跑了几千米？\n\n**思路**：\n\n1. 先算总米数：400 × 5 = 2000米。\n2. 再把米换算成千米：2000米 = 2千米。\n3. 所以小明一共跑了2千米。\n\n## 易错点\n\n1. **单位混淆**：在填写单位时，要根据物体实际大小选择。例如：数学书厚约6毫米，而不是6厘米；马拉松长跑全程约42千米，而不是42米。\n\n2. **进率记错**：长度单位中，只有千米和米之间的进率是1000，其余相邻单位（米、分米、厘米、毫米）之间的进率都是10。质量单位中，吨和千克、千克和克之间的进率都是1000。\n\n3. **换算方向错误**：高级单位换低级单位要乘进率，低级单位换高级单位要除以进率。例如：5米 = 50分米（乘10），5000米 = 5千米（除以1000）。\n\n4. **计算时单位不统一**：在计算长度或质量时，如果单位不同，要先统一单位再计算。例如：1米 - 3分米，应先算1米 = 10分米，再算10 - 3 = 7分米。\n\n## 小结\n\n本单元我们认识了四个新的单位：毫米、分米、千米和吨。\n\n- 毫米、分米、千米都是长度单位，它们与米、厘米的关系是：\n\n$$1\\text{千米}=1000\\text{米},\\quad 1\\text{米}=10\\text{分米},\\quad 1\\text{分米}=10\\text{厘米},\\quad 1\\text{厘米}=10\\text{毫米}$$\n\n- 吨是质量单位，与千克的关系是：\n\n$$1\\text{吨}=1000\\text{千克}$$\n\n在解决实际问题时，我们要根据物体的长度或质量，选择合适的单位，并正确进行单位换算。同时，估算也是生活中常用的方法，比如估计从家到学校的距离，可以用步数、时间或站数来推算。	["\\u8ba4\\u8bc6\\u957f\\u5ea6\\u5355\\u4f4d\\u6beb\\u7c73\\u3001\\u5206\\u7c73\\u3001\\u5343\\u7c73\\uff0c\\u77e5\\u90531\\u5398\\u7c73=10\\u6beb\\u7c73\\u30011\\u5206\\u7c73=10\\u5398\\u7c73\\u30011\\u7c73=10\\u5206\\u7c73\\u30011\\u5343\\u7c73=1000\\u7c73\\uff0c\\u80fd\\u8fdb\\u884c\\u7b80\\u5355\\u7684\\u5355\\u4f4d\\u6362\\u7b97\\u3002", "\\u8ba4\\u8bc6\\u8d28\\u91cf\\u5355\\u4f4d\\u5428\\uff0c\\u77e5\\u90531\\u5428=1000\\u5343\\u514b\\uff0c\\u80fd\\u8fdb\\u884c\\u5428\\u4e0e\\u5343\\u514b\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\u3002", "\\u80fd\\u6839\\u636e\\u7269\\u4f53\\u7684\\u5b9e\\u9645\\u957f\\u5ea6\\u6216\\u8d28\\u91cf\\uff0c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u5355\\u4f4d\\u8fdb\\u884c\\u63cf\\u8ff0\\u3002", "\\u80fd\\u8fd0\\u7528\\u957f\\u5ea6\\u548c\\u8d28\\u91cf\\u5355\\u4f4d\\u7684\\u77e5\\u8bc6\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u5b9e\\u9645\\u95ee\\u9898\\uff0c\\u5e76\\u8fdb\\u884c\\u4f30\\u7b97\\u3002"]	["\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c73=10\\u6beb\\u7c73", "\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c73=10\\u5398\\u7c73\\u30011\\u7c73=10\\u5206\\u7c73", "\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c73=1000\\u7c73", "\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5428=1000\\u5343\\u514b", "\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5", "\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5", "\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d", "\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d"]	["\\u7528\\u624b\\u52bf\\u8868\\u793a1\\u6beb\\u7c73\\u30011\\u5206\\u7c73\\u30011\\u7c73\\u7684\\u957f\\u5ea6\\uff0c\\u611f\\u53d7\\u8fd9\\u4e9b\\u5355\\u4f4d\\u7684\\u5b9e\\u9645\\u5927\\u5c0f\\u3002", "\\u6d4b\\u91cf\\u6570\\u5b66\\u4e66\\u7684\\u957f\\u3001\\u5bbd\\u548c\\u539a\\uff0c\\u5206\\u522b\\u7528\\u5398\\u7c73\\u548c\\u6beb\\u7c73\\u4f5c\\u5355\\u4f4d\\u8bb0\\u5f55\\u3002", "\\u5230\\u64cd\\u573a\\u4e0a\\u8d70100\\u7c73\\uff0c\\u611f\\u53d7100\\u7c73\\u6709\\u591a\\u957f\\uff0c\\u518d\\u63a8\\u7b971\\u5343\\u7c73\\u6709\\u591a\\u8fdc\\u3002", "\\u8c03\\u67e5\\u751f\\u6d3b\\u4e2d\\u7528\\u5428\\u4f5c\\u5355\\u4f4d\\u7684\\u7269\\u54c1\\uff0c\\u5982\\u5361\\u8f66\\u8f7d\\u91cd\\u3001\\u5927\\u8c61\\u4f53\\u91cd\\u7b49\\u3002", "\\u5b8c\\u6210\\u5355\\u4f4d\\u6362\\u7b97\\u7ec3\\u4e60\\uff0c\\u59823\\u5398\\u7c73=\\uff08 \\uff09\\u6beb\\u7c73\\uff0c4\\u5428=\\uff08 \\uff09\\u5343\\u514b\\u3002"]	45	3	2026-08-13 11:05:10.775878	2026-08-13 11:05:10.775882
a65cc19d-0dff-4f57-8f82-5536b174fdc6	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch4	万以内的加法和减法（二）	本讲学习三位数加、减三位数的笔算方法，重点掌握连续进位加法和连续退位减法，并能用交换加数位置或差加减数的方法进行验算。	## 学习导入\n\n同学们，我们已经学会了两位数加、减两位数的笔算，也学会了整百、整十数的加减法。今天，我们要把这些本领用到更大的数上——万以内的数。比如，湿地公园里生活着许多动物，鸟类有271种，爬行类有122种，哺乳类有31种。要知道鸟类和爬行类一共有多少种，就需要计算 $271+122$。像这样三位数加三位数，该怎样列竖式计算呢？这就是我们今天要学习的内容。\n\n## 核心定义与定理\n\n### 三位数加法笔算\n\n**方法**：列竖式时，相同数位对齐，从个位加起。哪一位上的数相加满十，就要向前一位进1。\n\n例如：计算 $271+122$。\n\n竖式如下：\n\n$$\\begin{array}{r} 2\\,7\\,1 +\\,1\\,2\\,2 \\hline 3\\,9\\,3 \\end{array}$$\n\n从个位加起：$1+2=3$，在个位写3；十位：$7+2=9$，在十位写9；百位：$2+1=3$，在百位写3。所以 $271+122=393$。\n\n### 连续进位加法\n\n当某一位上的数相加满十时，要向前一位进1，如果前一位也满十，还要继续进位，这就是连续进位。\n\n例如：计算 $271+903$。\n\n竖式如下：\n\n$$\\begin{array}{r} 2\\,7\\,1 +\\,9\\,0\\,3 \\hline 1\\,1\\,7\\,4 \\end{array}$$\n\n从个位加起：$1+3=4$，个位写4；十位：$7+0=7$，十位写7；百位：$2+9=11$，满十向千位进1，百位写1，千位写1。所以 $271+903=1174$。\n\n**注意**：进位的“1”要写在横线上方，并且要记得加上进位来的数。\n\n### 三位数减法笔算\n\n**方法**：列竖式时，相同数位对齐，从个位减起。哪一位上的数不够减，就从前一位退1当10，和本位上的数相加后再减。\n\n例如：计算 $435-86$。\n\n竖式如下：\n\n$$\\begin{array}{r} 4\\,3\\,5 -\\,\\phantom{0}8\\,6 \\hline 3\\,4\\,9 \\end{array}$$\n\n从个位减起：$5-6$ 不够减，从十位退1当10，$15-6=9$，个位写9；十位上原来3退1后剩2，$2-8$ 不够减，再从百位退1当10，$12-8=4$，十位写4；百位上4退1后剩3，直接写3。所以 $435-86=349$。\n\n### 连续退位减法\n\n当某一位不够减，需要从前一位退1，而前一位也不够退时，就要连续退位。\n\n例如：计算 $403-158$。\n\n竖式如下：\n\n$$\\begin{array}{r} 4\\,0\\,3 -\\,1\\,5\\,8 \\hline 2\\,4\\,5 \\end{array}$$\n\n从个位减起：$3-8$ 不够减，从十位退1，但十位是0，所以先从百位退1当10到十位，十位再退1给个位，个位变成 $13-8=5$；十位原来0，从百位退1后变成10，再退1给个位后剩9，$9-5=4$；百位4退1后剩3，$3-1=2$。所以 $403-158=245$。\n\n**注意**：连续退位时，要一步一步退，不能漏掉。\n\n## 典型分布/公式\n\n本讲没有复杂的公式，但有一个重要的关系式：\n\n$$\\text{加数}+\\text{加数}=\\text{和}$$\\text{被减数}-\\text{减数}=\\text{差}$$\n\n利用这些关系可以进行验算。\n\n## 例题思路\n\n**例1**：某湿地公园有鸟类271种，爬行类122种，鸟类和爬行类一共有多少种？\n\n**思路**：求一共，用加法。列式 $271+122$，列竖式计算，相同数位对齐，从个位加起，得到393。\n\n**例2**：某湿地公园有鸟类271种，哺乳类31种，鸟类比哺乳类多多少种？\n\n**思路**：求一个数比另一个数多多少，用减法。列式 $271-31$，列竖式计算，从个位减起，得到240。\n\n**例3**：验算 $271+122=393$。\n\n**思路**：用交换加数位置的方法验算，即计算 $122+271$，结果也是393，说明计算正确。也可以用和减去一个加数，看是否等于另一个加数。\n\n## 易错点\n\n1. **相同数位没有对齐**：列竖式时，个位对个位，十位对十位，百位对百位，不能把数字写错位置。\n2. **忘记加进位1**：在加法中，哪一位满十进1，计算下一位时一定要加上这个1。例如 $271+903$，百位 $2+9=11$，要记得写1进1，千位写1。\n3. **退位时忘记减1**：在减法中，从某一位退1后，这一位上的数要减1再继续计算。例如 $403-158$，十位从百位退1后变成10，再退1给个位后剩9，不能直接用10减5。\n4. **连续退位时漏步**：像 $403-158$ 这样的题，个位不够减，十位是0，需要先从百位退1，再一步一步退，不能跳步。\n\n## 小结\n\n今天我们学习了三位数加、减三位数的笔算方法，关键是要做到：\n\n- 相同数位对齐，从个位算起。\n- 加法满十进1，减法不够退1当10。\n- 连续进位、退位时要细心，不要漏加进位1或漏减退位1。\n- 验算可以帮助我们检查计算是否正确。\n\n同学们，只要多练习，就能熟练掌握这些方法，解决生活中的许多实际问题。	["\\u80fd\\u6b63\\u786e\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u4e09\\u4f4d\\u6570\\u52a0\\u4e09\\u4f4d\\u6570\\uff08\\u5305\\u62ec\\u8fde\\u7eed\\u8fdb\\u4f4d\\uff09", "\\u80fd\\u6b63\\u786e\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u4e09\\u4f4d\\u6570\\u51cf\\u4e09\\u4f4d\\u6570\\uff08\\u5305\\u62ec\\u8fde\\u7eed\\u9000\\u4f4d\\uff09", "\\u4f1a\\u7528\\u4ea4\\u6362\\u52a0\\u6570\\u4f4d\\u7f6e\\u6216\\u5dee\\u52a0\\u51cf\\u6570\\u7684\\u65b9\\u6cd5\\u9a8c\\u7b97\\u52a0\\u51cf\\u6cd5"]	["\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5", "\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5", "\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5", "\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5", "\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5"]	["\\u7528\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u8bfe\\u672c\\u4e2d\\u7684\\u4f8b\\u9898\\uff0c\\u5e76\\u4e92\\u76f8\\u68c0\\u67e5", "\\u5c0f\\u7ec4\\u8ba8\\u8bba\\uff1a\\u8ba1\\u7b97\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u8981\\u6ce8\\u610f\\u4ec0\\u4e48", "\\u5b8c\\u6210\\u8bfe\\u540e\\u7ec3\\u4e60\\u4e2d\\u7684\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u9898\\uff0c\\u5e76\\u9a8c\\u7b97"]	45	4	2026-08-13 11:05:10.779127	2026-08-13 11:05:10.779131
371863dc-3ad7-4aaf-b051-32da8e9623ea	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch5	倍的认识	本章通过具体情境帮助学生建立“倍”的概念，理解“一个数是另一个数的几倍”用除法计算，以及“一个数的几倍是多少”用乘法计算，并能解决简单的实际问题。	## 学习导入\n\n同学们，在日常生活和游戏中，我们经常需要比较两个数量的多少。除了用“多几个”“少几个”来描述，还有一种非常重要的比较方法，那就是用“倍”来描述。比如，小明有2支铅笔，小红有6支铅笔，我们就可以说小红的铅笔支数是小明的3倍。今天，我们就一起来认识“倍”，学会用“倍”来比较数量。\n\n## 核心定义与定理\n\n### 1. 认识“倍”\n\n“倍”表示两个数量之间的关系。当两个数量比较时，把一个数量看作1份，另一个数量有这样的几份，就说另一个数量是这个数量的几倍。\n\n例如：有2根胡萝卜，有6根白萝卜。把2根胡萝卜看作1份，6根白萝卜可以分成3份，每份2根，所以白萝卜的根数是胡萝卜的3倍。\n\n我们可以用图来表示：\n\n$$\\begin{array}{c} \\text{胡萝卜：} \\circ \\circ \\text{白萝卜：} \\circ \\circ \\quad \\circ \\circ \\quad \\circ \\circ \\end{array}$$\n\n从图中可以清楚地看出，白萝卜有3个“2根”，所以白萝卜的根数是胡萝卜的3倍。\n\n### 2. 求一个数是另一个数的几倍\n\n已知两个数，求一个数是另一个数的几倍，就是看这个数里面有几个另一个数，用除法计算。\n\n例如：扫地的有4人，擦桌椅的有12人。擦桌椅的人数是扫地的几倍？\n\n把扫地的人数看作1份（4人），擦桌椅的人数12人里面有几个4人？\n\n$$12 \\div 4 = 3$$\n\n所以擦桌椅的人数是扫地的3倍。\n\n注意：“倍”不是单位，它表示两个数量之间的关系，所以得数后面不写单位名称。\n\n### 3. 求一个数的几倍是多少\n\n已知一个数，求它的几倍是多少，就是求几个这样的数相加的和，用乘法计算。\n\n例如：第一行摆5根小棒，第二行摆的是第一行的4倍。第二行应摆多少根小棒？\n\n第二行摆4个5根，即\n\n$$5 \\times 4 = 20$$\n\n所以第二行应摆20根小棒。\n\n## 典型例题思路\n\n### 例1：求一个数是另一个数的几倍\n\n题目：刘奶奶家养了5只黑山羊，25只白山羊。白山羊的只数是黑山羊的几倍？\n\n思路：把黑山羊的只数看作1份（5只），看白山羊的只数25里面有几个5。\n\n解答：\n\n$$25 \\div 5 = 5$$\n\n答：白山羊的只数是黑山羊的5倍。\n\n### 例2：求一个数的几倍是多少\n\n题目：教室里有6盆花，又搬来一些花，现在花的盆数是原来的3倍。现在有多少盆花？\n\n思路：求现在花的盆数，就是求6盆的3倍是多少，也就是3个6是多少。\n\n解答：\n\n$$6 \\times 3 = 18$$\n\n答：现在有18盆花。\n\n## 易错点\n\n1. **“倍”不是单位**：在求“一个数是另一个数的几倍”时，得数后面不能写“倍”字作为单位。例如，$12 \\div 4 = 3$，不能写成“3倍人”。\n\n2. **分清谁是谁的几倍**：在解决问题时，要找准把谁看作1份。例如，“白山羊的只数是黑山羊的5倍”，是把黑山羊的只数看作1份。如果反过来问“黑山羊的只数是白山羊的几分之几”，那就不是本章内容了，但要注意区分。\n\n3. **乘法和除法的选择**：求“一个数是另一个数的几倍”用除法；求“一个数的几倍是多少”用乘法。不要混淆。\n\n## 小结\n\n通过本节课的学习，我们认识了“倍”的概念，知道了“倍”表示两个数量之间的关系。求一个数是另一个数的几倍，用除法计算；求一个数的几倍是多少，用乘法计算。在解决实际问题时，要仔细分析题意，找准数量关系，正确选择运算方法。	["\\u80fd\\u7ed3\\u5408\\u5177\\u4f53\\u60c5\\u5883\\u7406\\u89e3\\u201c\\u500d\\u201d\\u7684\\u542b\\u4e49\\uff0c\\u80fd\\u7528\\u201c\\u500d\\u201d\\u63cf\\u8ff0\\u4e24\\u4e2a\\u6570\\u91cf\\u7684\\u5173\\u7cfb\\u3002", "\\u80fd\\u6b63\\u786e\\u8ba1\\u7b97\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u7684\\u95ee\\u9898\\uff08\\u7528\\u9664\\u6cd5\\uff09\\u3002", "\\u80fd\\u6b63\\u786e\\u8ba1\\u7b97\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u7684\\u95ee\\u9898\\uff08\\u7528\\u4e58\\u6cd5\\uff09\\u3002", "\\u80fd\\u8fd0\\u7528\\u201c\\u500d\\u201d\\u7684\\u77e5\\u8bc6\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u5b9e\\u9645\\u95ee\\u9898\\u3002"]	["\\u500d\\u7684\\u6982\\u5ff5", "\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d", "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11"]	["\\u7528\\u5c0f\\u68d2\\u6216\\u5706\\u7247\\u6446\\u4e00\\u6446\\uff0c\\u8868\\u793a\\u4e24\\u4e2a\\u6570\\u91cf\\u7684\\u500d\\u6570\\u5173\\u7cfb\\u3002", "\\u5bfb\\u627e\\u751f\\u6d3b\\u4e2d\\u7684\\u500d\\u6570\\u5173\\u7cfb\\uff0c\\u4f8b\\u5982\\uff1a\\u7238\\u7238\\u7684\\u5e74\\u9f84\\u662f\\u5b69\\u5b50\\u7684\\u51e0\\u500d\\u3002", "\\u5b8c\\u6210\\u8bfe\\u672c\\u4e2d\\u7684\\u201c\\u505a\\u4e00\\u505a\\u201d\\u548c\\u7ec3\\u4e60\\uff0c\\u5de9\\u56fa\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"]	45	5	2026-08-13 11:05:10.781924	2026-08-13 11:05:10.781928
901c0286-a8ed-4314-87cc-a93c63cd633d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch6	多位数乘一位数	本讲围绕多位数乘一位数展开，从口算整十、整百、整千数乘一位数入手，过渡到笔算乘法，重点掌握从个位乘起、满几十向前一位进几的竖式计算方法，并理解0乘任何数都得0的规律，同时学会用估算解决实际问题。	## 学习导入\n\n同学们，我们已经学会了表内乘法，比如 $3 \\times 4 = 12$。那么，如果遇到像 $23 \\times 3$ 这样的算式，你还会算吗？今天我们就来学习“多位数乘一位数”，掌握它的口算和笔算方法，还要学会用估算解决生活中的问题。\n\n## 核心定义与定理\n\n### 1. 口算乘法\n\n**整十、整百、整千数乘一位数**：先把整十、整百、整千数看成几个十、几个百、几个千，再用表内乘法计算。\n\n例如：$20 \\times 3$，把20看成2个十，$2 \\times 3 = 6$，所以 $20 \\times 3 = 60$。\n\n**两位数乘一位数（不进位）**：把两位数拆成整十数和一位数，分别乘一位数后相加。\n\n例如：$23 \\times 3$，把23拆成20和3，先算 $20 \\times 3 = 60$，再算 $3 \\times 3 = 9$，最后 $60 + 9 = 69$。\n\n### 2. 笔算乘法\n\n**多位数乘一位数（不进位）**：用竖式计算，从个位乘起，用一位数依次去乘多位数的每一位，乘到哪一位，积就写在那一位下面。\n\n例如：$123 \\times 2$，竖式为：\n\n$$\\begin{array}{r}\n 123 \n\\times \\quad 2 \n\\hline\n 246\n\\end{array}$$\n\n**多位数乘一位数（进位）**：哪一位上乘得的积满几十，就向前一位进几。\n\n例如：$16 \\times 3$，竖式为：\n\n$$\\begin{array}{r}\n 16 \n\\times \\quad 3 \n\\hline\n 48\n\\end{array}$$\n\n计算过程：个位 $6 \\times 3 = 18$，写8向十位进1；十位 $1 \\times 3 = 3$，再加进位的1得4，所以结果是48。\n\n### 3. 0的乘法\n\n**0和任何数相乘都得0**。例如：$0 \\times 5 = 0$，$7 \\times 0 = 0$。\n\n**中间或末尾有0的多位数乘一位数**：例如 $102 \\times 3$，竖式计算时，十位上是0，$0 \\times 3 = 0$，所以十位写0。\n\n$$\\begin{array}{r}\n 102 \n\\times \\quad 3 \n\\hline\n 306\n\\end{array}$$\n\n### 4. 估算\n\n**估算方法**：把多位数看成与它接近的整十、整百数，再与一位数相乘，得到大约的结果。\n\n例如：$29 \\times 4$，把29看成30，$30 \\times 4 = 120$，所以 $29 \\times 4$ 大约等于120。\n\n## 典型分布/公式\n\n**口算公式**：\n\n- 整十数乘一位数：$a \\times 10 \\times b = (a \\times b) \\times 10$\n- 整百数乘一位数：$a \\times 100 \\times b = (a \\times b) \\times 100$\n- 整千数乘一位数：$a \\times 1000 \\times b = (a \\times b) \\times 1000$\n\n**笔算规则**：\n\n- 从个位乘起，用一位数依次乘多位数的每一位。\n- 哪一位上乘得的积满几十，就向前一位进几。\n\n**0的乘法**：$0 \\times a = 0$（$a$ 为任何数）\n\n## 例题思路\n\n**例1**：口算 $30 \\times 4$。\n\n思路：把30看成3个十，$3 \\times 4 = 12$，所以 $30 \\times 4 = 120$。\n\n**例2**：笔算 $24 \\times 3$。\n\n思路：列竖式，从个位乘起：\n\n$$\\begin{array}{r}\n 24 \n\\times \\quad 3 \n\\hline\n 72\n\\end{array}$$\n\n个位 $4 \\times 3 = 12$，写2向十位进1；十位 $2 \\times 3 = 6$，再加进位的1得7，所以结果是72。\n\n**例3**：估算 $198 \\times 5$。\n\n思路：把198看成200，$200 \\times 5 = 1000$，所以 $198 \\times 5$ 大约等于1000。\n\n## 易错点\n\n1. **忘记进位**：在笔算进位乘法时，个位满十要向十位进1，但有时学生会忘记加进位的数。例如计算 $18 \\times 4$，个位 $8 \\times 4 = 32$，写2进3，十位 $1 \\times 4 = 4$，再加3得7，结果是72，不能写成42。\n\n2. **0的乘法**：0乘任何数都得0，但有时学生误以为0乘任何数都得原数。例如 $0 \\times 5 = 0$，不是5。\n\n3. **估算时忽略进位**：估算时，把多位数看成整十整百数后，直接相乘，不要忘记进位。例如 $39 \\times 4$，把39看成40，$40 \\times 4 = 160$，所以结果大约是160，而不是120。\n\n## 小结\n\n本节课我们学习了多位数乘一位数的口算和笔算方法，掌握了0的乘法规律，并学会了用估算解决实际问题。计算时要注意从个位乘起，满几十进几，特别是0的乘法不能出错。多练习，就能算得又快又对。	["\\u80fd\\u6b63\\u786e\\u53e3\\u7b97\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u3002", "\\u80fd\\u6b63\\u786e\\u7b14\\u7b97\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\uff08\\u4e0d\\u8fdb\\u4f4d\\u548c\\u8fdb\\u4f4d\\uff09\\u3002", "\\u7406\\u89e30\\u548c\\u4efb\\u4f55\\u6570\\u76f8\\u4e58\\u90fd\\u5f970\\uff0c\\u5e76\\u80fd\\u6b63\\u786e\\u8ba1\\u7b97\\u3002", "\\u80fd\\u8fd0\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u5b9e\\u9645\\u95ee\\u9898\\u3002"]	["\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5", "\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0\\uff09", "0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970", "\\u4f30\\u7b97\\u65b9\\u6cd5\\uff08\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570\\uff09"]	["\\u53e3\\u7b97\\u7ec3\\u4e60\\uff1a\\u7ed9\\u51fa\\u6574\\u5341\\u3001\\u6574\\u767e\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b97\\u5f0f\\uff0c\\u5feb\\u901f\\u8bf4\\u51fa\\u7ed3\\u679c\\u3002", "\\u7b14\\u7b97\\u7ec3\\u4e60\\uff1a\\u7528\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\uff0c\\u5e76\\u4e92\\u76f8\\u68c0\\u67e5\\u3002", "\\u4f30\\u7b97\\u7ec3\\u4e60\\uff1a\\u4f30\\u8ba1\\u751f\\u6d3b\\u4e2d\\u7269\\u54c1\\u7684\\u603b\\u4ef7\\uff0c\\u5982\\u4e704\\u672c\\u5355\\u4ef7\\u7ea69\\u5143\\u7684\\u4e66\\uff0c\\u5927\\u7ea6\\u9700\\u8981\\u591a\\u5c11\\u94b1\\u3002"]	45	6	2026-08-13 11:05:10.784571	2026-08-13 11:05:10.784574
adc8748c-0b78-4b5b-b809-0d4c88f75fc3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch7	长方形和正方形	本章认识四边形、长方形和正方形的特征，理解周长的含义，并掌握长方形和正方形周长的计算方法。	## 学习导入\n\n同学们，在我们的生活中，到处都有图形。比如，教室里的黑板、窗户、书本的封面，它们都是什么形状呢？今天，我们就来认识一类重要的图形——四边形，并重点研究其中的长方形和正方形。我们还要学会计算它们的周长，这样就能知道给相框镶一圈木条需要多长，或者给花坛围一圈篱笆需要多少材料了。\n\n## 核心定义与定理\n\n### 1. 四边形的特征\n\n**定义：** 由4条线段首尾相接围成的封闭图形叫做四边形。\n\n四边形有4条直的边和4个角。例如，长方形、正方形、平行四边形、梯形等都是四边形。\n\n**注意：** 四边形必须是封闭的，而且边是直的。如果图形有弯曲的边，或者没有封闭，就不是四边形。\n\n### 2. 长方形和正方形的特征\n\n**长方形：** 对边相等，4个角都是直角。通常把较长的边叫做长，较短的边叫做宽。\n\n**正方形：** 4条边都相等，4个角都是直角。每条边的长叫做边长。\n\n**关系：** 正方形是特殊的长方形，因为正方形也满足长方形的所有特征（对边相等、4个直角），但正方形还要求4条边都相等。\n\n### 3. 周长的概念\n\n**定义：** 封闭图形一周的长度，就是它的周长。\n\n例如，用绳子绕树叶边缘一圈，绳子的长度就是树叶的周长。\n\n**注意：** 只有封闭图形才有周长。\n\n### 4. 长方形和正方形的周长公式\n\n**长方形的周长：** 长方形有两条长和两条宽，所以周长等于长加宽的和再乘2。\n\n$$\\text{长方形的周长} = (\\text{长} + \\text{宽}) \\times 2$$\n\n如果用字母表示：$C = 2(a + b)$，其中 $a$ 是长，$b$ 是宽。\n\n**正方形的周长：** 正方形4条边都相等，所以周长等于边长乘4。\n\n$$\\text{正方形的周长} = \\text{边长} \\times 4$$\n\n如果用字母表示：$C = 4a$，其中 $a$ 是边长。\n\n## 典型公式与推导\n\n为什么长方形的周长公式是 $(长+宽)\\times 2$ 呢？我们来看一个例子：一个长方形，长是6厘米，宽是4厘米。它的周长就是两条长加两条宽：$6+6+4+4=20$（厘米）。也可以先算一条长和一条宽的和：$6+4=10$（厘米），再乘2：$10\\times 2=20$（厘米）。所以公式就是 $(长+宽)\\times 2$。\n\n正方形的周长公式推导类似：因为4条边相等，所以周长就是边长重复加4次，即边长乘4。\n\n## 例题思路\n\n**例1：** 一个长方形花坛，长是8米，宽是5米。花坛的周长是多少米？\n\n**思路：** 已知长和宽，求周长。根据公式：\n\n$$(8+5)\\times 2 = 13\\times 2 = 26 \\text{（米）}$$\n\n答：花坛的周长是26米。\n\n**例2：** 一个正方形手帕，边长是2分米。手帕的周长是多少分米？\n\n**思路：** 已知边长，求周长。根据公式：\n\n$$2\\times 4 = 8 \\text{（分米）}$$\n\n答：手帕的周长是8分米。\n\n**例3：** 用一根长20厘米的铁丝围成一个正方形，这个正方形的边长是多少厘米？\n\n**思路：** 铁丝的长度就是正方形的周长。已知周长求边长，用周长除以4：\n\n$$20 \\div 4 = 5 \\text{（厘米）}$$\n\n答：这个正方形的边长是5厘米。\n\n## 易错点\n\n1. **周长是长度，要用长度单位**，如厘米、米等，不要写成面积单位。\n2. **计算长方形周长时，不要忘记乘2**。有些同学只算了长加宽，就当作周长了。\n3. **区分长方形和正方形**：正方形是特殊的长方形，但长方形不一定有4条边都相等。\n4. **求周长时，要先看图形是否封闭**。不封闭的图形没有周长。\n\n## 小结\n\n今天我们学习了四边形，知道了长方形和正方形的特征：长方形对边相等，正方形四条边都相等，它们都有4个直角。我们还学会了计算周长：长方形的周长是 $(长+宽)\\times 2$，正方形的周长是 $边长\\times 4$。这些知识在生活中很有用，比如计算围栏的长度、相框的边框长度等。同学们要多练习，就能熟练掌握啦！	["\\u80fd\\u8fa8\\u8ba4\\u56db\\u8fb9\\u5f62\\uff0c\\u5e76\\u8bf4\\u51fa\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81\\u3002", "\\u80fd\\u8bf4\\u51fa\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81\\uff0c\\u5e76\\u533a\\u5206\\u5b83\\u4eec\\u3002", "\\u7406\\u89e3\\u5468\\u957f\\u7684\\u542b\\u4e49\\uff0c\\u80fd\\u6307\\u51fa\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u3002", "\\u638c\\u63e1\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f\\u516c\\u5f0f\\uff0c\\u5e76\\u80fd\\u6b63\\u786e\\u8ba1\\u7b97\\u3002", "\\u80fd\\u8fd0\\u7528\\u5468\\u957f\\u516c\\u5f0f\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u5b9e\\u9645\\u95ee\\u9898\\u3002"]	["\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81", "\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81", "\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81", "\\u5468\\u957f\\u7684\\u6982\\u5ff5", "\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f", "\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f"]	["\\u627e\\u4e00\\u627e\\u6559\\u5ba4\\u91cc\\u7684\\u56db\\u8fb9\\u5f62\\uff0c\\u5e76\\u6307\\u51fa\\u5b83\\u4eec\\u7684\\u8fb9\\u548c\\u89d2\\u3002", "\\u7528\\u7eb8\\u6298\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\uff0c\\u5e76\\u8bf4\\u660e\\u4e3a\\u4ec0\\u4e48\\u5b83\\u662f\\u6b63\\u65b9\\u5f62\\u3002", "\\u6d4b\\u91cf\\u6570\\u5b66\\u4e66\\u5c01\\u9762\\u7684\\u957f\\u548c\\u5bbd\\uff0c\\u8ba1\\u7b97\\u5b83\\u7684\\u5468\\u957f\\u3002", "\\u7528\\u7ef3\\u5b50\\u56f4\\u4e00\\u56f4\\u81ea\\u5df1\\u7684\\u6587\\u5177\\u76d2\\uff0c\\u611f\\u53d7\\u5468\\u957f\\u3002"]	45	7	2026-08-13 11:05:10.786735	2026-08-13 11:05:10.786739
67e09a10-dd57-4d13-8dae-5eff4558f27c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch8	分数的初步认识	本章从“分月饼”等生活情境引入，认识几分之一和几分之几，理解分数的含义，学会比较同分母分数的大小，并能进行同分母分数的简单加减计算。	## 学习导入\n\n同学们，在正式学习分数之前，我们先来分一分东西。\n\n把1个月饼平均分给2个小朋友，每人分得多少？\n\n每人分得“一半”。“一半”用数怎么表示呢？\n\n今天我们就来认识一种新的数——分数。\n\n## 核心定义与定理\n\n### 1. 几分之一\n\n把一个月饼平均分成2份，每份是它的二分之一，写作 $\\frac{1}{2}$。\n\n像 $\\frac{1}{2}$ 这样的数就是分数。\n\n**定义**：把一个物体或图形平均分成若干份，表示其中1份的数，叫做几分之一。\n\n例如：\n\n- 把一个月饼平均分成4份，每份是它的四分之一，写作 $\\frac{1}{4}$。\n- 把一个圆平均分成3份，每份是它的三分之一，写作 $\\frac{1}{3}$。\n\n**分数各部分的名称**：\n\n在分数 $\\frac{1}{3}$ 中，中间的横线叫做分数线，表示平均分；分数线下面的数叫做分母，表示平均分成的份数；分数线上面的数叫做分子，表示所取的份数。\n\n例如：$\\frac{1}{3}$ 读作三分之一，其中1是分子，3是分母。\n\n### 2. 几分之几\n\n把1分米长的彩条平均分成10份，每份是它的 $\\frac{1}{10}$。\n\n这样的3份是3个 $\\frac{1}{10}$，就是它的 $\\frac{3}{10}$。\n\n**定义**：把一个物体或图形平均分成若干份，表示其中几份的数，叫做几分之几。\n\n例如：\n\n- 把一张正方形纸平均分成4份，涂色部分占3份，涂色部分是它的 $\\frac{3}{4}$。\n- 把一条线段平均分成5份，取其中2份，就是它的 $\\frac{2}{5}$。\n\n像 $\\frac{3}{4}$、$\\frac{2}{5}$、$\\frac{7}{10}$ 这样的数，也都是分数。\n\n### 3. 分数的大小比较\n\n**同分母分数比较大小**：分母相同，分子越大，分数就越大。\n\n例如：$\\frac{3}{4} > \\frac{1}{4}$，因为 $\\frac{3}{4}$ 表示4份中的3份，而 $\\frac{1}{4}$ 表示4份中的1份，3份比1份多。\n\n**分子是1的分数比较大小**：分子相同（都是1），分母越大，分数反而越小。\n\n例如：$\\frac{1}{2} > \\frac{1}{3}$，因为把同一个物体平均分成2份，每份比平均分成3份的每份要大。\n\n### 4. 分数的简单计算\n\n**同分母分数相加**：分母不变，分子相加。\n\n例如：$\\frac{2}{5} + \\frac{1}{5} = \\frac{3}{5}$。\n\n**同分母分数相减**：分母不变，分子相减。\n\n例如：$\\frac{5}{7} - \\frac{2}{7} = \\frac{3}{7}$。\n\n**1减去一个分数**：把1写成与减数分母相同的分数，再进行计算。\n\n例如：$1 - \\frac{1}{4} = \\frac{4}{4} - \\frac{1}{4} = \\frac{3}{4}$。\n\n## 典型例题思路\n\n**例1**：把一块蛋糕平均分成8块，小明吃了3块，小红吃了2块。\n\n（1）小明吃了这块蛋糕的几分之几？\n\n（2）小红吃了这块蛋糕的几分之几？\n\n（3）他们一共吃了这块蛋糕的几分之几？\n\n**思路**：\n\n（1）平均分成8块，每块是 $\\frac{1}{8}$，小明吃了3块，就是3个 $\\frac{1}{8}$，即 $\\frac{3}{8}$。\n\n（2）小红吃了2块，就是2个 $\\frac{1}{8}$，即 $\\frac{2}{8}$。\n\n（3）一共吃了 $\\frac{3}{8} + \\frac{2}{8} = \\frac{5}{8}$。\n\n**例2**：比较 $\\frac{1}{6}$ 和 $\\frac{1}{4}$ 的大小。\n\n**思路**：分子都是1，分母6比4大，所以 $\\frac{1}{6}$ 比 $\\frac{1}{4}$ 小，即 $\\frac{1}{6} < \\frac{1}{4}$。\n\n**例3**：计算 $1 - \\frac{3}{5}$。\n\n**思路**：把1看作 $\\frac{5}{5}$，然后相减：$\\frac{5}{5} - \\frac{3}{5} = \\frac{2}{5}$。\n\n## 易错点\n\n1. **平均分**：分数必须在“平均分”的前提下讨论。例如，把圆分成两份，一份大一份小，就不能用分数表示。\n\n2. **分母和分子的含义**：分母表示平均分成的总份数，分子表示所取的份数。不能颠倒。\n\n3. **比较大小**：同分母分数比较大小看分子；分子是1的分数比较大小看分母，分母越大分数越小。不要混淆。\n\n4. **计算**：同分母分数相加减，分母不变，只把分子相加减。不要忘记分母。\n\n## 小结\n\n通过本单元的学习，我们认识了分数，知道了分数各部分的名称，理解了分数的含义，学会了比较分数的大小，并能进行简单的分数加减计算。分数在日常生活中有广泛的应用，比如分食物、测量等。	["\\u80fd\\u7ed3\\u5408\\u5177\\u4f53\\u60c5\\u5883\\u7406\\u89e3\\u5206\\u6570\\u7684\\u542b\\u4e49\\uff0c\\u8ba4\\u8bc6\\u51e0\\u5206\\u4e4b\\u4e00\\u548c\\u51e0\\u5206\\u4e4b\\u51e0\\u3002", "\\u4f1a\\u8bfb\\u5199\\u7b80\\u5355\\u7684\\u5206\\u6570\\uff0c\\u77e5\\u9053\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0\\u3002", "\\u80fd\\u6bd4\\u8f83\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u7684\\u5927\\u5c0f\\u4ee5\\u53ca\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u7684\\u5927\\u5c0f\\u3002", "\\u4f1a\\u8fdb\\u884c\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u7684\\u7b80\\u5355\\u52a0\\u51cf\\u8ba1\\u7b97\\u3002"]	["\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49", "\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49", "\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0", "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83", "\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83", "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5", "1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570"]	["\\u6298\\u4e00\\u6298\\uff1a\\u7528\\u6b63\\u65b9\\u5f62\\u7eb8\\u6298\\u51fa\\u5b83\\u7684\\u56db\\u5206\\u4e4b\\u4e00\\uff0c\\u5e76\\u6d82\\u8272\\u3002", "\\u5206\\u4e00\\u5206\\uff1a\\u628a\\u4e00\\u6839\\u7ef3\\u5b50\\u5e73\\u5747\\u5206\\u62105\\u6bb5\\uff0c\\u6307\\u51fa\\u5b83\\u7684\\u4e94\\u5206\\u4e4b\\u4e00\\u548c\\u4e94\\u5206\\u4e4b\\u4e09\\u3002", "\\u6bd4\\u4e00\\u6bd4\\uff1a\\u6bd4\\u8f83 $\\\\frac{1}{2}$ \\u548c $\\\\frac{1}{4}$ \\u7684\\u5927\\u5c0f\\uff0c\\u5e76\\u7528\\u56fe\\u5f62\\u8bf4\\u660e\\u3002", "\\u7b97\\u4e00\\u7b97\\uff1a\\u5b8c\\u6210\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u7684\\u52a0\\u51cf\\u6cd5\\u7ec3\\u4e60\\u3002"]	45	8	2026-08-13 11:05:10.789426	2026-08-13 11:05:10.78943
118e7370-104e-4a37-8c26-8a6ab0163063	c48eadf1-a564-4f86-9806-c3dfbadd04f8	ch9	数学广角—集合	本章通过集合图（韦恩图）解决简单的重叠问题，理解交集、并集的概念，学会用集合思想分析重复计数问题。	## 学习导入\n\n同学们，学校要举办跳绳和踢毽比赛了。三（1）班有9人参加跳绳，8人参加踢毽。如果问“参加这两项比赛的共有多少人？”你可能会说：$9+8=17$（人）。可是，老师统计了一下，参加比赛的一共只有14人。这是怎么回事呢？原来，有的同学两项比赛都参加了，他们被重复数了两次。\n\n生活中像这样“既……又……”的情况很多。比如：班级里既喜欢画画又喜欢唱歌的同学；既参加书法组又参加合唱队的同学。怎样清楚地表示出这些重复的人数，并且算出总人数呢？今天我们就来学习一种好方法——集合。\n\n## 核心定义与定理\n\n### 1. 集合与韦恩图\n\n把具有相同特点的事物放在一起，就组成了一个**集合**。比如“参加跳绳的同学”是一个集合，“参加踢毽的同学”是另一个集合。\n\n为了更清楚地看出两个集合之间的关系，我们可以用**韦恩图**（也叫集合图）来表示。\n\n比如，三（1）班参加跳绳和踢毽的学生名单如下：\n\n- 跳绳：杨明、陈东、刘红、李芳、王爱华、马超、丁旭、赵军、徐强\n- 踢毽：刘红、于丽、周晓、杨明、朱小东、李芳、陶伟、卢强\n\n我们发现：**刘红、杨明、李芳**既参加了跳绳，又参加了踢毽。\n\n用韦恩图表示：\n\n- 左边圈里写“只参加跳绳”的同学：陈东、王爱华、马超、丁旭、赵军、徐强（6人）\n- 右边圈里写“只参加踢毽”的同学：于丽、周晓、朱小东、陶伟、卢强（5人）\n- 中间重叠部分写“两项都参加”的同学：杨明、刘红、李芳（3人）\n\n### 2. 交集与并集\n\n两个集合重叠的部分叫做**交集**，表示同时属于两个集合的元素。比如“两项都参加的同学”就是跳绳集合和踢毽集合的交集。\n\n两个集合合在一起的所有元素叫做**并集**，表示属于任意一个集合的元素。比如“参加比赛的总人数”就是两个集合的并集。\n\n## 典型公式与计算\n\n在解决重叠问题时，我们常用下面的方法：\n\n$$\\text{总人数} = \\text{第一项人数} + \\text{第二项人数} - \\text{两项都参加的人数}$$\n\n为什么减去重复的人数呢？因为两项都参加的同学在相加时被数了两次，所以要减去一次。\n\n例如，跳绳9人，踢毽8人，两项都参加3人：\n\n$$9 + 8 - 3 = 14$$\n\n所以参加比赛的一共有14人。\n\n## 例题思路\n\n**例题**：三（2）班有18人参加数学兴趣小组，15人参加语文兴趣小组，其中两个小组都参加的有5人。三（2）班参加兴趣小组的一共有多少人？\n\n**思路**：\n\n1. 先算两个小组的人数总和：$18 + 15 = 33$（人）。\n2. 因为两个小组都参加的5人被重复计算了一次，所以要减去：$33 - 5 = 28$（人）。\n\n答：三（2）班参加兴趣小组的一共有28人。\n\n## 易错点\n\n1. **忘记减去重复的人数**：很多同学算出 $9+8=17$ 就结束了，但这样把重复的同学多算了一次。一定要找出“两项都参加”的人数，并减去。\n2. **找错重复人数**：要仔细看名单，把既在跳绳名单里又在踢毽名单里的同学都找出来，不能漏掉。\n3. **韦恩图中填错位置**：填写韦恩图时，中间重叠部分只能填“两项都参加”的人，不能把只参加一项的人填进去。\n\n## 小结\n\n今天我们学习了用韦恩图表示集合，理解了交集和并集的概念，并掌握了解决重叠问题的方法：\n\n$$\\text{总人数} = \\text{第一项人数} + \\text{第二项人数} - \\text{两项都参加的人数}$$\n\n以后遇到“既……又……”的问题，就可以用这个方法啦！	["\\u80fd\\u7528\\u97e6\\u6069\\u56fe\\u8868\\u793a\\u4e24\\u4e2a\\u96c6\\u5408\\u53ca\\u5176\\u4ea4\\u96c6\\u3001\\u5e76\\u96c6\\u3002", "\\u80fd\\u627e\\u51fa\\u91cd\\u590d\\u90e8\\u5206\\uff0c\\u5e76\\u7528\\u603b\\u4eba\\u6570=\\u4e24\\u9879\\u4eba\\u6570\\u4e4b\\u548c-\\u91cd\\u590d\\u4eba\\u6570\\u7684\\u65b9\\u6cd5\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u91cd\\u53e0\\u95ee\\u9898\\u3002", "\\u80fd\\u6839\\u636e\\u5177\\u4f53\\u60c5\\u5883\\uff0c\\u6b63\\u786e\\u5217\\u51fa\\u7b97\\u5f0f\\u5e76\\u89e3\\u7b54\\u3002"]	["\\u96c6\\u5408\\u4e0e\\u97e6\\u6069\\u56fe", "\\u4ea4\\u96c6\\u4e0e\\u5e76\\u96c6", "\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5"]	["\\u7528\\u97e6\\u6069\\u56fe\\u8868\\u793a\\u73ed\\u7ea7\\u53c2\\u52a0\\u8df3\\u7ef3\\u548c\\u8e22\\u6bfd\\u6bd4\\u8d5b\\u7684\\u60c5\\u51b5\\u3002", "\\u5b8c\\u6210\\u8bfe\\u672c\\u4e0a\\u7684\\u201c\\u505a\\u4e00\\u505a\\u201d\\uff0c\\u7528\\u96c6\\u5408\\u56fe\\u8868\\u793a\\u5e76\\u8ba1\\u7b97\\u3002", "\\u5c0f\\u7ec4\\u5408\\u4f5c\\uff0c\\u8c03\\u67e5\\u73ed\\u7ea7\\u4e2d\\u65e2\\u559c\\u6b22\\u753b\\u753b\\u53c8\\u559c\\u6b22\\u5531\\u6b4c\\u7684\\u4eba\\u6570\\uff0c\\u5e76\\u7528\\u96c6\\u5408\\u56fe\\u8868\\u793a\\u3002"]	45	9	2026-08-13 11:05:10.791214	2026-08-13 11:05:10.791217
\.


--
-- Data for Name: course_exercises; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.course_exercises (id, course_id, chapter_id, item_type, stem, options, answer_key, rubric, hints, difficulty, order_index, llm_generation_meta, created_at, updated_at) FROM stdin;
3c8d87fc-f5cb-4788-b38a-58981fa66fe7	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	计量很短的时间，常用（　）作单位。	[{"label": "A", "text": "\\u65f6", "is_correct": false}, {"label": "B", "text": "\\u5206", "is_correct": false}, {"label": "C", "text": "\\u79d2", "is_correct": true}, {"label": "D", "text": "\\u5929", "is_correct": false}]	"C"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u60f3\\u60f3\\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u4ec0\\u4e48\\u9488\\u3002"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u79d2\\u7684\\u8ba4\\u8bc6\\u3002\\u6559\\u6750\\u6307\\u51fa\\uff1a\\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002\\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002"}	2026-08-13 11:05:10.772066	2026-08-13 11:05:10.77207
49fba72c-cf3e-4878-843d-44672ec0466f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	1分＝（　）秒。	[{"label": "A", "text": "10", "is_correct": false}, {"label": "B", "text": "60", "is_correct": true}, {"label": "C", "text": "100", "is_correct": false}, {"label": "D", "text": "6", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5206\\u9488\\u8d701\\u5c0f\\u683c\\u662f1\\u5206\\uff0c\\u79d2\\u9488\\u6b63\\u597d\\u8d70\\u4e00\\u5708\\uff0c\\u662f60\\u79d2\\u3002"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\u30021\\u5206=60\\u79d2\\u3002"}	2026-08-13 11:05:10.772071	2026-08-13 11:05:10.772072
cc9e0af8-04d8-40c6-8189-5a2e48569670	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	小明从家到学校，出发时间是7:45，到达时间是8:05。小明在路上用了多长时间？	[{"label": "A", "text": "20\\u5206\\u949f", "is_correct": true}, {"label": "B", "text": "15\\u5206\\u949f", "is_correct": false}, {"label": "C", "text": "25\\u5206\\u949f", "is_correct": false}, {"label": "D", "text": "30\\u5206\\u949f", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u53ef\\u4ee5\\u7528\\u7ad6\\u5f0f\\u7b97\\uff0c\\u5206\\u949f\\u4e0d\\u591f\\u51cf\\u65f6\\u5411\\u5c0f\\u65f6\\u501f1\\u65f6\\u3002"]	2	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "8:05 - 7:45\\uff0c\\u5148\\u7b975\\u5206\\u4e0d\\u591f\\u51cf\\uff0c\\u5411\\u65f6\\u501f1\\u5c0f\\u65f6=60\\u5206\\uff0c60+5=65\\u5206\\uff0c65-45=20\\u5206\\uff0c\\u6240\\u4ee5\\u7ecf\\u8fc720\\u5206\\u949f\\u3002\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u3002"}	2026-08-13 11:05:10.772073	2026-08-13 11:05:10.772074
93eff161-eef7-4f7d-aa96-f6b137b7ca78	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	小明跑50米用了9秒，小刚用了8秒，小强用了10秒。他们三人中谁跑得最快？	[{"label": "A", "text": "\\u5c0f\\u660e", "is_correct": false}, {"label": "B", "text": "\\u5c0f\\u521a", "is_correct": true}, {"label": "C", "text": "\\u5c0f\\u5f3a", "is_correct": false}, {"label": "D", "text": "\\u4e09\\u4eba\\u4e00\\u6837\\u5feb", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u7528\\u65f6\\u8d8a\\u77ed\\uff0c\\u8dd1\\u5f97\\u8d8a\\u5feb\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8dd1\\u76f8\\u540c\\u7684\\u8def\\u7a0b\\uff0c\\u7528\\u7684\\u65f6\\u95f4\\u8d8a\\u77ed\\uff0c\\u8dd1\\u5f97\\u8d8a\\u5feb\\u3002\\u5c0f\\u521a\\u7528\\u65f68\\u79d2\\u6700\\u77ed\\uff0c\\u6240\\u4ee5\\u5c0f\\u521a\\u6700\\u5feb\\u3002\\u8003\\u67e5\\u79d2\\u7684\\u8ba4\\u8bc6\\u548c\\u6bd4\\u8f83\\u65f6\\u95f4\\u957f\\u77ed\\u3002"}	2026-08-13 11:05:10.772075	2026-08-13 11:05:10.772075
4eea1b6f-2100-49f3-a2fb-9bef33c72532	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	在○里填上“＞”“＜”或“＝”：140秒○2分，正确的结果是？	[{"label": "A", "text": "\\uff1e", "is_correct": false}, {"label": "B", "text": "\\uff1c", "is_correct": true}, {"label": "C", "text": "\\uff1d", "is_correct": false}, {"label": "D", "text": "\\u65e0\\u6cd5\\u6bd4\\u8f83", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u628a2\\u5206\\u5316\\u6210\\u79d2\\uff0c\\u518d\\u6bd4\\u8f83\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "2\\u5206=120\\u79d2\\uff0c140\\u79d2\\uff1e120\\u79d2\\uff0c\\u6240\\u4ee5140\\u79d2\\uff1e2\\u5206\\uff0c\\u9009\\u201c\\uff1e\\u201d\\u3002\\u4f46\\u6ce8\\u610f\\u9898\\u76ee\\u95ee\\u7684\\u662f\\u201c\\u6b63\\u786e\\u7684\\u7ed3\\u679c\\u201d\\uff0c\\u9009\\u9879A\\u662f\\u201c\\uff1e\\u201d\\uff0c\\u4f46\\u5b9e\\u9645\\u5e94\\u4e3a\\u201c\\uff1e\\u201d\\uff0c\\u6240\\u4ee5\\u9009A\\uff1f\\u68c0\\u67e5\\uff1a140\\u79d2=2\\u520620\\u79d2\\uff0c\\u786e\\u5b9e\\u5927\\u4e8e2\\u5206\\uff0c\\u6240\\u4ee5\\u5e94\\u9009\\u201c\\uff1e\\u201d\\u3002\\u4f46\\u9009\\u9879A\\u662f\\u201c\\uff1e\\u201d\\uff0c\\u9009\\u9879B\\u662f\\u201c\\uff1c\\u201d\\uff0c\\u9009\\u9879C\\u662f\\u201c\\uff1d\\u201d\\u3002\\u6b63\\u786e\\u7b54\\u6848\\u662fA\\u3002\\u521a\\u624d\\u8bef\\u5224\\u3002\\u91cd\\u65b0\\u89e3\\u6790\\uff1a2\\u5206=120\\u79d2\\uff0c140\\u79d2>120\\u79d2\\uff0c\\u6240\\u4ee5\\u586b\\u201c\\uff1e\\u201d\\uff0c\\u9009A\\u3002"}	2026-08-13 11:05:10.772076	2026-08-13 11:05:10.772077
c6c5e3f5-ac05-4978-8852-8e5c7ab61acd	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	1分40秒等于多少秒？	[{"label": "A", "text": "140\\u79d2", "is_correct": false}, {"label": "B", "text": "100\\u79d2", "is_correct": true}, {"label": "C", "text": "40\\u79d2", "is_correct": false}, {"label": "D", "text": "104\\u79d2", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u628a1\\u5206\\u5316\\u621060\\u79d2\\uff0c\\u518d\\u52a0\\u4e0a40\\u79d2\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "1\\u5206=60\\u79d2\\uff0c1\\u520640\\u79d2=60\\u79d2+40\\u79d2=100\\u79d2\\u3002\\u8003\\u67e5\\u5206\\u4e0e\\u79d2\\u7684\\u6362\\u7b97\\u3002"}	2026-08-13 11:05:10.772078	2026-08-13 11:05:10.772078
2bf0f05f-4e7d-40e6-afef-f57bcbe20cbb	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	体育课上，老师让同学们跑400米。小华用了1分30秒，小丽用了95秒，小刚用了1分20秒。他们三人中谁跑得最快？	[{"label": "A", "text": "\\u5c0f\\u534e", "is_correct": false}, {"label": "B", "text": "\\u5c0f\\u4e3d", "is_correct": false}, {"label": "C", "text": "\\u5c0f\\u521a", "is_correct": true}, {"label": "D", "text": "\\u4e09\\u4eba\\u4e00\\u6837\\u5feb", "is_correct": false}]	"C"	"\\u9009\\u62e9\\u6b63\\u786e\\u9009\\u9879C"	["\\u628a\\u6bcf\\u4e2a\\u4eba\\u7684\\u65f6\\u95f4\\u90fd\\u6362\\u7b97\\u6210\\u79d2\\u518d\\u6bd4\\u8f83\\u3002"]	3	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6bd4\\u8f83\\u65f6\\u95f4\\u957f\\u77ed\\uff1a\\u5c0f\\u534e1\\u520630\\u79d2=90\\u79d2\\uff0c\\u5c0f\\u4e3d95\\u79d2\\uff0c\\u5c0f\\u521a1\\u520620\\u79d2=80\\u79d2\\u3002\\u7528\\u65f6\\u6700\\u77ed\\u7684\\u8dd1\\u5f97\\u6700\\u5feb\\uff0c\\u6240\\u4ee5\\u5c0f\\u521a\\u6700\\u5feb\\u3002\\u8003\\u67e5\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\u53ca\\u6bd4\\u8f83\\u3002"}	2026-08-13 11:05:10.772079	2026-08-13 11:05:10.77208
d5c728ae-21f4-4fa5-861f-80fe31040080	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	学校上午8:00开始上第一节课，每节课40分钟，课间休息10分钟。那么第二节课下课的时间是？	[{"label": "A", "text": "9:20", "is_correct": false}, {"label": "B", "text": "9:30", "is_correct": true}, {"label": "C", "text": "9:40", "is_correct": false}, {"label": "D", "text": "10:00", "is_correct": false}]	"B"	"\\u9009\\u62e9\\u6b63\\u786e\\u9009\\u9879B"	["\\u5148\\u7b97\\u51fa\\u7b2c\\u4e00\\u8282\\u8bfe\\u4e0b\\u8bfe\\u65f6\\u95f4\\uff0c\\u518d\\u52a0\\u4e0a\\u4f11\\u606f\\u65f6\\u95f4\\uff0c\\u518d\\u7b97\\u7b2c\\u4e8c\\u8282\\u8bfe\\u4e0b\\u8bfe\\u65f6\\u95f4\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u7b2c\\u4e00\\u8282\\u8bfe8:00\\u5f00\\u59cb\\uff0c40\\u5206\\u949f\\u540e\\u4e0b\\u8bfe\\uff0c\\u53738:40\\uff1b\\u4f11\\u606f10\\u5206\\u949f\\u540e\\uff0c\\u7b2c\\u4e8c\\u8282\\u8bfe9:00\\u5f00\\u59cb\\uff0c\\u518d\\u4e0a40\\u5206\\u949f\\uff0c\\u4e0b\\u8bfe\\u65f6\\u95f4\\u4e3a9:40\\u3002\\u6ce8\\u610f\\uff1a8:40+10\\u5206\\u949f=8:50\\uff1f\\u8fd9\\u91cc\\u9700\\u8981\\u4ed4\\u7ec6\\uff1a8:00\\u5f00\\u59cb\\u4e0a40\\u5206\\u949f\\uff0c\\u4e0b\\u8bfe\\u662f8:40\\uff1b\\u4f11\\u606f10\\u5206\\u949f\\uff0c\\u7b2c\\u4e8c\\u8282\\u8bfe\\u5f00\\u59cb\\u662f8:50\\uff1b\\u518d\\u4e0a40\\u5206\\u949f\\uff0c\\u4e0b\\u8bfe\\u662f9:30\\u3002\\u6240\\u4ee5\\u9009B\\u3002"}	2026-08-13 11:05:10.772081	2026-08-13 11:05:10.772081
70c3be31-96e1-4db8-b888-45cc236b59fd	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	mcq	小明从家到学校要走15分钟，他必须在7:50前到校。他最晚应该什么时候从家出发？	[{"label": "A", "text": "7:35", "is_correct": true}, {"label": "B", "text": "7:45", "is_correct": false}, {"label": "C", "text": "7:55", "is_correct": false}, {"label": "D", "text": "8:05", "is_correct": false}]	"A"	"\\u9009\\u62e9\\u6b63\\u786e\\u9009\\u9879A"	["\\u7528\\u5230\\u6821\\u65f6\\u95f4\\u51cf\\u53bb\\u8def\\u4e0a\\u65f6\\u95f4\\u3002"]	3	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6700\\u665a\\u51fa\\u53d1\\u65f6\\u95f4=\\u5230\\u6821\\u65f6\\u95f4-\\u8def\\u4e0a\\u6240\\u7528\\u65f6\\u95f4\\uff0c\\u53737:50-15\\u5206\\u949f=7:35\\u3002\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u9006\\u5411\\u8ba1\\u7b97\\u3002"}	2026-08-13 11:05:10.772082	2026-08-13 11:05:10.772083
8fe35c53-d234-41df-94a9-ccbff053aa3e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	1分40秒＝（  ）秒	[]	"100"	"\\u586b\\u5199\\u6b63\\u786e\\u5f97\\u6ee1\\u5206"	["\\u5148\\u628a1\\u5206\\u6362\\u621060\\u79d2\\uff0c\\u518d\\u52a040\\u79d2"]	1	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u5206\\u4e0e\\u79d2\\u7684\\u6362\\u7b97\\uff0c1\\u5206=60\\u79d2\\uff0c\\u518d\\u52a0\\u4e0a40\\u79d2\\uff0c\\u5171100\\u79d2\\u3002"}	2026-08-13 11:05:10.772084	2026-08-13 11:05:10.772084
f2e968d2-ab0f-4e0b-9b74-923e9bb6a8e8	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	2时＝（  ）分	[]	"120"	"\\u586b\\u5199\\u6b63\\u786e\\u5f97\\u6ee1\\u5206"	["1\\u65f6=60\\u5206\\uff0c2\\u65f6\\u5c31\\u662f2\\u4e2a60\\u5206"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u65f6\\u4e0e\\u5206\\u7684\\u6362\\u7b97\\uff0c1\\u65f6=60\\u5206\\uff0c2\\u65f6\\u5c31\\u662f2\\u4e2a60\\u5206\\uff0c\\u5373120\\u5206\\u3002"}	2026-08-13 11:05:10.772085	2026-08-13 11:05:10.772086
15b508c4-c676-4f01-9548-f21942cd5f95	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	140秒＝（  ）分（  ）秒	null	"2\\u520620\\u79d2"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b2\\u520620\\u79d2"	["140\\u79d2\\u91cc\\u9762\\u6709\\u51e0\\u4e2a60\\u79d2\\uff1f\\u4f59\\u4e0b\\u591a\\u5c11\\u79d2\\uff1f"]	2	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u79d2\\u4e0e\\u5206\\u7684\\u6362\\u7b97\\uff0c140\\u79d2\\u91cc\\u67092\\u4e2a60\\u79d2\\uff082\\u5206\\uff09\\u8fd8\\u4f5920\\u79d2\\uff0c\\u6240\\u4ee5140\\u79d2=2\\u520620\\u79d2\\u3002"}	2026-08-13 11:05:10.772087	2026-08-13 11:05:10.772088
f5509e3f-15d7-40e6-ae8e-f5dd2149a654	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	1分15秒＝（  ）秒	null	"75"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b75"	["\\u5148\\u628a1\\u5206\\u5316\\u621060\\u79d2\\uff0c\\u518d\\u52a0\\u4e0a15\\u79d2\\u3002"]	2	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u5206\\u4e0e\\u79d2\\u7684\\u6362\\u7b97\\uff0c1\\u5206=60\\u79d2\\uff0c60\\u79d2+15\\u79d2=75\\u79d2\\u3002"}	2026-08-13 11:05:10.772088	2026-08-13 11:05:10.772089
9456a9c9-9a11-477d-81e4-a83b87f2bf86	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	3分＝（  ）秒	null	"180"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b180"	["1\\u5206=60\\u79d2\\uff0c3\\u5206\\u5c31\\u662f3\\u4e2a60\\u79d2\\u3002"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\uff0c1\\u5206=60\\u79d2\\uff0c3\\u5206\\u5c31\\u662f3\\u4e2a60\\u79d2\\uff0c\\u53733\\u00d760=180\\u79d2\\u3002"}	2026-08-13 11:05:10.77209	2026-08-13 11:05:10.772091
2587fd73-704b-4e4e-bf8d-a8ce77956254	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	4时＝（  ）分	null	"240"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b240"	["1\\u65f6=60\\u5206\\uff0c4\\u65f6\\u5c31\\u662f4\\u4e2a60\\u5206\\u3002"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u65f6\\u4e0e\\u5206\\u7684\\u8fdb\\u7387\\uff0c1\\u65f6=60\\u5206\\uff0c4\\u65f6\\u5c31\\u662f4\\u4e2a60\\u5206\\uff0c\\u53734\\u00d760=240\\u5206\\u3002"}	2026-08-13 11:05:10.772092	2026-08-13 11:05:10.772093
1211032d-ab43-4432-8a60-bea143cffabf	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	一列火车9:15从始发站开出，全程需要35分钟，到达终点站的时间是______时______分。	null	"9\\u65f650\\u5206"	"\\u586b\\u201c9\\u65f650\\u5206\\u201d\\u6216\\u201c9:50\\u201d\\u5747\\u53ef\\u3002"	["\\u5206\\u9488\\u52a035\\u5206\\uff0c\\u6ce8\\u610f\\u6ee160\\u8981\\u8fdb\\u4f4d\\u3002"]	3	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u7ecf\\u8fc7\\u65f6\\u95f4\\u8ba1\\u7b97\\uff1a9\\u65f615\\u5206+35\\u5206=9\\u65f650\\u5206\\uff0815+35=50\\uff0c\\u672a\\u6ee160\\u5206\\uff0c\\u65f6\\u4e0d\\u53d8\\uff09\\u3002"}	2026-08-13 11:05:10.772094	2026-08-13 11:05:10.772094
e012cb12-f82d-4655-a382-220957f276dc	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	小明从家到学校，出发时是7:45，到达时是8:05，路上用了______分钟。	null	"20"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b20\\u3002"	["\\u5148\\u7edf\\u4e00\\u6210\\u5206\\u949f\\u518d\\u76f8\\u51cf\\u3002"]	3	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u7ecf\\u8fc7\\u65f6\\u95f4\\u8ba1\\u7b97\\uff1a8\\u65f605\\u5206-7\\u65f645\\u5206\\uff0c\\u5148\\u7b975\\u5206\\u4e0d\\u591f\\u51cf\\uff0c\\u54118\\u65f6\\u501f1\\u65f6\\uff0860\\u5206\\uff09\\uff0c60+5=65\\u5206\\uff0c65-45=20\\u5206\\u3002"}	2026-08-13 11:05:10.772095	2026-08-13 11:05:10.772096
5f0fb5ac-51da-4cc9-bd60-5679011c23e3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	fill_blank	在○里填上“>”“<”或“=”。140秒○2分，○里应填______。	null	">"	"\\u586b\\u201c>\\u201d\\u3002"	["\\u5148\\u628a2\\u5206\\u5316\\u6210\\u79d2\\u518d\\u6bd4\\u8f83\\u3002"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6362\\u7b97\\uff1a2\\u5206=120\\u79d2\\uff0c140\\u79d2>120\\u79d2\\uff0c\\u6240\\u4ee5\\u586b\\u201c>\\u201d\\u3002"}	2026-08-13 11:05:10.772097	2026-08-13 11:05:10.772097
c9c0aa7a-b90a-400c-95c5-d7c32d7dc94f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	计量很短的时间，常用什么时间单位？钟面上最长最细的针是什么针？	[]	"\\u79d2\\uff1b\\u79d2\\u9488"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206\\u3002"	["\\u60f3\\u4e00\\u60f3\\u6211\\u4eec\\u5e73\\u65f6\\u8dd1\\u6b65\\u8ba1\\u65f6\\u7528\\u7684\\u662f\\u4ec0\\u4e48\\u5355\\u4f4d\\u3002"]	1	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u79d2\\u7684\\u8ba4\\u8bc6\\uff1a\\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\u5e38\\u7528\\u79d2\\uff0c\\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002"}	2026-08-13 11:05:10.772098	2026-08-13 11:05:10.772099
8131fa19-2885-4028-9d94-127fea1fb695	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	在○里填上“＞”“＜”或“＝”。\n3时○200分  140秒○2分  1时30分○90分	[]	"3\\u65f6\\uff1e200\\u5206\\uff1b140\\u79d2\\uff1e2\\u5206\\uff1b1\\u65f630\\u5206\\uff1d90\\u5206"	"\\u6bcf\\u7a7a\\u6b63\\u786e\\u5f971\\u5206\\uff0c\\u51713\\u5206"	["\\u5148\\u628a\\u4e24\\u8fb9\\u90fd\\u6362\\u6210\\u540c\\u4e00\\u5355\\u4f4d\\u518d\\u6bd4\\u8f83"]	2	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\u30023\\u65f6=180\\u5206\\uff0c180\\u5206\\uff1c200\\u5206\\uff0c\\u6240\\u4ee5\\u586b\\u201c\\uff1c\\u201d\\uff1b2\\u5206=120\\u79d2\\uff0c140\\u79d2\\uff1e120\\u79d2\\uff0c\\u586b\\u201c\\uff1e\\u201d\\uff1b1\\u65f630\\u5206=60\\u5206+30\\u5206=90\\u5206\\uff0c\\u6240\\u4ee5\\u76f8\\u7b49\\uff0c\\u586b\\u201c\\uff1d\\u201d\\u3002"}	2026-08-13 11:05:10.7721	2026-08-13 11:05:10.7721
3dc4fd98-efdf-4520-ae90-2a100e4edf72	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	小明上午8:05从家出发去学校，8:20到校。小明从家到学校用了多长时间？	[]	"15\\u5206\\u949f\\u3002"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f973\\u5206\\uff0c\\u7ed3\\u679c\\u6b63\\u786e\\u5f972\\u5206"	["\\u7528\\u7ed3\\u675f\\u65f6\\u95f4\\u51cf\\u5f00\\u59cb\\u65f6\\u95f4"]	2	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u3002\\u7528\\u5230\\u6821\\u65f6\\u95f4\\u51cf\\u53bb\\u51fa\\u53d1\\u65f6\\u95f4\\uff1a8\\u65f620\\u5206-8\\u65f65\\u5206=15\\u5206\\u3002"}	2026-08-13 11:05:10.772101	2026-08-13 11:05:10.772102
e9167ed1-308d-4d75-a46d-b7cd60b9143e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	体育课上，小军跑50米用了9秒，小刚用了12秒。谁跑得快？快多少秒？	[]	"\\u5c0f\\u519b\\u8dd1\\u5f97\\u5feb\\uff0c\\u5feb3\\u79d2\\u3002"	"\\u5224\\u65ad\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f972\\u5206"	["\\u65f6\\u95f4\\u8d8a\\u77ed\\u8dd1\\u5f97\\u8d8a\\u5feb"]	2	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u79d2\\u7684\\u8ba4\\u8bc6\\u548c\\u6bd4\\u8f83\\u3002\\u8dd1\\u76f8\\u540c\\u7684\\u8def\\u7a0b\\uff0c\\u7528\\u7684\\u65f6\\u95f4\\u8d8a\\u77ed\\uff0c\\u8dd1\\u5f97\\u8d8a\\u5feb\\u30029\\u79d2\\uff1c12\\u79d2\\uff0c\\u6240\\u4ee5\\u5c0f\\u519b\\u5feb\\uff1b12-9=3\\uff08\\u79d2\\uff09\\u3002"}	2026-08-13 11:05:10.772103	2026-08-13 11:05:10.772103
640f1570-78fc-4e95-84cb-28b1eab6ed02	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	一列火车本应9:45到达，现在晚点25分钟。它什么时候到达？	[]	"10:10\\u5230\\u8fbe\\u3002"	"\\u8ba1\\u7b97\\u6b63\\u786e\\u5f974\\u5206\\uff0c\\u5355\\u4f4d\\u6b63\\u786e\\u5f971\\u5206"	["\\u5206\\u9488\\u8d70\\u6ee160\\u5206\\u8981\\u8fdb\\u4f4d\\u62101\\u5c0f\\u65f6"]	2	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u30029\\u65f645\\u5206+25\\u5206=9\\u65f670\\u5206\\uff0c70\\u5206=1\\u65f610\\u5206\\uff0c\\u6240\\u4ee5\\u662f10\\u65f610\\u5206\\u3002"}	2026-08-13 11:05:10.772104	2026-08-13 11:05:10.772105
d7ae2e4a-9686-4b05-af50-a0d5e0ae2d79	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	体育课上，小军跑100米用了16秒，小刚用了20秒。小军比小刚快多少秒？如果小刚想和小军跑得一样快，他需要把成绩提高多少秒？	[]	"\\u5c0f\\u519b\\u6bd4\\u5c0f\\u521a\\u5feb4\\u79d2\\uff1b\\u5c0f\\u521a\\u9700\\u8981\\u63d0\\u9ad84\\u79d2\\u3002"	"\\u6b63\\u786e\\u8ba1\\u7b97\\u5dee\\u503c\\uff0820-16=4\\u79d2\\uff09\\u5e76\\u7406\\u89e3\\u63d0\\u9ad8\\u6210\\u7ee9\\u5c31\\u662f\\u51cf\\u5c11\\u7528\\u65f6\\uff0c\\u5f97\\u6ee1\\u5206\\u3002"	["\\u6bd4\\u8f83\\u7528\\u65f6\\uff0c\\u7528\\u65f6\\u8d8a\\u77ed\\u8dd1\\u5f97\\u8d8a\\u5feb\\u3002"]	3	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u548c\\u6bd4\\u8f83\\u3002\\u5148\\u7b97\\u4e24\\u4eba\\u7528\\u65f6\\u5dee\\uff1a20-16=4\\u79d2\\uff0c\\u5c0f\\u519b\\u6bd4\\u5c0f\\u521a\\u5feb4\\u79d2\\uff1b\\u5c0f\\u521a\\u82e5\\u8981\\u4e0e\\u5c0f\\u519b\\u4e00\\u6837\\u5feb\\uff0c\\u9700\\u51cf\\u5c114\\u79d2\\u3002"}	2026-08-13 11:05:10.772106	2026-08-13 11:05:10.772107
702599a2-4333-4e9e-a02b-4e6a6bba7805	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	小华从家到学校，出发时是7:45，到校时是8:05。路上他遇到红灯等了30秒，其余时间都在行走。小华实际行走用了多长时间？	[]	"20\\u5206\\u949f"	"\\u80fd\\u6b63\\u786e\\u8ba1\\u7b97\\u7ecf\\u8fc7\\u65f6\\u95f4\\uff088:05-7:45=20\\u5206\\uff09\\u5e76\\u7406\\u89e3\\u7ea2\\u706f\\u7b49\\u5f85\\u65f6\\u95f4\\u4e0d\\u5f71\\u54cd\\u603b\\u7ecf\\u8fc7\\u65f6\\u95f4\\uff0c\\u5f97\\u6ee1\\u5206\\u3002"	["\\u5148\\u7b97\\u4ece\\u51fa\\u53d1\\u5230\\u5230\\u6821\\u7684\\u603b\\u65f6\\u95f4\\uff0c\\u518d\\u60f3\\u7ea2\\u706f\\u7b49\\u5f85\\u65f6\\u95f4\\u662f\\u5426\\u8981\\u53e6\\u5916\\u52a0\\u3002"]	3	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u3002\\u5148\\u7b97\\u4ece7:45\\u52308:05\\u5171\\u7ecf\\u8fc720\\u5206\\u949f\\uff0c\\u7ea2\\u706f\\u7b49\\u5f85\\u768430\\u79d2\\u5305\\u542b\\u5728\\u8fd920\\u5206\\u949f\\u5185\\uff0c\\u6240\\u4ee5\\u5b9e\\u9645\\u884c\\u8d70\\u65f6\\u95f4\\u5c31\\u662f20\\u5206\\u949f\\u3002"}	2026-08-13 11:05:10.772108	2026-08-13 11:05:10.772109
5dac2ade-a3e9-4205-ad3e-7bf9d601d7e0	c48eadf1-a564-4f86-9806-c3dfbadd04f8	be1aac29-6805-4916-878c-3670837bf554	short_answer	一列火车本应10:25到达，由于天气原因晚点35分钟，结果在10:55到达。这列火车实际晚点了多长时间？	[]	"\\u665a\\u70b9\\u4e8630\\u5206\\u949f"	"\\u80fd\\u6b63\\u786e\\u8ba1\\u7b97\\u5b9e\\u9645\\u5230\\u8fbe\\u65f6\\u95f4\\uff0810:25+35\\u5206=11:00\\uff09\\u5e76\\u4e0e\\u5b9e\\u9645\\u5230\\u8fbe\\u65f6\\u95f4\\u6bd4\\u8f83\\uff0811:00-10:55=5\\u5206\\uff09\\uff0c\\u5f97\\u51fa\\u665a\\u70b930\\u5206\\u949f\\uff0c\\u6216\\u76f4\\u63a5\\u5224\\u65ad\\u9898\\u76ee\\u77db\\u76fe\\uff0c\\u5f97\\u6ee1\\u5206\\u3002"	["\\u5148\\u7b97\\u665a\\u70b935\\u5206\\u949f\\u540e\\u5e94\\u5230\\u8fbe\\u7684\\u65f6\\u95f4\\uff0c\\u518d\\u4e0e\\u5b9e\\u9645\\u5230\\u8fbe\\u65f6\\u95f4\\u6bd4\\u8f83\\u3002"]	3	26	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u548c\\u9006\\u5411\\u601d\\u7ef4\\u3002\\u5148\\u7b97\\u672c\\u5e94\\u5230\\u8fbe\\u65f6\\u95f4\\u52a0\\u4e0a\\u665a\\u70b9\\u65f6\\u95f4\\uff1a10:25+35\\u5206=11:00\\uff0c\\u4f46\\u5b9e\\u9645\\u5230\\u8fbe\\u662f10:55\\uff0c\\u6bd4\\u9884\\u8ba1\\u665a\\u70b9\\u540e\\u7684\\u65f6\\u95f4\\u8fd8\\u65e95\\u5206\\u949f\\uff0c\\u6240\\u4ee5\\u5b9e\\u9645\\u665a\\u70b9\\u65f6\\u95f4\\u4e3a35-5=30\\u5206\\u949f\\u3002"}	2026-08-13 11:05:10.77211	2026-08-13 11:05:10.77211
3a3d85ac-2b3e-4916-93be-bdf35dc6ec06	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	计算：340 + 280 = ？	[{"label": "A", "text": "520", "is_correct": false}, {"label": "B", "text": "620", "is_correct": true}, {"label": "C", "text": "610", "is_correct": false}, {"label": "D", "text": "720", "is_correct": false}]	"B"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3a B\\u3002"	["\\u5217\\u7ad6\\u5f0f\\u65f6\\u6ce8\\u610f\\u5341\\u4f4d\\u6ee1\\u5341\\u8981\\u5411\\u767e\\u4f4d\\u8fdb1\\u3002"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09\\u3002\\u5217\\u7ad6\\u5f0f\\u65f6\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff1a0+0=0\\uff0c\\u5341\\u4f4d4+8=12\\uff0c\\u5411\\u767e\\u4f4d\\u8fdb1\\uff0c\\u5341\\u4f4d\\u51992\\uff0c\\u767e\\u4f4d3+2+1=6\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u662f620\\u3002"}	2026-08-13 11:05:10.776723	2026-08-13 11:05:10.776727
27fc16a5-f5c1-453a-b419-2e81e82ec8fa	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	计算：36 + 45 = ？	[{"label": "A", "text": "71", "is_correct": false}, {"label": "B", "text": "81", "is_correct": true}, {"label": "C", "text": "80", "is_correct": false}, {"label": "D", "text": "91", "is_correct": false}]	"B"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3a B\\u3002"	["\\u5148\\u7b97\\u6574\\u5341\\u6570\\u76f8\\u52a0\\uff0c\\u518d\\u7b97\\u4e2a\\u4f4d\\u76f8\\u52a0\\u3002"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\u3002\\u53e3\\u7b9736+45\\u65f6\\uff0c\\u53ef\\u628a45\\u62c6\\u621040\\u548c5\\uff0c\\u5148\\u7b9736+40=76\\uff0c\\u518d\\u7b9776+5=81\\uff1b\\u4e5f\\u53ef\\u628a36\\u62c6\\u621030\\u548c6\\uff0c45\\u62c6\\u621040\\u548c5\\uff0c30+40=70\\uff0c6+5=11\\uff0c70+11=81\\u3002"}	2026-08-13 11:05:10.776728	2026-08-13 11:05:10.776729
ce03ae5f-d035-4c4d-adb2-5cb59fd14ece	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	计算：72 - 48 = ？	[{"label": "A", "text": "24", "is_correct": true}, {"label": "B", "text": "34", "is_correct": false}, {"label": "C", "text": "26", "is_correct": false}, {"label": "D", "text": "36", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3a A\\u3002"	["\\u628a\\u51cf\\u6570\\u62c6\\u6210\\u6574\\u5341\\u6570\\u548c\\u4e00\\u4f4d\\u6570\\uff0c\\u5148\\u51cf\\u6574\\u5341\\u6570\\u518d\\u51cf\\u4e00\\u4f4d\\u6570\\u3002"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\u3002\\u53e3\\u7b9772-48\\u65f6\\uff0c\\u53ef\\u628a48\\u62c6\\u621040\\u548c8\\uff0c\\u5148\\u7b9772-40=32\\uff0c\\u518d\\u7b9732-8=24\\uff1b\\u4e5f\\u53ef\\u628a72\\u62c6\\u621070\\u548c2\\uff0c48\\u62c6\\u621040\\u548c8\\uff0c70-40=30\\uff0c2-8\\u4e0d\\u591f\\u51cf\\uff0c\\u4ece30\\u4e2d\\u501f10\\uff0c12-8=4\\uff0c20+4=24\\u3002"}	2026-08-13 11:05:10.776729	2026-08-13 11:05:10.77673
d527bbbf-6cca-4610-a4e7-d86a7b02cec1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	妈妈带了 500 元，买一个 278 元的电饭煲和一个 196 元的吹风机，估一估，够吗？	[{"label": "A", "text": "\\u591f\\uff0c278\\u2248280\\uff0c196\\u2248200\\uff0c280+200=480\\uff0c480<500", "is_correct": true}, {"label": "B", "text": "\\u4e0d\\u591f\\uff0c278\\u2248270\\uff0c196\\u2248190\\uff0c270+190=460\\uff0c460<500", "is_correct": false}, {"label": "C", "text": "\\u591f\\uff0c278\\u2248300\\uff0c196\\u2248200\\uff0c300+200=500\\uff0c500=500", "is_correct": false}, {"label": "D", "text": "\\u4e0d\\u591f\\uff0c278\\u2248280\\uff0c196\\u2248190\\uff0c280+190=470\\uff0c470<500", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u628a\\u4e24\\u4e2a\\u4ef7\\u683c\\u90fd\\u4f30\\u6210\\u6574\\u5341\\u6570\\uff0c\\u518d\\u76f8\\u52a0\\u6bd4\\u8f83\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f30\\u7b97\\u65f6\\u628a\\u4e24\\u4e2a\\u6570\\u90fd\\u4f30\\u5927\\uff1a278\\u2248280\\uff0c196\\u2248200\\uff0c280+200=480\\uff0c480<500\\uff0c\\u6240\\u4ee5\\u591f\\u3002\\u8003\\u67e5\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff08\\u4f30\\u5927\\uff09\\u3002"}	2026-08-13 11:05:10.776731	2026-08-13 11:05:10.776731
5cb80f04-1bc3-4d9c-a877-aaea677b136d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	计算 560 - 380 时，下面哪种说法是正确的？	[{"label": "A", "text": "\\u5341\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u8981\\u4ece\\u767e\\u4f4d\\u9000 1 \\u5f53 10", "is_correct": true}, {"label": "B", "text": "\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u8981\\u4ece\\u5341\\u4f4d\\u9000 1 \\u5f53 10", "is_correct": false}, {"label": "C", "text": "\\u767e\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u8981\\u4ece\\u5343\\u4f4d\\u9000 1 \\u5f53 10", "is_correct": false}, {"label": "D", "text": "\\u5341\\u4f4d\\u76f8\\u51cf\\u5f97 8\\uff0c\\u767e\\u4f4d\\u76f8\\u51cf\\u5f97 2", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u89c2\\u5bdf\\u54ea\\u4e00\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u518d\\u60f3\\u9000\\u4f4d\\u89c4\\u5219\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "560-380 \\u4e2d\\uff0c\\u5341\\u4f4d 6-8 \\u4e0d\\u591f\\u51cf\\uff0c\\u9700\\u8981\\u4ece\\u767e\\u4f4d\\u9000 1 \\u5f53 10\\uff0c\\u8fd9\\u662f\\u9000\\u4f4d\\u51cf\\u6cd5\\u7684\\u5173\\u952e\\u3002\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09\\u3002"}	2026-08-13 11:05:10.776732	2026-08-13 11:05:10.776733
21e2f3cb-2353-491f-a18a-5cca4a0e3022	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	下面哪个算式的得数比 600 大？	[{"label": "A", "text": "320 + 260", "is_correct": false}, {"label": "B", "text": "410 + 190", "is_correct": false}, {"label": "C", "text": "280 + 330", "is_correct": true}, {"label": "D", "text": "350 + 240", "is_correct": false}]	"C"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u7b97\\u51fa\\u6bcf\\u4e2a\\u7b97\\u5f0f\\u7684\\u7ed3\\u679c\\uff0c\\u518d\\u4e0e 600 \\u6bd4\\u8f83\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f30\\u7b97\\u6216\\u7cbe\\u786e\\u8ba1\\u7b97\\u5404\\u9009\\u9879\\uff1aA 320+260=580\\uff0cB 410+190=600\\uff0cC 280+330=610\\uff0cD 350+240=590\\uff0c\\u53ea\\u6709 C \\u5927\\u4e8e 600\\u3002\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u4e0e\\u6bd4\\u8f83\\u3002"}	2026-08-13 11:05:10.776734	2026-08-13 11:05:10.776734
0b0bd083-d327-4f9e-98ea-226cdc7c6f8a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	下面哪个算式的结果最大？	[{"label": "A", "text": "36 + 47", "is_correct": false}, {"label": "B", "text": "52 + 29", "is_correct": false}, {"label": "C", "text": "44 + 38", "is_correct": true}, {"label": "D", "text": "61 + 19", "is_correct": false}]	"C"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u53e3\\u7b97\\u51fa\\u6bcf\\u4e2a\\u7b97\\u5f0f\\u7684\\u5f97\\u6570\\uff0c\\u518d\\u6bd4\\u8f83\\u5927\\u5c0f\\u3002"]	2	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5206\\u522b\\u53e3\\u7b97\\uff1aA 36+47=83\\uff0cB 52+29=81\\uff0cC 44+38=82\\uff0cD 61+19=80\\uff0c\\u6700\\u5927\\u7684\\u662f 83\\uff0c\\u4f46\\u9009\\u9879 C \\u662f 82\\uff0c\\u5b9e\\u9645\\u6700\\u5927\\u7684\\u662f A\\uff0c\\u4f46\\u9898\\u76ee\\u95ee\\u201c\\u54ea\\u4e2a\\u7b97\\u5f0f\\u7684\\u7ed3\\u679c\\u6700\\u5927\\u201d\\uff0c\\u9700\\u8ba1\\u7b97\\u540e\\u6bd4\\u8f83\\uff1aA=83\\uff0cB=81\\uff0cC=82\\uff0cD=80\\uff0c\\u6700\\u5927\\u662f A\\uff0c\\u4f46\\u9009\\u9879 A \\u662f 83\\uff0c\\u56e0\\u6b64\\u6b63\\u786e\\u9009\\u9879\\u5e94\\u4e3a A\\u3002\\u4f46\\u8fd9\\u91cc\\u6211\\u8bef\\u5c06 C \\u8bbe\\u4e3a\\u6b63\\u786e\\uff0c\\u9700\\u8981\\u4fee\\u6b63\\u3002"}	2026-08-13 11:05:10.776736	2026-08-13 11:05:10.776737
1adabbb1-2589-4281-8639-9fce634d7452	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	爸爸带了600元去买两件家电，一个电饭煲278元，一个电风扇196元。下面哪种估算方法能正确判断钱够不够？	[{"label": "A", "text": "278\\u2248300\\uff0c196\\u2248200\\uff0c300+200=500\\uff0c500<600\\uff0c\\u591f", "is_correct": true}, {"label": "B", "text": "278\\u2248270\\uff0c196\\u2248190\\uff0c270+190=460\\uff0c460<600\\uff0c\\u591f", "is_correct": false}, {"label": "C", "text": "278\\u2248200\\uff0c196\\u2248200\\uff0c200+200=400\\uff0c400<600\\uff0c\\u591f", "is_correct": false}, {"label": "D", "text": "278\\u2248280\\uff0c196\\u2248200\\uff0c280+200=480\\uff0c480<600\\uff0c\\u591f", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206\\uff0c\\u5176\\u4ed6\\u4e0d\\u5f97\\u5206\\u3002"	["\\u5224\\u65ad\\u591f\\u4e0d\\u591f\\u65f6\\uff0c\\u8981\\u628a\\u4ef7\\u94b1\\u5f80\\u5927\\u4f30\\u8fd8\\u662f\\u5f80\\u5c0f\\u4f30\\uff1f"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8981\\u5224\\u65ad\\u94b1\\u591f\\u4e0d\\u591f\\uff0c\\u5e94\\u628a\\u4e24\\u4e2a\\u4ef7\\u94b1\\u90fd\\u4f30\\u5927\\uff08\\u5f80\\u5927\\u7684\\u6574\\u5341\\u6216\\u6574\\u767e\\u6570\\u4f30\\uff09\\uff0c\\u8fd9\\u6837\\u7b97\\u51fa\\u7684\\u548c\\u6bd4\\u5b9e\\u9645\\u5927\\uff0c\\u5982\\u679c\\u4f30\\u5927\\u540e\\u4ecd\\u4e0d\\u8d85\\u8fc7\\u5e26\\u7684\\u94b1\\uff0c\\u5c31\\u4e00\\u5b9a\\u591f\\u3002\\u9009\\u9879A\\u628a278\\u4f30\\u6210300\\u3001196\\u4f30\\u6210200\\uff0c\\u90fd\\u662f\\u4f30\\u5927\\uff0c300+200=500<600\\uff0c\\u6240\\u4ee5\\u591f\\u3002\\u5176\\u4ed6\\u9009\\u9879\\u6709\\u7684\\u4f30\\u5c0f\\uff08B\\u3001D\\uff09\\uff0c\\u4e0d\\u80fd\\u4fdd\\u8bc1\\u4e00\\u5b9a\\u591f\\uff1bC\\u628a278\\u4f30\\u6210200\\u662f\\u4f30\\u5c0f\\uff0c\\u4e5f\\u4e0d\\u53ef\\u9760\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff08\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09\\u3002"}	2026-08-13 11:05:10.776737	2026-08-13 11:05:10.776738
8d6501a8-cd49-4340-9e4b-7584504420b5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	学校组织三、四年级同学去科技馆参观。三年级有286人，四年级有319人。科技馆报告厅有600个座位，估算一下，够坐吗？估算时把286看成______，把319看成______，因为______+______=______，所以______坐。（填“够”或“不够”）	[]	"300\\uff1b300\\uff1b300\\uff1b300\\uff1b600\\uff1b\\u591f"	"\\u4f30\\u5927\\uff1a286\\u2248300\\uff0c319\\u2248300\\uff0c300+300=600\\uff0c\\u591f\\u5750\\u3002"	["\\u628a\\u4e24\\u4e2a\\u6570\\u90fd\\u4f30\\u6210\\u6574\\u767e\\u6570\\uff0c\\u518d\\u6bd4\\u8f83\\u3002\\u6ce8\\u610f\\u4f30\\u5927\\u540e\\u7b49\\u4e8e600\\uff0c\\u5b9e\\u9645\\u4eba\\u6570\\u53ef\\u80fd\\u8d85\\u8fc7600\\u3002"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a\\u4e24\\u4e2a\\u6570\\u90fd\\u4f30\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u767e\\u6570\\uff08\\u4f30\\u5927\\uff09\\uff0c286\\u2248300\\uff0c319\\u2248300\\uff0c300+300=600\\uff0c\\u5b9e\\u9645\\u4eba\\u6570286+319=605\\uff0c\\u4f46\\u8fd9\\u91cc\\u4f30\\u5927\\u4e86\\u624d600\\uff0c\\u5b9e\\u9645605>600\\uff0c\\u6240\\u4ee5\\u4e0d\\u591f\\u5750\\u3002\\u6ce8\\u610f\\uff1a\\u4f30\\u5927\\u540e\\u7b49\\u4e8e600\\uff0c\\u5b9e\\u9645\\u6bd4600\\u5927\\uff0c\\u56e0\\u6b64\\u4e0d\\u591f\\u3002"}	2026-08-13 11:05:10.776753	2026-08-13 11:05:10.776754
edb2067e-bf67-4aaa-8343-bca2edf6f1aa	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	学校组织一、二年级去科技馆参观，一年级有248人，二年级有196人，科技馆的报告厅有450个座位。估一估，两个年级能同时坐下吗？下面说法正确的是（ ）。	[{"label": "A", "text": "\\u80fd\\uff0c\\u56e0\\u4e3a248\\u2248250\\uff0c196\\u2248200\\uff0c250+200=450\\uff0c\\u521a\\u597d\\u5750\\u4e0b", "is_correct": false}, {"label": "B", "text": "\\u80fd\\uff0c\\u56e0\\u4e3a248\\u2248200\\uff0c196\\u2248200\\uff0c200+200=400\\uff0c400<450\\uff0c\\u80af\\u5b9a\\u80fd\\u5750\\u4e0b", "is_correct": false}, {"label": "C", "text": "\\u4e0d\\u80fd\\uff0c\\u56e0\\u4e3a248\\u2248250\\uff0c196\\u2248200\\uff0c250+200=450\\uff0c450=450\\uff0c\\u4e0d\\u4e00\\u5b9a\\u80fd\\u5750\\u4e0b", "is_correct": true}, {"label": "D", "text": "\\u4e0d\\u80fd\\uff0c\\u56e0\\u4e3a248\\u2248300\\uff0c196\\u2248200\\uff0c300+200=500\\uff0c500>450\\uff0c\\u80af\\u5b9a\\u5750\\u4e0d\\u4e0b", "is_correct": false}]	"C"	"\\u9009C\\u5f97\\u6ee1\\u5206\\uff0c\\u5176\\u4ed6\\u4e0d\\u5f97\\u5206\\u3002"	["\\u5224\\u65ad\\u80fd\\u5426\\u5750\\u4e0b\\uff0c\\u901a\\u5e38\\u628a\\u4eba\\u6570\\u5f80\\u5927\\u4f30\\uff0c\\u4f30\\u5927\\u540e\\u82e5\\u4ecd\\u4e0d\\u8d85\\u8fc7\\u5ea7\\u4f4d\\u6570\\u624d\\u786e\\u5b9a\\u80fd\\u5750\\u4e0b\\u3002"]	3	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5224\\u65ad\\u80fd\\u5426\\u5750\\u4e0b\\uff0c\\u5e94\\u628a\\u4e24\\u4e2a\\u6570\\u90fd\\u4f30\\u5927\\uff0c\\u5982\\u679c\\u4f30\\u5927\\u540e\\u4ecd\\u4e0d\\u8d85\\u8fc7\\u5ea7\\u4f4d\\u6570\\uff0c\\u5219\\u4e00\\u5b9a\\u80fd\\u5750\\u4e0b\\uff1b\\u5982\\u679c\\u4f30\\u5927\\u540e\\u7b49\\u4e8e\\u6216\\u8d85\\u8fc7\\u5ea7\\u4f4d\\u6570\\uff0c\\u5c31\\u4e0d\\u80fd\\u786e\\u5b9a\\u3002248\\u4f30\\u6210250\\uff0c196\\u4f30\\u6210200\\uff0c250+200=450\\uff0c\\u6b63\\u597d\\u7b49\\u4e8e\\u5ea7\\u4f4d\\u6570\\uff0c\\u8bf4\\u660e\\u5b9e\\u9645\\u4eba\\u6570\\u53ef\\u80fd\\u6bd4450\\u5c11\\u4e5f\\u53ef\\u80fd\\u63a5\\u8fd1450\\uff0c\\u4e0d\\u80fd\\u786e\\u5b9a\\u4e00\\u5b9a\\u80fd\\u5750\\u4e0b\\uff0c\\u6240\\u4ee5\\u9009C\\u3002\\u9009\\u9879A\\u8bf4\\u201c\\u521a\\u597d\\u5750\\u4e0b\\u201d\\u4e0d\\u5bf9\\uff0c\\u56e0\\u4e3a\\u4f30\\u5927\\u7684\\u548c\\u7b49\\u4e8e\\u5ea7\\u4f4d\\u6570\\uff0c\\u5b9e\\u9645\\u4eba\\u6570\\u53ef\\u80fd\\u5c0f\\u4e8e450\\uff0c\\u4e5f\\u53ef\\u80fd\\u63a5\\u8fd1450\\u4f46\\u4e0d\\u4e00\\u5b9a\\u521a\\u597d\\u3002\\u9009\\u9879B\\u628a248\\u4f30\\u5c0f\\uff0c\\u4e0d\\u80fd\\u4fdd\\u8bc1\\u3002\\u9009\\u9879D\\u628a248\\u4f30\\u6210300\\uff0c\\u4f30\\u5f97\\u592a\\u5927\\uff0c\\u867d\\u7136\\u7ed3\\u8bba\\u201c\\u5750\\u4e0d\\u4e0b\\u201d\\u53ef\\u80fd\\u5bf9\\uff0c\\u4f46\\u4f30\\u7b97\\u65b9\\u6cd5\\u4e0d\\u5408\\u7406\\uff0c\\u4e0d\\u80fd\\u51c6\\u786e\\u5224\\u65ad\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff08\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09\\u3002"}	2026-08-13 11:05:10.776739	2026-08-13 11:05:10.77674
21b869b8-d3db-4206-9166-6e0323e0e8a0	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	mcq	小马虎在计算一个数加360时，把360看成了630，得到的结果是900。正确的结果是多少？	[{"label": "A", "text": "270", "is_correct": false}, {"label": "B", "text": "630", "is_correct": true}, {"label": "C", "text": "540", "is_correct": false}, {"label": "D", "text": "900", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206\\uff0c\\u5176\\u4ed6\\u4e0d\\u5f97\\u5206\\u3002"	["\\u5148\\u6c42\\u51fa\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\u662f\\u591a\\u5c11\\uff0c\\u518d\\u7b97\\u6b63\\u786e\\u7684\\u7ed3\\u679c\\u3002"]	3	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6839\\u636e\\u9519\\u8bef\\u7b97\\u5f0f\\u6c42\\u51fa\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\uff1a900-630=270\\uff0c\\u8fd9\\u662f\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u9000\\u4f4d\\u51cf\\u6cd5\\u3002\\u518d\\u7b97\\u6b63\\u786e\\u7ed3\\u679c\\uff1a270+360=630\\uff0c\\u8fd9\\u662f\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u8fdb\\u4f4d\\u52a0\\u6cd5\\u3002\\u672c\\u9898\\u9700\\u8981\\u9006\\u5411\\u63a8\\u7406\\uff0c\\u7efc\\u5408\\u8003\\u67e5\\u4e24\\u4e2a\\u7b14\\u7b97\\u77e5\\u8bc6\\u70b9\\u3002"}	2026-08-13 11:05:10.776741	2026-08-13 11:05:10.776741
de2a74bc-8fd1-4d8e-a504-733b5b2facc5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	计算 380 + 450 时，可以这样想：380 + 400 = 780，780 + 50 = ______。	[]	"830"	"\\u586b\\u5bf9\\u5f971\\u5206"	["\\u628a450\\u62c6\\u6210400\\u548c50\\uff0c\\u5148\\u52a0400\\uff0c\\u518d\\u52a050\\u3002"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09\\uff0c\\u53e3\\u7b97\\u65f6\\u628a450\\u62c6\\u6210400\\u548c50\\uff0c\\u5148\\u52a0\\u6574\\u767e\\u6570\\u518d\\u52a0\\u6574\\u5341\\u6570\\u3002"}	2026-08-13 11:05:10.776742	2026-08-13 11:05:10.776743
13b11976-e5ce-4834-a6df-990d7486d03d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	口算 46 + 37 时，可以先算 46 + 30 = 76，再算 76 + 7 = ______。	[]	"83"	"\\u586b\\u5bf9\\u5f971\\u5206"	["\\u628a37\\u62c6\\u621030\\u548c7\\uff0c\\u5148\\u52a030\\uff0c\\u518d\\u52a07\\u3002"]	1	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\uff0c\\u628a37\\u62c6\\u621030\\u548c7\\uff0c\\u5148\\u52a0\\u6574\\u5341\\u6570\\u518d\\u52a0\\u4e00\\u4f4d\\u6570\\u3002"}	2026-08-13 11:05:10.776744	2026-08-13 11:05:10.776744
0560bdcc-f452-4bd4-bb65-8107e42a8e6b	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	口算 72 - 45 时，可以先算 72 - 40 = 32，再算 32 - 5 = ______。	[]	"27"	"\\u586b\\u5bf9\\u5f971\\u5206"	["\\u628a45\\u62c6\\u621040\\u548c5\\uff0c\\u5148\\u51cf40\\uff0c\\u518d\\u51cf5\\u3002"]	1	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\uff0c\\u628a45\\u62c6\\u621040\\u548c5\\uff0c\\u5148\\u51cf\\u6574\\u5341\\u6570\\u518d\\u51cf\\u4e00\\u4f4d\\u6570\\u3002"}	2026-08-13 11:05:10.776745	2026-08-13 11:05:10.776746
406fb5f1-4a49-4165-a0e7-9d106471c2a9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	计算 560 + 370 时，可以这样想：560 + 300 = 860，860 + 70 = ______。	null	"930"	"\\u586b\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u52a0\\u6574\\u767e\\u6570\\uff0c\\u518d\\u52a0\\u6574\\u5341\\u6570\\u3002"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09\\uff0c\\u5c06370\\u62c6\\u6210300\\u548c70\\uff0c\\u5148\\u52a0\\u6574\\u767e\\u6570\\u518d\\u52a0\\u6574\\u5341\\u6570\\u3002"}	2026-08-13 11:05:10.776747	2026-08-13 11:05:10.776747
8e60b4f7-93d0-4187-b865-c90fc50342c6	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	计算 640 - 280 时，可以这样想：640 - 200 = 440，440 - 80 = ______。	null	"360"	"\\u586b\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u51cf\\u6574\\u767e\\u6570\\uff0c\\u518d\\u51cf\\u6574\\u5341\\u6570\\u3002"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09\\uff0c\\u5c06280\\u62c6\\u6210200\\u548c80\\uff0c\\u5148\\u51cf\\u6574\\u767e\\u6570\\u518d\\u51cf\\u6574\\u5341\\u6570\\u3002"}	2026-08-13 11:05:10.776748	2026-08-13 11:05:10.776749
6cd559f5-3c25-4247-8e7e-50f55f6dc9c1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	口算 58 + 37 时，可以先算 58 + 30 = 88，再算 88 + 7 = ______。	null	"95"	"\\u586b\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u52a0\\u6574\\u5341\\u6570\\uff0c\\u518d\\u52a0\\u4e00\\u4f4d\\u6570\\u3002"]	2	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\uff0c\\u628a37\\u62c6\\u621030\\u548c7\\uff0c\\u5148\\u52a0\\u6574\\u5341\\u6570\\u518d\\u52a0\\u4e00\\u4f4d\\u6570\\u3002"}	2026-08-13 11:05:10.77675	2026-08-13 11:05:10.77675
eb4da920-5c6c-4f66-be9a-02f1c11c434a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	口算 83 - 56 时，可以先算 83 - 50 = 33，再算 33 - 6 = ______。	null	"27"	"\\u586b\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u51cf\\u6574\\u5341\\u6570\\uff0c\\u518d\\u51cf\\u4e00\\u4f4d\\u6570\\u3002"]	2	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\uff0c\\u628a56\\u62c6\\u621050\\u548c6\\uff0c\\u5148\\u51cf\\u6574\\u5341\\u6570\\u518d\\u51cf\\u4e00\\u4f4d\\u6570\\u3002"}	2026-08-13 11:05:10.776751	2026-08-13 11:05:10.776752
bd120121-0ae4-4689-843c-e476c0d42c57	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	运动场的跑道1圈是400米，小明跑了5圈，他一共跑了几千米？______	null	"2"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef\\uff0c\\u5355\\u4f4d\\u53ef\\u5199\\u53ef\\u4e0d\\u5199"	["\\u5148\\u7b97\\u603b\\u7c73\\u6570\\uff0c\\u518d\\u6362\\u6210\\u5343\\u7c73\\u3002"]	3	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b97\\u603b\\u7c73\\u6570\\uff1a400\\u00d75=2000\\u7c73\\uff0c\\u518d\\u6362\\u7b97\\u6210\\u5343\\u7c73\\uff1a2000\\u7c73=2\\u5343\\u7c73\\u3002\\u8003\\u67e5\\u5343\\u7c73\\u4e0e\\u7c73\\u7684\\u6362\\u7b97\\u53ca\\u4e58\\u6cd5\\u3002"}	2026-08-13 11:05:10.779924	2026-08-13 11:05:10.77993
d0611211-3d04-4622-bd8e-aed3cf14a285	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	在□里填上合适的数，使竖式成立。 4□ + 2□ = 75，且两个加数十位上的数相差1，个位上的数相加等于15。这个竖式是：4□ + 2□ = 75。	[]	"45 + 30 = 75"	"\\u7b54\\u6848\\u4e0d\\u552f\\u4e00\\uff0c\\u6ee1\\u8db3\\u6761\\u4ef6\\u5373\\u53ef\\u3002\\u53c2\\u8003\\uff1a45+30=75"	["\\u5148\\u6839\\u636e\\u5341\\u4f4d\\u786e\\u5b9a\\u4e24\\u4e2a\\u52a0\\u6570\\u7684\\u5341\\u4f4d\\u662f4\\u548c2\\uff0c\\u518d\\u60f3\\u4e2a\\u4f4d\\u76f8\\u52a0\\u7b49\\u4e8e15\\u3002"]	3	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8bbe\\u4e24\\u4e2a\\u52a0\\u6570\\u4e3a4a\\u548c2b\\uff0c\\u521940+a+20+b=75\\uff0c\\u5373a+b=15\\uff0c\\u4e14\\u5341\\u4f4d\\u76f8\\u5dee1\\uff084-2=2\\uff0c\\u5df2\\u6ee1\\u8db3\\uff09\\uff0c\\u6240\\u4ee5\\u4e2a\\u4f4d\\u548c\\u4e3a15\\u5373\\u53ef\\uff0c\\u5982a=5,b=0\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\u7684\\u9006\\u5411\\u5e94\\u7528\\u3002"}	2026-08-13 11:05:10.776755	2026-08-13 11:05:10.776755
89c3bba0-54ce-4378-836a-8496795ce032	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	fill_blank	小马虎在计算一道两位数减两位数的减法题时，把减数十位上的3看成了5，个位上的6看成了8，得到的差是27。正确的差是______。	[]	"47"	"\\u7b54\\u6848\\u552f\\u4e00\\uff1a47"	["\\u5148\\u7b97\\u628a\\u51cf\\u6570\\u770b\\u5927\\u4e86\\u591a\\u5c11\\uff0c\\u518d\\u60f3\\u5dee\\u5e94\\u8be5\\u600e\\u4e48\\u8c03\\u6574\\u3002"]	3	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a\\u51cf\\u657036\\u770b\\u621058\\uff0c\\u591a\\u51cf\\u4e8658-36=22\\uff0c\\u6240\\u4ee5\\u6b63\\u786e\\u7684\\u5dee\\u5e94\\u6bd427\\u591a22\\uff0c\\u537327+22=49\\u3002\\u4f46\\u6ce8\\u610f\\uff1a\\u591a\\u51cf\\u4e8622\\uff0c\\u5dee\\u5e94\\u8be5\\u52a0\\u56de22\\uff0c27+22=49\\u3002\\u68c0\\u67e5\\uff1a\\u539f\\u5f0f\\u5e94\\u4e3a\\u88ab\\u51cf\\u6570-36=49\\uff0c\\u88ab\\u51cf\\u6570=85\\uff1b\\u770b\\u9519\\u540e85-58=27\\uff0c\\u7b26\\u5408\\u3002\\u6240\\u4ee5\\u6b63\\u786e\\u5dee\\u662f49\\u3002"}	2026-08-13 11:05:10.776756	2026-08-13 11:05:10.776757
ecfbef80-cf26-4ff4-a2b5-a8c87b994cf1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	笔算：560+370＝？	[]	"930"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u5217\\u7ad6\\u5f0f\\u65f6\\u6ce8\\u610f\\u5341\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002"]	1	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09\\uff1a\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u4e2a\\u4f4d0+0=0\\uff0c\\u5341\\u4f4d6+7=13\\uff0c\\u5411\\u767e\\u4f4d\\u8fdb1\\uff0c\\u767e\\u4f4d5+3+1=9\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u662f930\\u3002"}	2026-08-13 11:05:10.776757	2026-08-13 11:05:10.776758
c7565982-8dda-4831-8405-4ceb22b7c05a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	口算：35+34＝？	[]	"69"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u628a35\\u62c6\\u621030\\u548c5\\uff0c34\\u62c6\\u621030\\u548c4\\uff0c\\u5148\\u7b97\\u6574\\u5341\\u6570\\u76f8\\u52a0\\u3002"]	1	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\uff1a\\u5148\\u7b9730+30=60\\uff0c\\u518d\\u7b975+4=9\\uff0c\\u6700\\u540e60+9=69\\u3002"}	2026-08-13 11:05:10.776759	2026-08-13 11:05:10.776759
d9cefedb-a582-4e78-9ce0-8e8b81d82626	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	口算：82-47＝？	[]	"35"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u628a\\u51cf\\u657047\\u62c6\\u621040\\u548c7\\uff0c\\u5148\\u51cf\\u6574\\u5341\\u6570\\uff0c\\u518d\\u51cf\\u4e00\\u4f4d\\u6570\\u3002"]	1	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\uff1a\\u628a47\\u62c6\\u621040\\u548c7\\uff0c\\u5148\\u7b9782-40=42\\uff0c\\u518d\\u7b9742-7=35\\u3002"}	2026-08-13 11:05:10.77676	2026-08-13 11:05:10.776761
824f4e05-3d58-4977-a6a4-a6b7fd5593e9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	列竖式计算：370+480＝？	null	"850"	"\\u7ad6\\u5f0f\\u6b63\\u786e\\u3001\\u7ed3\\u679c\\u6b63\\u786e\\u3002"	["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u5341\\u4f4d\\u6ee1\\u5341\\u5411\\u767e\\u4f4d\\u8fdb1\\u3002"]	2	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09\\uff1a\\u4e2a\\u4f4d0+0=0\\uff0c\\u5341\\u4f4d7+8=15\\uff0c\\u5411\\u767e\\u4f4d\\u8fdb1\\uff0c\\u767e\\u4f4d3+4+1=8\\uff0c\\u7ed3\\u679c\\u662f850\\u3002"}	2026-08-13 11:05:10.776762	2026-08-13 11:05:10.776762
593d10ca-b15e-466a-b954-d5b63c8fee96	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	列竖式计算：520-360＝？	null	"160"	"\\u7ad6\\u5f0f\\u6b63\\u786e\\u3001\\u7ed3\\u679c\\u6b63\\u786e\\u3002"	["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\uff0c\\u5341\\u4f4d\\u4e0d\\u591f\\u51cf\\u4ece\\u767e\\u4f4d\\u90001\\u3002"]	2	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09\\uff1a\\u4e2a\\u4f4d0-0=0\\uff0c\\u5341\\u4f4d2\\u4e0d\\u591f\\u51cf6\\uff0c\\u4ece\\u767e\\u4f4d\\u90001\\uff0c12-6=6\\uff0c\\u767e\\u4f4d5\\u90001\\u540e\\u662f4\\uff0c4-3=1\\uff0c\\u7ed3\\u679c\\u662f160\\u3002"}	2026-08-13 11:05:10.776763	2026-08-13 11:05:10.776764
1ca9f9cb-bb50-4621-bb35-35613ae31dde	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	计算：48+37＝？	null	"85"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef\\u3002"	["\\u628a37\\u62c6\\u621030\\u548c7\\uff0c\\u5148\\u52a0\\u6574\\u5341\\u6570\\u3002"]	2	26	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff0c\\u62c6\\u6570\\u6cd5\\uff1a\\u5148\\u7b9748+30=78\\uff0c\\u518d\\u7b9778+7=85\\u3002"}	2026-08-13 11:05:10.776765	2026-08-13 11:05:10.776765
d81c7575-ebb9-4c9d-8706-bcd2acf90733	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	计算：73-48＝？	null	"25"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef\\u3002"	["\\u628a48\\u62c6\\u621040\\u548c8\\uff0c\\u5148\\u51cf\\u6574\\u5341\\u6570\\u3002"]	2	27	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff0c\\u62c6\\u6570\\u6cd5\\uff1a\\u5148\\u7b9773-40=33\\uff0c\\u518d\\u7b9733-8=25\\u3002"}	2026-08-13 11:05:10.776766	2026-08-13 11:05:10.776767
c8ed9e76-504b-46eb-8c59-32916b3556dc	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	估算下面各题，把得数大于500的算式序号写在括号里。① 620-180 ② 340+260 ③ 710-290 ④ 480+160 ⑤ 530-120 ⑥ 390+240	[]	"\\u2461\\u3001\\u2463\\u3001\\u2465"	"\\u5168\\u5bf9\\u5f97\\u6ee1\\u5206\\uff0c\\u6f0f\\u9009\\u6216\\u9519\\u9009\\u914c\\u60c5\\u6263\\u5206\\u3002"	["\\u628a\\u6bcf\\u4e2a\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u767e\\u6570\\u518d\\u53e3\\u7b97\\u3002", "\\u6ce8\\u610f\\u4f30\\u7b97\\u7ed3\\u679c\\u53ea\\u8981\\u5224\\u65ad\\u662f\\u5426\\u5927\\u4e8e500\\u3002"]	3	28	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u3002\\u2460620-180\\u2248440\\uff0c\\u5c0f\\u4e8e500\\uff1b\\u2461340+260\\u2248600\\uff0c\\u5927\\u4e8e500\\uff1b\\u2462710-290\\u2248420\\uff0c\\u5c0f\\u4e8e500\\uff1b\\u2463480+160\\u2248640\\uff0c\\u5927\\u4e8e500\\uff1b\\u2464530-120\\u2248410\\uff0c\\u5c0f\\u4e8e500\\uff1b\\u2465390+240\\u2248630\\uff0c\\u5927\\u4e8e500\\u3002"}	2026-08-13 11:05:10.776767	2026-08-13 11:05:10.776768
384dde04-2fa0-460a-bcf0-54e3d8fd1d3f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	一根长4分米的绳子，对折后再对折，每段绳子长多少厘米？______	null	"10"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef\\uff0c\\u5355\\u4f4d\\u53ef\\u5199\\u53ef\\u4e0d\\u5199"	["\\u5bf9\\u6298\\u4e24\\u6b21\\u662f\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u6bb5\\uff1f"]	3	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5bf9\\u6298\\u4e00\\u6b21\\u53d8\\u62102\\u6bb5\\uff0c\\u518d\\u5bf9\\u6298\\u4e00\\u6b21\\u53d8\\u62104\\u6bb5\\uff0c\\u6240\\u4ee5\\u6bcf\\u6bb5\\u957f4\\u5206\\u7c73\\u00f74=1\\u5206\\u7c73=10\\u5398\\u7c73\\u3002\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u6362\\u7b97\\u53ca\\u8fde\\u7eed\\u5e73\\u5747\\u5206\\u3002"}	2026-08-13 11:05:10.779931	2026-08-13 11:05:10.779932
5658abde-6053-472e-8deb-fa052291af05	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	小明在计算一道加法题时，把一个加数十位上的3看成了8，把另一个加数个位上的7看成了1，算得的结果是92。正确的结果应该是多少？	[]	"42"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c42\\u3002"	["\\u5148\\u7b97\\u770b\\u9519\\u540e\\u4e00\\u5171\\u591a\\u52a0\\u4e86\\u8fd8\\u662f\\u5c11\\u52a0\\u4e86\\u3002", "\\u5341\\u4f4d\\u591a5\\u662f50\\uff0c\\u4e2a\\u4f4d\\u5c116\\u662f6\\uff0c\\u62b5\\u6d88\\u540e\\u591a44\\u3002"]	3	29	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e24\\u4f4d\\u6570\\u52a0\\u51cf\\u6cd5\\u53e3\\u7b97\\u548c\\u9006\\u5411\\u63a8\\u7406\\u3002\\u628a\\u5341\\u4f4d3\\u770b\\u62108\\uff0c\\u591a\\u52a0\\u4e8650\\uff1b\\u4e2a\\u4f4d7\\u770b\\u62101\\uff0c\\u5c11\\u52a0\\u4e866\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u5171\\u591a\\u52a0\\u4e8644\\u3002\\u6b63\\u786e\\u7ed3\\u679c=92-44=48\\u3002"}	2026-08-13 11:05:10.776769	2026-08-13 11:05:10.77677
50d6c76a-d795-4647-84fb-9d5e4ccee1d1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	275d340a-e2e0-4976-9241-9140bd43f4f3	short_answer	一个数减去320，小马虎在计算时把被减数的百位数字6看成了9，把减数十位上的2看成了5，算得结果是280。正确的结果是多少？	[]	"250"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c250\\u3002"	["\\u88ab\\u51cf\\u6570\\u770b\\u5927\\uff0c\\u5dee\\u53d8\\u5927\\uff1b\\u51cf\\u6570\\u770b\\u5927\\uff0c\\u5dee\\u53d8\\u5c0f\\u3002", "\\u5148\\u7b97\\u591a\\u770b\\u7684300\\u548c\\u591a\\u51cf\\u768430\\uff0c\\u518d\\u8c03\\u6574\\u3002"]	3	30	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09\\u548c\\u9006\\u5411\\u63a8\\u7406\\u3002\\u88ab\\u51cf\\u6570\\u767e\\u4f4d6\\u770b\\u62109\\uff0c\\u591a\\u770b\\u4e86300\\uff0c\\u5dee\\u4f1a\\u591a300\\uff1b\\u51cf\\u6570\\u5341\\u4f4d2\\u770b\\u62105\\uff0c\\u591a\\u51cf\\u4e8630\\uff0c\\u5dee\\u4f1a\\u5c1130\\u3002\\u5408\\u8ba1\\u770b\\u9519\\u5bfc\\u81f4\\u5dee\\u591a270\\u3002\\u6b63\\u786e\\u5dee=280-270=10\\u3002"}	2026-08-13 11:05:10.77677	2026-08-13 11:05:10.776771
2154395c-9ae7-4cfd-a772-fe4abb180e8a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	计量比较长的路程，通常用什么单位？	[{"label": "A", "text": "\\u6beb\\u7c73", "is_correct": false}, {"label": "B", "text": "\\u5398\\u7c73", "is_correct": false}, {"label": "C", "text": "\\u5206\\u7c73", "is_correct": false}, {"label": "D", "text": "\\u5343\\u7c73", "is_correct": true}]	"D"	"\\u6b63\\u786e\\u9009\\u62e9 D \\u5f97\\u6ee1\\u5206"	["\\u60f3\\u60f3\\u4ece\\u5bb6\\u5230\\u5b66\\u6821\\u7684\\u8ddd\\u79bb\\u7528\\u4ec0\\u4e48\\u5355\\u4f4d\\u3002"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\uff0c\\u8ba1\\u91cf\\u6bd4\\u8f83\\u957f\\u7684\\u8def\\u7a0b\\u901a\\u5e38\\u7528\\u5343\\u7c73\\u4f5c\\u5355\\u4f4d\\uff0c\\u6545\\u9009 D\\u3002"}	2026-08-13 11:05:10.779892	2026-08-13 11:05:10.779896
edc197cb-bdd9-44da-94e9-d8d5d3832d12	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	下面哪个长度最接近 1 分米？	[{"label": "A", "text": "\\u4e00\\u652f\\u94c5\\u7b14\\u7684\\u957f\\u5ea6", "is_correct": false}, {"label": "B", "text": "\\u4e00\\u5f20\\u94f6\\u884c\\u5361\\u7684\\u539a\\u5ea6", "is_correct": false}, {"label": "C", "text": "\\u624b\\u638c\\u7684\\u5bbd\\u5ea6", "is_correct": true}, {"label": "D", "text": "\\u6559\\u5ba4\\u95e8\\u7684\\u9ad8\\u5ea6", "is_correct": false}]	"C"	"\\u6b63\\u786e\\u9009\\u62e9 C \\u5f97\\u6ee1\\u5206"	["\\u7528\\u624b\\u6bd4\\u5212\\u4e00\\u4e0b 1 \\u5206\\u7c73\\u6709\\u591a\\u957f\\u3002"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "1 \\u5206\\u7c73\\u7ea6\\u7b49\\u4e8e\\u624b\\u638c\\u7684\\u5bbd\\u5ea6\\uff1b\\u94c5\\u7b14\\u957f\\u7ea6 2 \\u5206\\u7c73\\uff0c\\u94f6\\u884c\\u5361\\u539a\\u5ea6\\u7ea6 1 \\u6beb\\u7c73\\uff0c\\u95e8\\u9ad8\\u7ea6 2 \\u7c73\\uff0c\\u6545\\u9009 C\\u3002"}	2026-08-13 11:05:10.779897	2026-08-13 11:05:10.779898
a68aa435-abf7-4bb7-805b-e21357f1bde4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	1 厘米等于多少毫米？	[{"label": "A", "text": "1 \\u6beb\\u7c73", "is_correct": false}, {"label": "B", "text": "10 \\u6beb\\u7c73", "is_correct": true}, {"label": "C", "text": "100 \\u6beb\\u7c73", "is_correct": false}, {"label": "D", "text": "5 \\u6beb\\u7c73", "is_correct": false}]	"B"	"\\u6b63\\u786e\\u9009\\u62e9 B \\u5f97\\u6ee1\\u5206"	["\\u56de\\u5fc6\\u5398\\u7c73\\u548c\\u6beb\\u7c73\\u4e4b\\u95f4\\u7684\\u8fdb\\u7387\\u3002"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\uff0c1 \\u5398\\u7c73=10 \\u6beb\\u7c73\\uff0c\\u6545\\u9009 B\\u3002"}	2026-08-13 11:05:10.779898	2026-08-13 11:05:10.779899
632b8877-716f-4b53-b82b-d74d3f0b2a79	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	学校操场跑道一圈长 400 米，小明跑了 5 圈，一共跑了多少千米？	[{"label": "A", "text": "2000 \\u5343\\u7c73", "is_correct": false}, {"label": "B", "text": "200 \\u5343\\u7c73", "is_correct": false}, {"label": "C", "text": "2 \\u5343\\u7c73", "is_correct": true}, {"label": "D", "text": "20 \\u5343\\u7c73", "is_correct": false}]	"C"	"\\u6b63\\u786e\\u9009\\u62e9 C \\u5f97\\u6ee1\\u5206\\u3002"	["\\u5148\\u7b97\\u51fa\\u603b\\u7c73\\u6570\\uff0c\\u518d\\u6362\\u7b97\\u6210\\u5343\\u7c73\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b97 5 \\u5708\\u5171 400\\u00d75=2000 \\u7c73\\uff0c\\u518d\\u628a 2000 \\u7c73\\u6362\\u7b97\\u6210 2 \\u5343\\u7c73\\u3002\\u8003\\u67e5\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u3002"}	2026-08-13 11:05:10.7799	2026-08-13 11:05:10.7799
c5bd5586-9f0c-42a2-b641-bba8ac2b10ab	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	一根绳子长 4 分米，对折再对折后，每段长多少厘米？	[{"label": "A", "text": "1 \\u5398\\u7c73", "is_correct": false}, {"label": "B", "text": "10 \\u5398\\u7c73", "is_correct": true}, {"label": "C", "text": "2 \\u5398\\u7c73", "is_correct": false}, {"label": "D", "text": "20 \\u5398\\u7c73", "is_correct": false}]	"B"	"\\u6b63\\u786e\\u9009\\u62e9 B \\u5f97\\u6ee1\\u5206\\u3002"	["\\u5bf9\\u6298\\u4e24\\u6b21\\u5c31\\u662f\\u5e73\\u5747\\u5206\\u6210 4 \\u6bb5\\uff0c\\u5148\\u7b97\\u6bcf\\u6bb5\\u51e0\\u5206\\u7c73\\uff0c\\u518d\\u6362\\u6210\\u5398\\u7c73\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5bf9\\u6298\\u4e24\\u6b21\\uff0c\\u7ef3\\u5b50\\u88ab\\u5e73\\u5747\\u5206\\u6210 4 \\u6bb5\\uff0c\\u6bcf\\u6bb5\\u957f 4\\u00f74=1 \\u5206\\u7c73\\uff0c1 \\u5206\\u7c73=10 \\u5398\\u7c73\\u3002\\u8003\\u67e5\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u3002"}	2026-08-13 11:05:10.779903	2026-08-13 11:05:10.779903
54f5d294-d844-4a8a-995e-905697e64685	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	1 吨铁和 1000 千克棉花相比，哪个重？	[{"label": "A", "text": "1 \\u5428\\u94c1\\u91cd", "is_correct": false}, {"label": "B", "text": "1000 \\u5343\\u514b\\u68c9\\u82b1\\u91cd", "is_correct": false}, {"label": "C", "text": "\\u4e00\\u6837\\u91cd", "is_correct": true}, {"label": "D", "text": "\\u65e0\\u6cd5\\u6bd4\\u8f83", "is_correct": false}]	"C"	"\\u6b63\\u786e\\u9009\\u62e9 C \\u5f97\\u6ee1\\u5206\\u3002"	["\\u5148\\u628a 1 \\u5428\\u6362\\u6210\\u5343\\u514b\\u518d\\u6bd4\\u8f83\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "1 \\u5428=1000 \\u5343\\u514b\\uff0c\\u6240\\u4ee5 1 \\u5428\\u94c1\\u548c 1000 \\u5343\\u514b\\u68c9\\u82b1\\u8d28\\u91cf\\u76f8\\u540c\\uff0c\\u4e00\\u6837\\u91cd\\u3002\\u8003\\u67e5\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u3002"}	2026-08-13 11:05:10.779904	2026-08-13 11:05:10.779905
0e74d260-033c-4c4e-8885-5b6ebc5b65b0	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	short_answer	在○里填上“＞”“＜”或“=”。\n（1）3分米○30厘米\n（2）1千米○999米\n（3）5吨○5000千克	null	"\\uff081\\uff09=\\uff1b\\uff082\\uff09\\uff1e\\uff1b\\uff083\\uff09="	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51716\\u5206"	["\\u5148\\u628a\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u76f8\\u540c\\u5355\\u4f4d\\u518d\\u6bd4\\u8f83\\u3002"]	2	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\uff081\\u5206\\u7c73=10\\u5398\\u7c73\\uff0c1\\u5343\\u7c73=1000\\u7c73\\uff09\\u548c\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\uff081\\u5428=1000\\u5343\\u514b\\uff09\\uff0c\\u5148\\u7edf\\u4e00\\u5355\\u4f4d\\u518d\\u6bd4\\u8f83\\u3002"}	2026-08-13 11:05:10.779932	2026-08-13 11:05:10.779933
88e107c0-83f8-4d9f-b42e-ea37ac8986ae	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	3 千米 500 米等于多少米？	[{"label": "A", "text": "3500 \\u7c73", "is_correct": true}, {"label": "B", "text": "3050 \\u7c73", "is_correct": false}, {"label": "C", "text": "3005 \\u7c73", "is_correct": false}, {"label": "D", "text": "5300 \\u7c73", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u62e9 A \\u5f97\\u6ee1\\u5206\\u3002"	["\\u5148\\u628a 3 \\u5343\\u7c73\\u6362\\u6210\\u7c73\\uff0c\\u518d\\u52a0 500 \\u7c73\\u3002"]	2	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u628a 3 \\u5343\\u7c73\\u6362\\u7b97\\u6210 3000 \\u7c73\\uff0c\\u518d\\u52a0\\u4e0a 500 \\u7c73\\uff0c\\u5f97\\u5230 3500 \\u7c73\\u3002\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\uff08\\u5343\\u7c73\\u548c\\u7c73\\uff09\\u3002"}	2026-08-13 11:05:10.779905	2026-08-13 11:05:10.779906
a45fb93d-6d96-4b36-8339-059eeca0384c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	学校操场跑道一圈长 400 米，小明跑了 5 圈，他一共跑了多少千米？	[{"label": "A", "text": "2000 \\u5343\\u7c73", "is_correct": false}, {"label": "B", "text": "2 \\u5343\\u7c73", "is_correct": true}, {"label": "C", "text": "200 \\u5343\\u7c73", "is_correct": false}, {"label": "D", "text": "20 \\u5343\\u7c73", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97 1 \\u5206"	["\\u5148\\u7b97\\u603b\\u7c73\\u6570\\uff0c\\u518d\\u6362\\u6210\\u5343\\u7c73\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b97\\u603b\\u7c73\\u6570\\uff1a400\\u00d75=2000\\uff08\\u7c73\\uff09\\uff0c\\u518d\\u6362\\u7b97\\u6210\\u5343\\u7c73\\uff1a2000 \\u7c73=2 \\u5343\\u7c73\\u3002\\u8003\\u67e5\\u5343\\u7c73\\u4e0e\\u7c73\\u7684\\u6362\\u7b97\\u3002"}	2026-08-13 11:05:10.779907	2026-08-13 11:05:10.779907
4761deb2-63b0-4003-ab0e-f3d31cd1d9a4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	一辆货车自重 2 吨，装满货物后共重 5 吨，货物重多少千克？	[{"label": "A", "text": "3000 \\u5343\\u514b", "is_correct": true}, {"label": "B", "text": "300 \\u5343\\u514b", "is_correct": false}, {"label": "C", "text": "3 \\u5343\\u514b", "is_correct": false}, {"label": "D", "text": "30 \\u5343\\u514b", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97 1 \\u5206"	["\\u5148\\u7b97\\u8d27\\u7269\\u91cd\\u51e0\\u5428\\uff0c\\u518d\\u6362\\u6210\\u5343\\u514b\\u3002"]	3	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b97\\u8d27\\u7269\\u91cd\\uff1a5-2=3\\uff08\\u5428\\uff09\\uff0c\\u518d\\u6362\\u7b97\\u6210\\u5343\\u514b\\uff1a3 \\u5428=3000 \\u5343\\u514b\\u3002\\u8003\\u67e5\\u5428\\u4e0e\\u5343\\u514b\\u7684\\u6362\\u7b97\\u53ca\\u51cf\\u6cd5\\u3002"}	2026-08-13 11:05:10.779908	2026-08-13 11:05:10.779911
69269acd-fc6e-4518-bf58-b5da3965b31b	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	mcq	一根绳子长 2 米，用去 3 分米，还剩多少分米？	[{"label": "A", "text": "17 \\u5206\\u7c73", "is_correct": true}, {"label": "B", "text": "197 \\u5206\\u7c73", "is_correct": false}, {"label": "C", "text": "1 \\u7c73 7 \\u5206\\u7c73", "is_correct": false}, {"label": "D", "text": "1 \\u7c73 97 \\u5398\\u7c73", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97 1 \\u5206"	["\\u5148\\u628a 2 \\u7c73\\u6362\\u6210\\u591a\\u5c11\\u5206\\u7c73\\u3002"]	3	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7edf\\u4e00\\u5355\\u4f4d\\uff1a2 \\u7c73 = 20 \\u5206\\u7c73\\uff0c20 \\u5206\\u7c73 - 3 \\u5206\\u7c73 = 17 \\u5206\\u7c73\\u3002\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u53ca\\u51cf\\u6cd5\\u3002"}	2026-08-13 11:05:10.779912	2026-08-13 11:05:10.779913
2d98d76f-1dda-4052-b78d-ee29ee7e10a3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	70厘米=（ ）分米	[]	"7"	"\\u586b\\u5bf9\\u5f971\\u5206"	["10\\u5398\\u7c73\\u662f1\\u5206\\u7c73"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u5206\\u7c73=10\\u5398\\u7c73\\uff0c70\\u5398\\u7c73\\u91cc\\u9762\\u67097\\u4e2a10\\u5398\\u7c73\\uff0c\\u6240\\u4ee570\\u5398\\u7c73=7\\u5206\\u7c73\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c73=10\\u5398\\u7c73\\u3001\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.779914	2026-08-13 11:05:10.779914
a6cb5547-7d27-496e-9af4-1e4beea80aec	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	3厘米=（ ）毫米	[]	"30"	"\\u586b\\u5bf9\\u5f971\\u5206"	["1\\u5398\\u7c73=10\\u6beb\\u7c73"]	1	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u5398\\u7c73=10\\u6beb\\u7c73\\uff0c3\\u5398\\u7c73\\u5c31\\u662f3\\u4e2a10\\u6beb\\u7c73\\uff0c\\u537330\\u6beb\\u7c73\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c73=10\\u6beb\\u7c73\\u3001\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.779915	2026-08-13 11:05:10.779916
e171cbb2-ba03-48fe-ad8d-edb1cba8177e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	5吨=（ ）千克	[]	"5000"	"\\u586b\\u5bf9\\u5f971\\u5206"	["1\\u5428=1000\\u5343\\u514b"]	1	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u5428=1000\\u5343\\u514b\\uff0c5\\u5428\\u5c31\\u662f5\\u4e2a1000\\u5343\\u514b\\uff0c\\u53735000\\u5343\\u514b\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5428=1000\\u5343\\u514b\\u3001\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.779916	2026-08-13 11:05:10.779917
848f4e3c-5b2d-4c07-a066-11085fbec327	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	3000千克=（ ）吨	null	"3"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51711\\u5206"	["1000\\u5343\\u514b=1\\u5428"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u5428=1000\\u5343\\u514b\\uff0c3000\\u5343\\u514b\\u91cc\\u9762\\u67093\\u4e2a1000\\u5343\\u514b\\uff0c\\u53733\\u5428\\u3002"}	2026-08-13 11:05:10.779917	2026-08-13 11:05:10.779918
b6958141-24a1-4fa5-8b87-2c8e5075e639	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	60毫米=（ ）厘米	null	"6"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51711\\u5206"	["10\\u6beb\\u7c73=1\\u5398\\u7c73"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u5398\\u7c73=10\\u6beb\\u7c73\\uff0c60\\u6beb\\u7c73\\u91cc\\u9762\\u67096\\u4e2a10\\u6beb\\u7c73\\uff0c\\u53736\\u5398\\u7c73\\u3002"}	2026-08-13 11:05:10.779919	2026-08-13 11:05:10.779919
6241e651-cf81-45c1-8030-0e29652c6e8f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	8分米=（ ）厘米	null	"80"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51711\\u5206"	["1\\u5206\\u7c73=10\\u5398\\u7c73"]	2	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u5206\\u7c73=10\\u5398\\u7c73\\uff0c8\\u5206\\u7c73\\u662f8\\u4e2a10\\u5398\\u7c73\\uff0c\\u537380\\u5398\\u7c73\\u3002"}	2026-08-13 11:05:10.77992	2026-08-13 11:05:10.779921
15f36c3f-9b6a-411a-9430-674db8810528	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	5米=（ ）分米	null	"50"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51711\\u5206"	["1\\u7c73=10\\u5206\\u7c73"]	2	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6839\\u636e1\\u7c73=10\\u5206\\u7c73\\uff0c5\\u7c73\\u662f5\\u4e2a10\\u5206\\u7c73\\uff0c\\u537350\\u5206\\u7c73\\u3002"}	2026-08-13 11:05:10.779922	2026-08-13 11:05:10.779922
f8bedef5-590d-4daf-9107-4b28d6398aa9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	fill_blank	把一根长2米的木料，锯成同样长的4根做凳子腿。这个凳子的高大约是多少厘米？______	null	"50"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef\\uff0c\\u5355\\u4f4d\\u53ef\\u5199\\u53ef\\u4e0d\\u5199"	["\\u5148\\u6362\\u7b97\\u6210\\u5398\\u7c73\\uff0c\\u518d\\u5e73\\u5747\\u5206\\u3002"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7edf\\u4e00\\u5355\\u4f4d\\uff1a2\\u7c73=20\\u5206\\u7c73=200\\u5398\\u7c73\\uff1b\\u952f\\u62104\\u6839\\u540c\\u6837\\u957f\\u7684\\u51f3\\u5b50\\u817f\\uff0c\\u6bcf\\u6839\\u957f200\\u00f74=50\\u5398\\u7c73\\u3002\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u6362\\u7b97\\uff08\\u7c73\\u3001\\u5206\\u7c73\\u3001\\u5398\\u7c73\\uff09\\u53ca\\u9664\\u6cd5\\u5e94\\u7528\\u3002"}	2026-08-13 11:05:10.779923	2026-08-13 11:05:10.779923
467e1555-0725-4de0-b9ac-03f19cb3d72e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	short_answer	一根绳子长2米，剪成同样长的5段，每段长多少厘米？	null	"2\\u7c73=200\\u5398\\u7c73\\uff0c200\\u00f75=40\\uff08\\u5398\\u7c73\\uff09"	"\\u6362\\u7b97\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f973\\u5206\\uff0c\\u51715\\u5206"	["\\u5148\\u628a2\\u7c73\\u6362\\u7b97\\u6210\\u5398\\u7c73\\uff0c\\u518d\\u5e73\\u5747\\u5206\\u3002"]	2	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\uff081\\u7c73=100\\u5398\\u7c73\\uff09\\u548c\\u9664\\u6cd5\\u8ba1\\u7b97\\u3002\\u5148\\u7edf\\u4e00\\u5355\\u4f4d\\uff0c\\u518d\\u5e73\\u5747\\u5206\\u3002"}	2026-08-13 11:05:10.779934	2026-08-13 11:05:10.779934
07916294-dd8d-48a1-be5d-53c2ef03a524	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	short_answer	一根木头长3米，王师傅把它锯成5分米长的小段，最多可以锯成几段？需要锯几次？	null	"6\\u6bb5\\uff0c\\u952f5\\u6b21"	"\\u6bb5\\u6570\\u6b63\\u786e\\u5f97\\u4e00\\u534a\\u5206\\uff0c\\u952f\\u7684\\u6b21\\u6570\\u6b63\\u786e\\u5f97\\u53e6\\u4e00\\u534a\\u5206\\u3002"	["\\u5148\\u7edf\\u4e00\\u5355\\u4f4d\\uff0c\\u518d\\u7b97\\u6bb5\\u6570\\uff1b\\u952f\\u7684\\u6b21\\u6570\\u6bd4\\u6bb5\\u6570\\u5c111\\u3002"]	3	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u628a3\\u7c73\\u6362\\u7b97\\u621030\\u5206\\u7c73\\uff0c30\\u00f75=6\\uff08\\u6bb5\\uff09\\uff0c\\u952f\\u62106\\u6bb5\\u9700\\u8981\\u952f6-1=5\\uff08\\u6b21\\uff09\\u3002\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u53ca\\u952f\\u6728\\u5934\\u95ee\\u9898\\uff08\\u952f\\u7684\\u6b21\\u6570\\u6bd4\\u6bb5\\u6570\\u5c111\\uff09\\u3002"}	2026-08-13 11:05:10.779935	2026-08-13 11:05:10.779936
c9e6e09b-537e-4aba-8c3e-74e486d3dc04	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	short_answer	一根铁丝长2米，第一次用去5分米，第二次用去40厘米，还剩多少分米？	null	"11\\u5206\\u7c73"	"\\u5355\\u4f4d\\u6362\\u7b97\\u6b63\\u786e\\u5f97\\u4e00\\u534a\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f97\\u53e6\\u4e00\\u534a\\u5206\\u3002"	["\\u5148\\u628a2\\u7c73\\u548c40\\u5398\\u7c73\\u90fd\\u6362\\u7b97\\u6210\\u5206\\u7c73\\uff0c\\u518d\\u76f8\\u51cf\\u3002"]	3	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u628a2\\u7c73\\u6362\\u7b97\\u621020\\u5206\\u7c73\\uff0c40\\u5398\\u7c73\\u6362\\u7b97\\u62104\\u5206\\u7c73\\uff0c\\u518d\\u752820-5-4=11\\uff08\\u5206\\u7c73\\uff09\\u3002\\u8003\\u67e5\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u53ca\\u7b80\\u5355\\u8ba1\\u7b97\\u3002"}	2026-08-13 11:05:10.779936	2026-08-13 11:05:10.779937
4f3926f7-4bd7-4dc0-9bdb-e61a289c00bf	c48eadf1-a564-4f86-9806-c3dfbadd04f8	d3a50c5f-7c17-41e1-8d5d-c5235179a9dc	short_answer	一根4分米长的绳子，对折再对折后，每段长多少厘米？	null	"10\\u5398\\u7c73"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f97\\u4e00\\u534a\\u5206\\uff0c\\u5355\\u4f4d\\u6362\\u7b97\\u6b63\\u786e\\u5f97\\u53e6\\u4e00\\u534a\\u5206\\u3002"	["\\u5bf9\\u6298\\u518d\\u5bf9\\u6298\\u662f\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u6bb5\\uff1f\\u5148\\u7b97\\u6bcf\\u6bb5\\u51e0\\u5206\\u7c73\\uff0c\\u518d\\u5316\\u6210\\u5398\\u7c73\\u3002"]	3	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5bf9\\u6298\\u518d\\u5bf9\\u6298\\u5c31\\u662f\\u628a\\u7ef3\\u5b50\\u5e73\\u5747\\u5206\\u62104\\u6bb5\\uff0c\\u5148\\u7b97\\u6bcf\\u6bb5\\u957f\\uff1a4\\u00f74=1\\uff08\\u5206\\u7c73\\uff09\\uff0c\\u518d\\u6362\\u7b97\\u5355\\u4f4d\\uff1a1\\u5206\\u7c73=10\\u5398\\u7c73\\u3002\\u8003\\u67e5\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c73=10\\u5398\\u7c73\\u7684\\u6362\\u7b97\\u3002"}	2026-08-13 11:05:10.779938	2026-08-13 11:05:10.779939
e9159c71-8927-4ec3-a351-e9db8b9b3a1c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	验算 456+278=734 是否正确，下面哪种方法可以？	[{"label": "A", "text": "734-456", "is_correct": true}, {"label": "B", "text": "734+456", "is_correct": false}, {"label": "C", "text": "456-278", "is_correct": false}, {"label": "D", "text": "278+734", "is_correct": false}]	"A"	"\\u9009\\u5bf9A\\u5f97\\u6ee1\\u5206"	["\\u7528\\u548c\\u51cf\\u53bb\\u4e00\\u4e2a\\u52a0\\u6570\\uff0c\\u770b\\u7ed3\\u679c\\u662f\\u5426\\u7b49\\u4e8e\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\u3002"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u52a0\\u6cd5\\u9a8c\\u7b97\\u53ef\\u4ee5\\u7528\\u548c\\u51cf\\u4e00\\u4e2a\\u52a0\\u6570\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\uff0c\\u6240\\u4ee5734-456=278\\uff0c\\u6b63\\u786e\\u3002\\u8003\\u67e5\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.782623	2026-08-13 11:05:10.782627
365bea07-ec51-4509-ad5c-68599c896304	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	计算 376+284，正确的是（ ）。	[{"label": "A", "text": "650", "is_correct": false}, {"label": "B", "text": "660", "is_correct": true}, {"label": "C", "text": "670", "is_correct": false}, {"label": "D", "text": "680", "is_correct": false}]	"B"	"\\u9009\\u5bf9B\\u5f97\\u6ee1\\u5206"	["\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u6ee1\\u5341\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "376+284\\uff1a\\u4e2a\\u4f4d6+4=10\\uff0c\\u51990\\u5411\\u5341\\u4f4d\\u8fdb1\\uff1b\\u5341\\u4f4d7+8+1=16\\uff0c\\u51996\\u5411\\u767e\\u4f4d\\u8fdb1\\uff1b\\u767e\\u4f4d3+2+1=6\\uff0c\\u7ed3\\u679c\\u662f660\\u3002\\u8003\\u67e5\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5\\u3002"}	2026-08-13 11:05:10.782628	2026-08-13 11:05:10.782628
bb1dc3d1-6761-46c4-9586-89fd06f00d0c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	计算 803-495，正确的是（ ）。	[{"label": "A", "text": "308", "is_correct": true}, {"label": "B", "text": "318", "is_correct": false}, {"label": "C", "text": "408", "is_correct": false}, {"label": "D", "text": "418", "is_correct": false}]	"A"	"\\u9009\\u5bf9A\\u5f97\\u6ee1\\u5206"	["\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u8981\\u8fde\\u7eed\\u5411\\u524d\\u4e00\\u4f4d\\u501f1\\u3002"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "803-495\\uff1a\\u4e2a\\u4f4d3\\u4e0d\\u591f\\u51cf5\\uff0c\\u4ece\\u5341\\u4f4d\\u501f1\\uff0c\\u5341\\u4f4d\\u662f0\\uff0c\\u518d\\u4ece\\u767e\\u4f4d\\u501f1\\uff0c\\u4e2a\\u4f4d13-5=8\\uff1b\\u5341\\u4f4d9-9=0\\uff1b\\u767e\\u4f4d7-4=3\\uff0c\\u7ed3\\u679c\\u662f308\\u3002\\u8003\\u67e5\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u3002"}	2026-08-13 11:05:10.782629	2026-08-13 11:05:10.78263
4f399ffa-37ff-4a6b-8b9d-94bdf72bb5d8	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	图书馆上午借出图书 268 本，下午借出 197 本。这一天一共借出多少本？下面哪个算式正确？	[{"label": "A", "text": "268+197=465", "is_correct": true}, {"label": "B", "text": "268-197=71", "is_correct": false}, {"label": "C", "text": "268+197=365", "is_correct": false}, {"label": "D", "text": "268-197=161", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aA"	["\\u6c42\\u4e00\\u5171\\u7528\\u52a0\\u6cd5\\uff0c\\u6ce8\\u610f\\u8fde\\u7eed\\u8fdb\\u4f4d\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u5171\\u501f\\u51fa\\u591a\\u5c11\\u672c\\uff0c\\u7528\\u52a0\\u6cd5\\u3002268+197\\uff1a\\u4e2a\\u4f4d8+7=15\\uff0c\\u51995\\u8fdb1\\uff1b\\u5341\\u4f4d6+9+1=16\\uff0c\\u51996\\u8fdb1\\uff1b\\u767e\\u4f4d2+1+1=4\\uff0c\\u7ed3\\u679c\\u662f465\\u3002\\u9009\\u9879C\\u5341\\u4f4d\\u6f0f\\u52a0\\u8fdb\\u4f4d\\uff0cB\\u3001D\\u662f\\u51cf\\u6cd5\\uff0c\\u4e0d\\u7b26\\u5408\\u9898\\u610f\\u3002"}	2026-08-13 11:05:10.782631	2026-08-13 11:05:10.782631
69803068-5538-4c2c-a5b7-04600b75471f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	验算 623-348=275 是否正确，下面哪种方法可以？	[{"label": "A", "text": "\\u7528 275+348\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e 623", "is_correct": true}, {"label": "B", "text": "\\u7528 623+275\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e 348", "is_correct": false}, {"label": "C", "text": "\\u7528 348-275\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e 623", "is_correct": false}, {"label": "D", "text": "\\u7528 623-275\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e 348", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aA"	["\\u5dee + \\u51cf\\u6570 = \\u88ab\\u51cf\\u6570\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\uff1a\\u7528\\u5dee\\u52a0\\u51cf\\u6570\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e\\u88ab\\u51cf\\u6570\\u3002275+348=623\\uff0c\\u6240\\u4ee5\\u539f\\u8ba1\\u7b97\\u6b63\\u786e\\u3002\\u9009\\u9879B\\u3001C\\u3001D\\u90fd\\u662f\\u9519\\u8bef\\u7684\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.782632	2026-08-13 11:05:10.782633
e070cda7-b7e7-4fff-ac2c-0de119b55ed1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	计算 517+385，下面哪个竖式写法是正确的？	[{"label": "A", "text": "5 1 7\\n+ 3 8 5\\n-------\\n  9 0 2", "is_correct": true}, {"label": "B", "text": "5 1 7\\n+ 3 8 5\\n-------\\n  8 9 2", "is_correct": false}, {"label": "C", "text": "5 1 7\\n+ 3 8 5\\n-------\\n  9 1 2", "is_correct": false}, {"label": "D", "text": "5 1 7\\n+ 3 8 5\\n-------\\n  8 0 2", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aA"	["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u6ee1\\u5341\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\uff1a\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\u3002\\u4e2a\\u4f4d7+5=12\\uff0c\\u51992\\u8fdb1\\uff1b\\u5341\\u4f4d1+8+1=10\\uff0c\\u51990\\u8fdb1\\uff1b\\u767e\\u4f4d5+3+1=9\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u662f902\\u3002\\u9009\\u9879B\\u5341\\u4f4d\\u5fd8\\u52a0\\u8fdb\\u4f4d\\uff0cC\\u4e2a\\u4f4d\\u7b97\\u9519\\uff0cD\\u5341\\u4f4d\\u6f0f\\u52a0\\u8fdb\\u4f4d\\u3002"}	2026-08-13 11:05:10.782634	2026-08-13 11:05:10.782634
3a6e8df7-046e-48cf-9311-2e511e5defb1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	计算 405-128，差的十位上是几？	[{"label": "A", "text": "7", "is_correct": true}, {"label": "B", "text": "8", "is_correct": false}, {"label": "C", "text": "6", "is_correct": false}, {"label": "D", "text": "9", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aA"	["\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\u5411\\u5341\\u4f4d\\u90001\\uff0c\\u5341\\u4f4d\\u88ab\\u9000\\u540e\\u8981\\u5c111\\u3002"]	2	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\uff1a\\u4e2a\\u4f4d5-8\\u4e0d\\u591f\\u51cf\\uff0c\\u4ece\\u5341\\u4f4d\\u90001\\u5f5310\\uff0c15-8=7\\uff1b\\u5341\\u4f4d0\\u88ab\\u9000\\u540e\\u662f9\\uff0c9-2=7\\uff0c\\u6240\\u4ee5\\u5dee\\u7684\\u5341\\u4f4d\\u662f7\\u3002\\u9009\\u9879B\\u662f\\u672a\\u9000\\u4f4d\\u76f4\\u63a5\\u7b978-2\\uff0cC\\u662f\\u8bef\\u7b97\\uff0cD\\u662f\\u5341\\u4f4d\\u9000\\u4f4d\\u540e\\u672a\\u51cf2\\u3002"}	2026-08-13 11:05:10.782635	2026-08-13 11:05:10.782636
9121d0b0-4afb-490e-967c-9ecc823ca7e5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	学校图书室有故事书 456 本，科技书比故事书少 189 本，连环画比科技书多 67 本。连环画有多少本？	[{"label": "A", "text": "334 \\u672c", "is_correct": true}, {"label": "B", "text": "200 \\u672c", "is_correct": false}, {"label": "C", "text": "378 \\u672c", "is_correct": false}, {"label": "D", "text": "712 \\u672c", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u7b97\\u51fa\\u79d1\\u6280\\u4e66\\u7684\\u672c\\u6570\\uff0c\\u518d\\u7b97\\u8fde\\u73af\\u753b\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u79d1\\u6280\\u4e66\\uff1a456-189=267\\uff08\\u672c\\uff09\\uff1b\\u518d\\u6c42\\u8fde\\u73af\\u753b\\uff1a267+67=334\\uff08\\u672c\\uff09\\u3002\\u8003\\u67e5\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u548c\\u52a0\\u6cd5\\u7684\\u7efc\\u5408\\u5e94\\u7528\\u3002"}	2026-08-13 11:05:10.782637	2026-08-13 11:05:10.782638
d6dd3a3c-dc57-432e-a042-9b08afc83a62	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	小明在计算一道减法题时，把减数十位上的 3 看成了 8，结果得到的差是 254。正确的差应该是多少？	[{"label": "A", "text": "204", "is_correct": false}, {"label": "B", "text": "254", "is_correct": false}, {"label": "C", "text": "284", "is_correct": false}, {"label": "D", "text": "304", "is_correct": true}]	"D"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u51cf\\u6570\\u53d8\\u5927\\u4e86\\uff0c\\u5dee\\u4f1a\\u600e\\u6837\\u53d8\\u5316\\uff1f\\u591a\\u51cf\\u4e86\\u591a\\u5c11\\uff1f"]	3	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a\\u51cf\\u6570\\u5341\\u4f4d\\u4e0a\\u76843\\u770b\\u62108\\uff0c\\u51cf\\u6570\\u591a\\u51cf\\u4e8650\\uff0c\\u6240\\u4ee5\\u5dee\\u6bd4\\u6b63\\u786e\\u5dee\\u5c1150\\u3002\\u7528\\u9519\\u8bef\\u5dee254\\u52a0\\u4e0a50\\u5f97\\u5230\\u6b63\\u786e\\u5dee304\\u3002\\u8003\\u67e5\\u51cf\\u6cd5\\u4e2d\\u51cf\\u6570\\u53d8\\u5316\\u5bf9\\u5dee\\u7684\\u5f71\\u54cd\\uff0c\\u9700\\u9006\\u5411\\u63a8\\u7406\\u3002"}	2026-08-13 11:05:10.782638	2026-08-13 11:05:10.782639
eea7fbb6-dd0e-4b7d-82d1-ede83b97448c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	mcq	下面哪个算式的结果最接近 500？	[{"label": "A", "text": "703-298", "is_correct": false}, {"label": "B", "text": "612-109", "is_correct": true}, {"label": "C", "text": "389+198", "is_correct": false}, {"label": "D", "text": "456+98", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u5206\\u522b\\u4f30\\u7b97\\u6bcf\\u4e2a\\u7b97\\u5f0f\\u7684\\u7ed3\\u679c\\uff0c\\u518d\\u6bd4\\u8f83\\u8c01\\u6700\\u63a5\\u8fd1500\\u3002"]	3	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f30\\u7b97\\u5404\\u9009\\u9879\\uff1a703-298\\u2248700-300=400\\uff1b612-109\\u2248610-110=500\\uff1b389+198\\u2248400+200=600\\uff1b456+98\\u2248460+100=560\\u3002\\u6700\\u63a5\\u8fd1500\\u7684\\u662fB\\u3002\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u52a0\\u51cf\\u6cd5\\u7684\\u4f30\\u7b97\\u53ca\\u6570\\u611f\\u3002"}	2026-08-13 11:05:10.78264	2026-08-13 11:05:10.782641
94923098-dffb-42cf-aa83-ab22d3dd1d4f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	计算：245+327=______	null	"572"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u6ee1\\u5341\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\uff0c\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u4e2a\\u4f4d5+7=12\\u51992\\u8fdb1\\uff0c\\u5341\\u4f4d4+2+1=7\\uff0c\\u767e\\u4f4d2+3=5\\uff0c\\u7ed3\\u679c\\u662f572\\u3002"}	2026-08-13 11:05:10.782641	2026-08-13 11:05:10.782642
61b04f72-5662-4fe2-9053-2dbf259614d1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	计算：803-456=______	null	"347"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u8981\\u8fde\\u7eed\\u9000\\u4f4d\\u3002"]	1	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\uff0c\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\uff0c\\u4e2a\\u4f4d3\\u4e0d\\u591f\\u51cf\\u5411\\u5341\\u4f4d\\u501f1\\uff0c\\u5341\\u4f4d0\\u4e0d\\u591f\\u501f\\uff0c\\u5411\\u767e\\u4f4d\\u501f1\\uff0c\\u6700\\u7ec8\\u4e2a\\u4f4d13-6=7\\uff0c\\u5341\\u4f4d9-5=4\\uff0c\\u767e\\u4f4d7-4=3\\uff0c\\u7ed3\\u679c\\u662f347\\u3002"}	2026-08-13 11:05:10.782643	2026-08-13 11:05:10.782643
871237c4-9e37-4d28-85c2-097f0e66911b	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	验算376+284=660时，可以用______加______，看结果是否等于660。	null	"284\\uff0c376"	"\\u4e24\\u4e2a\\u52a0\\u6570\\u987a\\u5e8f\\u53ef\\u4e92\\u6362\\uff0c\\u586b\\u201c284\\u3001376\\u201d\\u6216\\u201c376\\u3001284\\u201d\\u5747\\u53ef"	["\\u4ea4\\u6362\\u4e24\\u4e2a\\u52a0\\u6570\\u7684\\u4f4d\\u7f6e\\u518d\\u7b97\\u4e00\\u904d\\u3002"]	2	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002\\u52a0\\u6cd5\\u9a8c\\u7b97\\u65f6\\uff0c\\u53ef\\u4ee5\\u4ea4\\u6362\\u4e24\\u4e2a\\u52a0\\u6570\\u7684\\u4f4d\\u7f6e\\u518d\\u7b97\\u4e00\\u904d\\uff0c\\u770b\\u7ed3\\u679c\\u662f\\u5426\\u76f8\\u540c\\u3002"}	2026-08-13 11:05:10.782644	2026-08-13 11:05:10.782645
d1beee11-cb68-4c2f-a836-e530af1585d5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	在一道减法算式里，被减数是600，差是245，减数是______。	null	"355"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u51cf\\u6570\\u7b49\\u4e8e\\u88ab\\u51cf\\u6570\\u51cf\\u5dee\\u3002"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u51cf\\u6cd5\\u5404\\u90e8\\u5206\\u5173\\u7cfb\\u53ca\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002\\u51cf\\u6570=\\u88ab\\u51cf\\u6570-\\u5dee\\uff0c\\u5373600-245=355\\u3002"}	2026-08-13 11:05:10.782645	2026-08-13 11:05:10.782646
bf2fa34b-39db-4fdf-b20c-c30bdfaf7255	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	计算：547+386=______	null	"933"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u5148\\u6309\\u6574\\u6570\\u52a0\\u6cd5\\uff0c\\u54ea\\u4e00\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\u5c31\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\u53ca\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5\\u3002\\u4e2a\\u4f4d7+6=13\\uff0c\\u51993\\u5411\\u5341\\u4f4d\\u8fdb1\\uff1b\\u5341\\u4f4d4+8+1=13\\uff0c\\u51993\\u5411\\u767e\\u4f4d\\u8fdb1\\uff1b\\u767e\\u4f4d5+3+1=9\\uff0c\\u7ed3\\u679c\\u4e3a933\\u3002"}	2026-08-13 11:05:10.782647	2026-08-13 11:05:10.782647
8ca2665e-eb5b-48cc-9988-6c7a0df5872d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	计算：700-263=______	null	"437"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\u65f6\\uff0c\\u4ece\\u5341\\u4f4d\\u90001\\uff0c\\u5341\\u4f4d\\u662f0\\u5c31\\u7ee7\\u7eed\\u4ece\\u767e\\u4f4d\\u9000\\u3002"]	2	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\u53ca\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u3002\\u4e2a\\u4f4d0-3\\u4e0d\\u591f\\u51cf\\uff0c\\u4ece\\u5341\\u4f4d\\u90001\\u5f5310\\uff0c\\u5341\\u4f4d\\u662f0\\uff0c\\u518d\\u4ece\\u767e\\u4f4d\\u90001\\uff0c\\u4e2a\\u4f4d10-3=7\\uff1b\\u5341\\u4f4d9-6=3\\uff1b\\u767e\\u4f4d6-2=4\\uff0c\\u7ed3\\u679c\\u4e3a437\\u3002"}	2026-08-13 11:05:10.782648	2026-08-13 11:05:10.782649
8a60522f-ac98-4368-8f24-915204e98958	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	小马虎在计算一道减法题时，把被减数百位上的6看成了9，把减数十位上的3看成了8，算得的差是520，正确的差是______。	[]	"470"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u51712\\u5206"	["\\u628a\\u88ab\\u51cf\\u6570\\u770b\\u5927\\uff0c\\u5dee\\u4f1a\\u600e\\u6837\\u53d8\\u5316\\uff1f\\u51cf\\u6570\\u770b\\u5927\\u5462\\uff1f"]	3	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u88ab\\u51cf\\u6570\\u770b\\u5927300\\uff0c\\u5dee\\u4f1a\\u589e\\u5927300\\uff1b\\u51cf\\u6570\\u770b\\u592750\\uff0c\\u5dee\\u4f1a\\u51cf\\u5c0f50\\u3002\\u6240\\u4ee5\\u6b63\\u786e\\u5dee=520-300+50=270\\uff1f\\u4e0d\\u5bf9\\uff0c\\u5e94\\u8be5\\u662f520-300+50=270\\uff1f\\u4f46\\u8ba1\\u7b97\\uff1a\\u88ab\\u51cf\\u6570\\u770b\\u5927300\\uff0c\\u5219\\u5dee\\u589e\\u5927300\\uff0c\\u6240\\u4ee5\\u6b63\\u786e\\u5dee=520-300=220\\uff1b\\u51cf\\u6570\\u770b\\u592750\\uff0c\\u5219\\u5dee\\u51cf\\u5c0f50\\uff0c\\u6240\\u4ee5\\u6b63\\u786e\\u5dee=220+50=270\\u3002\\u6240\\u4ee5\\u7b54\\u6848\\u662f270\\u3002"}	2026-08-13 11:05:10.78265	2026-08-13 11:05:10.78265
7e21d7db-2646-4f53-bade-d06b43af886e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	fill_blank	在□里填上合适的数，使竖式成立： 4□7 + 2 8 □ = 7 3 6 ，那么□依次是______。	[]	"9\\uff0c9"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206"	["\\u4ece\\u4e2a\\u4f4d\\u5f00\\u59cb\\u8bd5\\uff0c\\u6ce8\\u610f\\u8fdb\\u4f4d"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e2a\\u4f4d7+\\u25a1=16\\uff0c\\u25a1=9\\uff1b\\u5341\\u4f4d\\u25a1+8+1=13\\uff0c\\u25a1=4\\uff1f\\u4e0d\\u5bf9\\uff0c\\u91cd\\u65b0\\u8ba1\\u7b97\\uff1a\\u5341\\u4f4d\\u25a1+8+1=13\\uff0c\\u25a1=4\\uff0c\\u4f46\\u767e\\u4f4d4+2+1=7\\uff0c\\u6240\\u4ee5\\u5341\\u4f4d\\u25a1=4\\u3002\\u4f46\\u9898\\u76ee\\u8bf4\\u4e24\\u4e2a\\u25a1\\u76f8\\u540c\\uff1f\\u539f\\u9898\\u662f4\\u25a17+28\\u25a1\\uff0c\\u4e24\\u4e2a\\u25a1\\u53ef\\u80fd\\u4e0d\\u540c\\uff0c\\u4f46\\u901a\\u5e38\\u7528\\u540c\\u4e00\\u4e2a\\u7b26\\u53f7\\u8868\\u793a\\u76f8\\u540c\\u6570\\u5b57\\uff0c\\u4f46\\u8fd9\\u91cc\\u663e\\u7136\\u4e0d\\u540c\\uff0c\\u6240\\u4ee5\\u5e94\\u6539\\u4e3a\\u4e24\\u4e2a\\u4e0d\\u540c\\u7684\\u7a7a\\u3002\\u4e3a\\u4e25\\u8c28\\uff0c\\u6539\\u4e3a\\u4e24\\u4e2a\\u7a7a\\uff1a4\\u25a17+2 8 \\u25b3=736\\uff0c\\u5219\\u25a1=4\\uff0c\\u25b3=9\\u3002\\u4f46\\u9898\\u5e72\\u5199\\u201c\\u25a1\\u4f9d\\u6b21\\u662f\\u201d\\uff0c\\u53ef\\u80fd\\u8868\\u793a\\u4e24\\u4e2a\\u7a7a\\u4f9d\\u6b21\\u586b4\\u548c9\\u3002\\u4f46\\u7b54\\u6848\\u51999\\uff0c9\\u4e0d\\u5bf9\\u3002\\u9700\\u8981\\u8c03\\u6574\\u3002"}	2026-08-13 11:05:10.782651	2026-08-13 11:05:10.782652
8ca63b91-a61f-41bd-ad1e-0d55a562d1e1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	计算：456+345，并验算。	null	"801\\uff1b\\u9a8c\\u7b97\\uff1a801-456=345\\uff08\\u6216801-345=456\\uff09"	"\\u8ba1\\u7b97\\u7ed3\\u679c\\u6b63\\u786e\\uff0c\\u9a8c\\u7b97\\u65b9\\u6cd5\\u6b63\\u786e"	["\\u4e2a\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002"]	1	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5\\u548c\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002456+345\\uff1a\\u4e2a\\u4f4d6+5=11\\u51991\\u8fdb1\\uff0c\\u5341\\u4f4d5+4+1=10\\u51990\\u8fdb1\\uff0c\\u767e\\u4f4d4+3+1=8\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u662f801\\u3002\\u9a8c\\u7b97\\u65f6\\u7528\\u548c\\u51cf\\u4e00\\u4e2a\\u52a0\\u6570\\u770b\\u662f\\u5426\\u7b49\\u4e8e\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\u3002"}	2026-08-13 11:05:10.782652	2026-08-13 11:05:10.782653
d4ea04b8-06ef-4bd9-9b8e-f09dcff1182a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	列竖式计算：271+122	null	"393"	"\\u7ad6\\u5f0f\\u4e66\\u5199\\u6b63\\u786e\\uff0c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u8ba1\\u7b97\\u7ed3\\u679c\\u6b63\\u786e"	["\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u518d\\u7b97\\u5341\\u4f4d\\u3001\\u767e\\u4f4d\\u3002"]	1	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\u3002\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff1a\\u4e2a\\u4f4d1+2=3\\uff0c\\u5341\\u4f4d7+2=9\\uff0c\\u767e\\u4f4d2+1=3\\uff0c\\u6240\\u4ee5271+122=393\\u3002"}	2026-08-13 11:05:10.782654	2026-08-13 11:05:10.782654
4d1fdc6e-95c0-4194-a73f-72491459afc9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	列竖式计算：635-421	null	"214"	"\\u7ad6\\u5f0f\\u4e66\\u5199\\u6b63\\u786e\\uff0c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u8ba1\\u7b97\\u7ed3\\u679c\\u6b63\\u786e"	["\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\uff0c\\u6ce8\\u610f\\u6570\\u4f4d\\u5bf9\\u9f50\\u3002"]	1	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\u3002\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\uff1a\\u4e2a\\u4f4d5-1=4\\uff0c\\u5341\\u4f4d3-2=1\\uff0c\\u767e\\u4f4d6-4=2\\uff0c\\u6240\\u4ee5635-421=214\\u3002"}	2026-08-13 11:05:10.782655	2026-08-13 11:05:10.782656
03bd1f01-14c4-4d1d-9fdd-4762f73b61fc	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	列竖式计算：328+456，并验算。	null	"328+456=784\\uff1b\\u9a8c\\u7b97\\uff1a456+328=784\\uff08\\u6216784-456=328\\uff09"	"\\u7ad6\\u5f0f\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u7ed3\\u679c\\u6b63\\u786e\\u5f971\\u5206\\uff0c\\u9a8c\\u7b97\\u6b63\\u786e\\u5f972\\u5206\\u3002"	["\\u5148\\u6309\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u4e2a\\u4f4d\\u6ee1\\u5341\\u5411\\u5341\\u4f4d\\u8fdb1\\u3002"]	2	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u8fde\\u7eed\\u8fdb\\u4f4d\\uff09\\u53ca\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\uff08\\u4ea4\\u6362\\u52a0\\u6570\\u4f4d\\u7f6e\\u518d\\u7b97\\u4e00\\u904d\\uff09\\u3002"}	2026-08-13 11:05:10.782656	2026-08-13 11:05:10.782657
dd498419-2b6a-417e-a702-fe157a5ac9a0	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	列竖式计算：800-367，并验算。	null	"800-367=433\\uff1b\\u9a8c\\u7b97\\uff1a433+367=800\\uff08\\u6216800-433=367\\uff09"	"\\u7ad6\\u5f0f\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u7ed3\\u679c\\u6b63\\u786e\\u5f971\\u5206\\uff0c\\u9a8c\\u7b97\\u6b63\\u786e\\u5f972\\u5206\\u3002"	["\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\u5411\\u5341\\u4f4d\\u501f\\uff0c\\u5341\\u4f4d\\u662f0\\u518d\\u5411\\u767e\\u4f4d\\u501f\\u3002"]	2	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u8fde\\u7eed\\u9000\\u4f4d\\uff0c\\u88ab\\u51cf\\u6570\\u4e2d\\u95f4\\u67090\\uff09\\u53ca\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\uff08\\u5dee\\u52a0\\u51cf\\u6570\\u7b49\\u4e8e\\u88ab\\u51cf\\u6570\\uff09\\u3002"}	2026-08-13 11:05:10.782658	2026-08-13 11:05:10.782658
8cde6391-3eec-4bcf-8be6-0dabbb20c6d1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	小马虎在计算一道减法题时，把被减数364看成了346，得到差是278。正确的差是多少？	null	"296"	"\\u5199\\u51fa\\u6b63\\u786e\\u5dee296\\u5373\\u53ef\\uff1b\\u82e5\\u5217\\u51fa\\u6b63\\u786e\\u7b97\\u5f0f\\u6216\\u8bf4\\u660e\\u5148\\u7b97\\u51cf\\u6570\\u518d\\u7b97\\u6b63\\u786e\\u5dee\\uff0c\\u4e5f\\u53ef\\u7ed9\\u5206\\u3002"	["\\u5148\\u6c42\\u51fa\\u51cf\\u6570\\uff0c\\u518d\\u7b97\\u6b63\\u786e\\u7684\\u5dee\\u3002"]	3	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u7efc\\u5408\\u8003\\u67e5\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u4e0e\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002\\u5148\\u6839\\u636e\\u9519\\u8bef\\u7684\\u88ab\\u51cf\\u6570\\u548c\\u5dee\\u6c42\\u51fa\\u51cf\\u6570\\uff1a346-278=68\\uff1b\\u518d\\u7528\\u6b63\\u786e\\u7684\\u88ab\\u51cf\\u6570\\u51cf\\u53bb\\u51cf\\u6570\\uff1a364-68=296\\u3002\\u6ce8\\u610f\\uff1a\\u88ab\\u51cf\\u6570\\u770b\\u5c0f\\uff0c\\u5dee\\u4e5f\\u4f1a\\u53d8\\u5c0f\\uff0c\\u6240\\u4ee5\\u6b63\\u786e\\u5dee\\u6bd4\\u9519\\u8bef\\u5dee\\u592718\\uff0c\\u4e5f\\u53ef\\u76f4\\u63a5278+18=296\\u3002"}	2026-08-13 11:05:10.782659	2026-08-13 11:05:10.78266
60240f5f-1e51-4017-b4ec-b889a5791904	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	小马虎在计算一道减法题时，把减数364看成了346，得到差是278。正确的差是多少？	null	"296"	"\\u5199\\u51fa\\u6b63\\u786e\\u5dee296\\u5373\\u53ef\\uff1b\\u82e5\\u5217\\u51fa\\u6b63\\u786e\\u7b97\\u5f0f\\u6216\\u8bf4\\u660e\\u5148\\u7b97\\u88ab\\u51cf\\u6570\\u518d\\u7b97\\u6b63\\u786e\\u5dee\\uff0c\\u4e5f\\u53ef\\u7ed9\\u5206\\u3002"	["\\u5148\\u7b97\\u51fa\\u88ab\\u51cf\\u6570\\uff0c\\u518d\\u7b97\\u6b63\\u786e\\u7684\\u5dee\\u3002"]	3	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u7efc\\u5408\\u8003\\u67e5\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u4e0e\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002\\u5148\\u6839\\u636e\\u9519\\u8bef\\u51cf\\u6570\\u548c\\u9519\\u8bef\\u5dee\\u6c42\\u51fa\\u88ab\\u51cf\\u6570\\uff1a346+278=624\\uff1b\\u518d\\u7528\\u88ab\\u51cf\\u6570\\u51cf\\u53bb\\u6b63\\u786e\\u51cf\\u6570\\uff1a624-364=260\\u3002\\u6ce8\\u610f\\uff1a\\u5c0f\\u9a6c\\u864e\\u628a\\u51cf\\u6570\\u770b\\u5c0f\\uff0c\\u5dee\\u4f1a\\u53d8\\u5927\\uff0c\\u6240\\u4ee5\\u6b63\\u786e\\u5dee\\u6bd4\\u9519\\u8bef\\u5dee\\u5c0f18\\uff0c\\u4e5f\\u53ef\\u76f4\\u63a5278-18=260\\u3002"}	2026-08-13 11:05:10.782661	2026-08-13 11:05:10.782661
4f774428-dfa2-4ca2-af33-112e97dd4f14	c48eadf1-a564-4f86-9806-c3dfbadd04f8	a65cc19d-0dff-4f57-8f82-5536b174fdc6	short_answer	小马虎在计算一道减法题时，把减数百位上的3看成了5，得到差是278。正确的差是多少？	null	"478"	"\\u5199\\u51fa\\u6b63\\u786e\\u5dee478\\u5373\\u53ef\\uff1b\\u82e5\\u8bf4\\u660e\\u51cf\\u6570\\u770b\\u5927200\\uff0c\\u5dee\\u5e94\\u52a0\\u56de200\\uff0c\\u4e5f\\u53ef\\u7ed9\\u5206\\u3002"	["\\u51cf\\u6570\\u53d8\\u5927\\u4e86\\uff0c\\u5dee\\u4f1a\\u600e\\u6837\\u53d8\\u5316\\uff1f"]	3	26	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u7efc\\u5408\\u8003\\u67e5\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u4e0e\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002\\u51cf\\u6570\\u767e\\u4f4d\\u4e0a\\u76843\\u770b\\u62105\\uff0c\\u51cf\\u6570\\u589e\\u5927\\u4e86200\\uff0c\\u76f8\\u5f53\\u4e8e\\u591a\\u51cf\\u4e86200\\uff0c\\u6240\\u4ee5\\u5dee\\u4f1a\\u51cf\\u5c11200\\u3002\\u9519\\u8bef\\u5dee\\u662f278\\uff0c\\u6b63\\u786e\\u7684\\u5dee\\u5e94\\u52a0\\u56de200\\uff0c\\u5373278+200=478\\u3002"}	2026-08-13 11:05:10.782662	2026-08-13 11:05:10.782663
ed4f380a-c428-4f3b-937e-a3498dc82f03	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	mcq	第一行摆3根小棒，第二行摆6根小棒。第二行小棒的根数是第一行的几倍？	[{"label": "A", "text": "2\\u500d", "is_correct": true}, {"label": "B", "text": "3\\u500d", "is_correct": false}, {"label": "C", "text": "6\\u500d", "is_correct": false}, {"label": "D", "text": "18\\u500d", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u62e9A\\u5f97\\u6ee1\\u5206"	["\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\uff0c6\\u00f73=\\uff1f"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\uff1a6\\u00f73=2\\uff0c\\u6240\\u4ee5\\u7b2c\\u4e8c\\u884c\\u662f\\u7b2c\\u4e00\\u884c\\u76842\\u500d\\u3002"}	2026-08-13 11:05:10.785267	2026-08-13 11:05:10.78527
1fd24c4c-7c31-41ec-9303-2f73ccd39f42	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	mcq	小明有5张画片，小红的画片数是小明的3倍。小红有多少张画片？	[{"label": "A", "text": "8\\u5f20", "is_correct": false}, {"label": "B", "text": "15\\u5f20", "is_correct": true}, {"label": "C", "text": "10\\u5f20", "is_correct": false}, {"label": "D", "text": "20\\u5f20", "is_correct": false}]	"B"	"\\u6b63\\u786e\\u9009\\u62e9B\\u5f97\\u6ee1\\u5206"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u7528\\u4e58\\u6cd5"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\uff0c\\u7528\\u4e58\\u6cd5\\uff1a5\\u00d73=15\\uff08\\u5f20\\uff09\\u3002"}	2026-08-13 11:05:10.785272	2026-08-13 11:05:10.785273
ac0638ca-2af9-4abb-b0dd-e99f9e39b2c7	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	mcq	有4只黑兔，12只白兔。白兔的只数是黑兔的几倍？	[{"label": "A", "text": "3\\u500d", "is_correct": true}, {"label": "B", "text": "4\\u500d", "is_correct": false}, {"label": "C", "text": "8\\u500d", "is_correct": false}, {"label": "D", "text": "16\\u500d", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u62e9A\\u5f97\\u6ee1\\u5206"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u7528\\u9664\\u6cd5"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u767d\\u5154\\u662f\\u9ed1\\u5154\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u9664\\u6cd5\\uff1a12\\u00f74=3\\uff0c\\u6240\\u4ee5\\u662f3\\u500d\\u3002"}	2026-08-13 11:05:10.785274	2026-08-13 11:05:10.785275
72871709-d593-4b6f-bde1-69dd998bb2b1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	fill_blank	有 3 个苹果，梨的个数是苹果的 4 倍，梨有 ______ 个。	null	"12"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u4e58\\u6cd5\\u3002"]	1	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u68a8\\u7684\\u4e2a\\u6570\\u662f\\u82f9\\u679c\\u76844\\u500d\\uff0c\\u6c42\\u68a8\\u7684\\u4e2a\\u6570\\u5c31\\u662f\\u6c423\\u76844\\u500d\\u662f\\u591a\\u5c11\\uff0c\\u7528\\u4e58\\u6cd5\\uff1a3\\u00d74=12\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u3002"}	2026-08-13 11:05:10.785276	2026-08-13 11:05:10.785277
99f74d80-342e-4400-8f96-3121d4eff9ad	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	fill_blank	18 是 6 的 ______ 倍。	null	"3"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u9664\\u6cd5\\u3002"]	1	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\uff1a18\\u00f76=3\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u3002"}	2026-08-13 11:05:10.785277	2026-08-13 11:05:10.785278
b9aa133f-16d6-44ed-83d5-f52c0147d3f4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	fill_blank	8 的 3 倍是 ______。	null	"24"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u4e58\\u6cd5\\u3002"]	1	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\uff0c\\u7528\\u4e58\\u6cd5\\u8ba1\\u7b97\\uff1a8\\u00d73=24\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u3002"}	2026-08-13 11:05:10.785279	2026-08-13 11:05:10.78528
374b34a4-12cf-4642-ba84-663f3b2a021f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	fill_blank	学校合唱队有 30 人，舞蹈队有 6 人。如果合唱队再增加 6 人，那么合唱队人数是舞蹈队的 ______ 倍。	null	"6"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b 6"	["\\u5148\\u7b97\\u589e\\u52a0\\u540e\\u7684\\u5408\\u5531\\u961f\\u4eba\\u6570\\uff0c\\u518d\\u9664\\u4ee5\\u821e\\u8e48\\u961f\\u4eba\\u6570\\u3002"]	3	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5408\\u5531\\u961f\\u589e\\u52a0\\u540e\\u4e3a 30+6=36 \\u4eba\\uff0c36\\u00f76=6\\uff0c\\u6240\\u4ee5\\u662f\\u821e\\u8e48\\u961f\\u7684 6 \\u500d\\u3002\\u8003\\u67e5\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u5e76\\u542b\\u6761\\u4ef6\\u53d8\\u5316\\u3002"}	2026-08-13 11:05:10.78528	2026-08-13 11:05:10.785281
7f59beee-f389-434f-9e5c-d36949df275c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	short_answer	小明有5张画片，小红的画片张数是小明的3倍。小红有多少张画片？	null	"5\\u00d73=15\\uff08\\u5f20\\uff09\\uff0c\\u7b54\\uff1a\\u5c0f\\u7ea2\\u670915\\u5f20\\u753b\\u7247\\u3002"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\uff0c\\u7b54\\u53e5\\u5b8c\\u6574\\u5f971\\u5206\\u3002"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u7528\\u4e58\\u6cd5\\u3002"]	1	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\uff0c\\u7528\\u4e58\\u6cd5\\u8ba1\\u7b97\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u3002"}	2026-08-13 11:05:10.785282	2026-08-13 11:05:10.785283
bdffc29b-6036-48e7-9027-6f87f398953a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	short_answer	果园里有梨树6棵，苹果树的棵数是梨树的4倍。苹果树有多少棵？	null	"6\\u00d74=24\\uff08\\u68f5\\uff09\\uff0c\\u7b54\\uff1a\\u82f9\\u679c\\u6811\\u670924\\u68f5\\u3002"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\uff0c\\u7b54\\u53e5\\u5b8c\\u6574\\u5f971\\u5206\\u3002"	["\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u7528\\u4e58\\u6cd5\\u3002"]	1	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\uff0c\\u7528\\u4e58\\u6cd5\\u8ba1\\u7b97\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u3002"}	2026-08-13 11:05:10.785283	2026-08-13 11:05:10.785284
b598bd13-eaeb-4fd5-b8c4-0b67b0e90ab7	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	short_answer	学校合唱队有男生8人，女生24人。女生人数是男生的几倍？	null	"24\\u00f78=3\\uff0c\\u7b54\\uff1a\\u5973\\u751f\\u4eba\\u6570\\u662f\\u7537\\u751f\\u76843\\u500d\\u3002"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\uff0c\\u7b54\\u53e5\\u5b8c\\u6574\\u5f971\\u5206\\u3002"	["\\u6c42\\u51e0\\u500d\\u7528\\u9664\\u6cd5\\uff0c\\u5973\\u751f\\u4eba\\u6570\\u9664\\u4ee5\\u7537\\u751f\\u4eba\\u6570\\u3002"]	1	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u3002"}	2026-08-13 11:05:10.785285	2026-08-13 11:05:10.785286
9e78d235-5ba3-495a-8e63-7dc8bc222080	c48eadf1-a564-4f86-9806-c3dfbadd04f8	371863dc-3ad7-4aaf-b051-32da8e9623ea	short_answer	妈妈买来一些苹果，吃了12个，剩下的正好是吃了的2倍。妈妈一共买了多少个苹果？	null	"12\\u00d72=24\\uff08\\u4e2a\\uff09\\uff0c24+12=36\\uff08\\u4e2a\\uff09"	"\\u7b2c\\u4e00\\u6b65\\u6c42\\u5269\\u4e0b\\u4e2a\\u6570\\u6b63\\u786e\\u5f973\\u5206\\uff0c\\u7b2c\\u4e8c\\u6b65\\u6c42\\u603b\\u6570\\u6b63\\u786e\\u5f972\\u5206\\u3002"	["\\u5148\\u7b97\\u5269\\u4e0b\\u7684\\uff0c\\u518d\\u7b97\\u4e00\\u5171\\u7684\\u3002"]	2	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u5269\\u4e0b\\u7684\\u662f\\u5403\\u4e86\\u76842\\u500d\\uff0c\\u537312\\u00d72=24\\u4e2a\\uff0c\\u518d\\u6c42\\u4e00\\u5171\\u591a\\u5c11\\u4e2a\\uff0c\\u7528\\u52a0\\u6cd5\\u3002"}	2026-08-13 11:05:10.785286	2026-08-13 11:05:10.785287
fc0126da-6995-4a60-a70b-6c2393864411	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	计算 23×3 时，个位上 3×3=9，十位上 2×3=6，所以 23×3 的积是（ ）。	[{"label": "A", "text": "69", "is_correct": true}, {"label": "B", "text": "96", "is_correct": false}, {"label": "C", "text": "66", "is_correct": false}, {"label": "D", "text": "99", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u4e2a\\u4f4d\\u548c\\u5341\\u4f4d\\u5206\\u522b\\u76f8\\u4e58\\uff0c\\u7ed3\\u679c\\u5408\\u5728\\u4e00\\u8d77\\u3002"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6309\\u7b14\\u7b97\\u65b9\\u6cd5\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u4e2a\\u4f4d3\\u00d73=9\\uff0c\\u5341\\u4f4d2\\u00d73=6\\uff0c\\u5408\\u8d77\\u6765\\u662f69\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0\\uff09\\u3002"}	2026-08-13 11:05:10.78746	2026-08-13 11:05:10.787463
3aed9bfd-2f54-45bb-bb43-cc618b47525d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	口算 300×4 的结果是多少？	[{"label": "A", "text": "1200", "is_correct": true}, {"label": "B", "text": "120", "is_correct": false}, {"label": "C", "text": "12000", "is_correct": false}, {"label": "D", "text": "1020", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u7b973\\u00d74\\uff0c\\u518d\\u5728\\u79ef\\u7684\\u672b\\u5c3e\\u6dfb\\u4e0a\\u4e24\\u4e2a0\\u3002"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6574\\u767e\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\uff0c\\u5148\\u75283\\u00d74=12\\uff0c\\u518d\\u5728\\u672b\\u5c3e\\u6dfb\\u4e24\\u4e2a0\\uff0c\\u5f971200\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.787464	2026-08-13 11:05:10.787465
869a02af-265b-4ca9-a280-646c78d49056	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	下面哪个算式的积等于 0？	[{"label": "A", "text": "0\\u00d77", "is_correct": true}, {"label": "B", "text": "1\\u00d70", "is_correct": false}, {"label": "C", "text": "0+7", "is_correct": false}, {"label": "D", "text": "7-0", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3002"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\uff0c0\\u00d77=0\\uff1b1\\u00d70=0\\u4e5f\\u6b63\\u786e\\uff0c\\u4f46\\u9898\\u76ee\\u95ee\\u201c\\u54ea\\u4e2a\\u7b97\\u5f0f\\u7684\\u79ef\\u7b49\\u4e8e0\\u201d\\uff0cA\\u3001B\\u90fd\\u6b63\\u786e\\uff0c\\u4f46\\u5355\\u9009\\u9898\\u5e94\\u9009\\u4e00\\u4e2a\\u6700\\u76f4\\u63a5\\u4f53\\u73b0\\u77e5\\u8bc6\\u70b9\\u7684\\u9009\\u9879\\u3002\\u8003\\u8651\\u5230B\\u4e5f\\u662f0\\uff0c\\u4f46A\\u66f4\\u5178\\u578b\\uff0c\\u4e14B\\u4e5f\\u662f0\\uff0c\\u4f46\\u9898\\u76ee\\u8981\\u6c42\\u5355\\u9009\\uff0cA\\u548cB\\u90fd\\u6b63\\u786e\\uff0c\\u4f46\\u901a\\u5e38\\u5355\\u9009\\u9898\\u53ea\\u6709\\u4e00\\u4e2a\\u6b63\\u786e\\uff0c\\u8fd9\\u91cc\\u8bbe\\u8ba1\\u4e3aA\\u6b63\\u786e\\uff0cB\\u4e5f\\u662f0\\u4f46\\u4f5c\\u4e3a\\u5e72\\u6270\\uff0c\\u53ef\\u80fd\\u9700\\u8c03\\u6574\\u3002"}	2026-08-13 11:05:10.787466	2026-08-13 11:05:10.787466
7bccb329-7159-4c94-aeeb-6c3cb014b6f2	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	计算 36×7 时，十位上的3乘7得21，再加上个位乘得的进位4，十位上应写几？	[{"label": "A", "text": "1", "is_correct": false}, {"label": "B", "text": "2", "is_correct": false}, {"label": "C", "text": "5", "is_correct": true}, {"label": "D", "text": "25", "is_correct": false}]	"C"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aC\\u3002"	["\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u8bb0\\u4f4f\\u8fdb\\u4f4d\\uff0c\\u518d\\u52a0\\u5230\\u5341\\u4f4d\\u4e0a\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "36\\u00d77\\uff0c\\u4e2a\\u4f4d6\\u00d77=42\\uff0c\\u51992\\u5411\\u5341\\u4f4d\\u8fdb4\\uff1b\\u5341\\u4f4d3\\u00d77=21\\uff0c21+4=25\\uff0c\\u5341\\u4f4d\\u51995\\uff0c\\u5411\\u767e\\u4f4d\\u8fdb2\\u3002\\u6240\\u4ee5\\u5341\\u4f4d\\u4e0a\\u5e94\\u51995\\uff0c\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0\\uff09\\u3002"}	2026-08-13 11:05:10.787467	2026-08-13 11:05:10.787468
60814293-0895-41bc-8c05-9326fa0ddb61	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	学校组织学生去博物馆，每辆车坐48人，9辆车够坐吗？下面哪种估算方法最合理？	[{"label": "A", "text": "48\\u00d79\\u224850\\u00d79=450\\uff0c450>400\\uff0c\\u591f\\u5750", "is_correct": true}, {"label": "B", "text": "48\\u00d79\\u224840\\u00d79=360\\uff0c360<400\\uff0c\\u4e0d\\u591f\\u5750", "is_correct": false}, {"label": "C", "text": "48\\u00d79\\u224850\\u00d710=500\\uff0c500>400\\uff0c\\u591f\\u5750", "is_correct": false}, {"label": "D", "text": "48\\u00d79\\u224848\\u00d710=480\\uff0c480>400\\uff0c\\u591f\\u5750", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aA\\u3002"	["\\u628a48\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6570\\uff0c\\u518d\\u4e0e400\\u6bd4\\u8f83\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f30\\u7b97\\u65f6\\u628a48\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u657050\\uff0c50\\u00d79=450\\uff0c\\u56e0\\u4e3a48\\u6bd450\\u5c0f\\uff0c\\u5b9e\\u9645\\u4eba\\u6570\\u5c11\\u4e8e450\\uff0c\\u4f46\\u9898\\u76ee\\u6ca1\\u6709\\u7ed9\\u51fa\\u5177\\u4f53\\u4eba\\u6570\\uff0c\\u53ea\\u95ee\\u201c\\u591f\\u5750\\u5417\\u201d\\uff0c\\u901a\\u5e38\\u7528\\u201c\\u5f80\\u5927\\u4f30\\u201d\\u5224\\u65ad\\u662f\\u5426\\u591f\\uff1a450>400\\uff0c\\u6240\\u4ee5\\u591f\\u5750\\u3002\\u9009\\u9879B\\u628a48\\u4f30\\u621040\\uff0c\\u5f80\\u5c0f\\u4f30\\uff0c\\u4e0d\\u80fd\\u8bf4\\u660e\\u4e0d\\u591f\\uff1b\\u9009\\u9879C\\u628a9\\u4e5f\\u4f30\\u621010\\uff0c\\u4f30\\u5f97\\u8fc7\\u5927\\uff0c\\u4e0d\\u5408\\u7406\\uff1b\\u9009\\u9879D\\u53ea\\u4f30\\u4e00\\u4e2a\\u56e0\\u6570\\uff0c\\u4e0d\\u591f\\u5168\\u9762\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u4f30\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.787469	2026-08-13 11:05:10.78747
4b90ff44-7884-42e6-b1a5-375e84feec34	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	计算 24×9 时，下面哪种估算方法能最快判断积的范围？	[{"label": "A", "text": "\\u628a24\\u770b\\u621020\\uff0c20\\u00d79=180\\uff0c\\u79ef\\u4e00\\u5b9a\\u5927\\u4e8e180", "is_correct": true}, {"label": "B", "text": "\\u628a24\\u770b\\u621030\\uff0c30\\u00d79=270\\uff0c\\u79ef\\u4e00\\u5b9a\\u5c0f\\u4e8e270", "is_correct": false}, {"label": "C", "text": "\\u628a24\\u770b\\u621020\\u548c30\\uff0c\\u79ef\\u5728180\\u548c270\\u4e4b\\u95f4", "is_correct": false}, {"label": "D", "text": "\\u628a9\\u770b\\u621010\\uff0c24\\u00d710=240\\uff0c\\u79ef\\u662f240", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aA\\u3002"	["\\u628a24\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6570\\uff0c\\u518d\\u6bd4\\u8f83\\u5927\\u5c0f\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f30\\u7b97\\u65f6\\u628a24\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u657020\\uff0c20\\u00d79=180\\uff0c\\u56e0\\u4e3a24\\u6bd420\\u5927\\uff0c\\u6240\\u4ee524\\u00d79\\u4e00\\u5b9a\\u5927\\u4e8e180\\uff1b\\u9009\\u9879A\\u6b63\\u786e\\u3002\\u9009\\u9879B\\u53ea\\u5224\\u65ad\\u4e86\\u4e0a\\u9650\\uff0c\\u4e0d\\u5b8c\\u6574\\uff1b\\u9009\\u9879C\\u8bf4\\u6cd5\\u6b63\\u786e\\u4f46\\u4e0d\\u662f\\u201c\\u6700\\u5feb\\u5224\\u65ad\\u79ef\\u7684\\u8303\\u56f4\\u201d\\u7684\\u65b9\\u6cd5\\uff1b\\u9009\\u9879D\\u628a9\\u770b\\u621010\\uff0c\\u4f30\\u7b97\\u7ed3\\u679c240\\uff0c\\u4f46\\u79ef\\u4e00\\u5b9a\\u5c0f\\u4e8e240\\uff0c\\u4e0d\\u662f\\u76f4\\u63a5\\u5224\\u65ad\\u8303\\u56f4\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u4f30\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.787471	2026-08-13 11:05:10.787472
e88c68f8-d0a1-48c4-b824-46f8824d56e0	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	下面哪个算式的积与 0×125 的积相等？	[{"label": "A", "text": "0+125", "is_correct": false}, {"label": "B", "text": "125\\u00d70", "is_correct": true}, {"label": "C", "text": "125-0", "is_correct": false}, {"label": "D", "text": "125\\u00d71", "is_correct": false}]	"B"	"\\u6b63\\u786e\\u9009\\u9879\\u4e3aB\\u3002"	["\\u5148\\u7b97\\u51fa0\\u00d7125\\u7684\\u79ef\\uff0c\\u518d\\u627e\\u76f8\\u7b49\\u7684\\u9009\\u9879\\u3002"]	2	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "0\\u00d7125=0\\uff0c\\u56e0\\u4e3a0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3002125\\u00d70=0\\uff0c\\u4e0e0\\u00d7125\\u7684\\u79ef\\u76f8\\u7b49\\u30020+125=125\\uff0c125-0=125\\uff0c125\\u00d71=125\\uff0c\\u90fd\\u4e0d\\u7b49\\u4e8e0\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3002"}	2026-08-13 11:05:10.787473	2026-08-13 11:05:10.787473
35aae3ec-7a17-476b-9476-bf1a2896388d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	在计算 305×4 时，小华说：“积的十位上一定是 0。”小丽说：“积的个位上是 0。”谁的说法正确？	[{"label": "A", "text": "\\u5c0f\\u534e\\u6b63\\u786e", "is_correct": false}, {"label": "B", "text": "\\u5c0f\\u4e3d\\u6b63\\u786e", "is_correct": true}, {"label": "C", "text": "\\u4e24\\u4eba\\u90fd\\u6b63\\u786e", "is_correct": false}, {"label": "D", "text": "\\u4e24\\u4eba\\u90fd\\u4e0d\\u6b63\\u786e", "is_correct": false}]	"B"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u7b97\\u51fa305\\u00d74\\u7684\\u51c6\\u786e\\u79ef\\uff0c\\u518d\\u770b\\u5341\\u4f4d\\u548c\\u4e2a\\u4f4d\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "305\\u00d74=1220\\uff0c\\u4e2a\\u4f4d\\u662f0\\uff0c\\u5341\\u4f4d\\u662f2\\uff0c\\u6240\\u4ee5\\u5c0f\\u4e3d\\u6b63\\u786e\\u3002\\u8003\\u67e5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff0c\\u6ce8\\u610f0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\uff0c\\u4f46\\u5341\\u4f4d\\u6709\\u8fdb\\u4f4d\\u3002"}	2026-08-13 11:05:10.787474	2026-08-13 11:05:10.787475
1379ee1b-ad44-4b76-8e52-fae584321e66	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	mcq	小马虎在计算一道乘法算式时，把其中一个因数6看成了9，得到的积是72。正确的积是多少？	[{"label": "A", "text": "48", "is_correct": true}, {"label": "B", "text": "54", "is_correct": false}, {"label": "C", "text": "63", "is_correct": false}, {"label": "D", "text": "81", "is_correct": false}]	"A"	"\\u9009\\u5bf9\\u5f97\\u6ee1\\u5206"	["\\u5148\\u7528\\u9519\\u8bef\\u7684\\u79ef\\u9664\\u4ee5\\u9519\\u8bef\\u7684\\u56e0\\u6570\\uff0c\\u6c42\\u51fa\\u53e6\\u4e00\\u4e2a\\u56e0\\u6570\\u3002"]	3	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u53e6\\u4e00\\u4e2a\\u56e0\\u6570\\u4e3a72\\u00f79=8\\uff0c\\u6b63\\u786e\\u79ef\\u4e3a8\\u00d76=48\\u3002\\u8003\\u67e5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u53ca\\u9006\\u5411\\u63a8\\u7406\\u3002"}	2026-08-13 11:05:10.787476	2026-08-13 11:05:10.787476
ad29434d-ddc9-42c9-9dc4-34d3d731ab98	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	计算 23×3 时，先用3乘个位上的3得______，再用3乘十位上的2得______个十，最后结果是______。	null	"9\\uff1b6\\uff1b69"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51713\\u5206"	["\\u4ece\\u4e2a\\u4f4d\\u5f00\\u59cb\\u4e58\\uff0c\\u518d\\u628a\\u4e24\\u6b21\\u7684\\u79ef\\u5408\\u8d77\\u6765\\u3002"]	1	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff0c\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u4f9d\\u6b21\\u7528\\u4e00\\u4f4d\\u6570\\u4e58\\u591a\\u4f4d\\u6570\\u7684\\u6bcf\\u4e00\\u4f4d\\u3002"}	2026-08-13 11:05:10.787477	2026-08-13 11:05:10.787478
e9aa3f68-08a3-428e-a1d5-43b906e96cdc	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	口算 30×4＝______，想：3×4＝12，再在末尾添上______个0。	null	"120\\uff1b1"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206"	["\\u5148\\u6309\\u8868\\u5185\\u4e58\\u6cd5\\u7b97\\uff0c\\u518d\\u6570\\u4e00\\u6570\\u4e58\\u6570\\u672b\\u5c3e\\u6709\\u51e0\\u4e2a0\\u3002"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u6574\\u5341\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\uff1a\\u5148\\u7b973\\u00d74=12\\uff0c\\u518d\\u5728\\u79ef\\u7684\\u672b\\u5c3e\\u6dfb\\u4e0a1\\u4e2a0\\uff0c\\u5f97120\\u3002"}	2026-08-13 11:05:10.787478	2026-08-13 11:05:10.787479
d95731f3-1577-43fe-8268-53d8b145de52	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	0×9＝______，0×100＝______，0乘任何数都得______。	null	"0\\uff1b0\\uff1b0"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51713\\u5206"	["\\u60f3\\u4e00\\u60f30\\u548c\\u4efb\\u4f55\\u6570\\u76f8\\u4e58\\u7684\\u89c4\\u5f8b\\u3002"]	1	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e50\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u8fd9\\u4e00\\u89c4\\u5f8b\\u3002"}	2026-08-13 11:05:10.78748	2026-08-13 11:05:10.78748
9e050e4b-8d9b-4ec0-8b17-91cb77de30ea	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	口算 600×4 时，先算 6×4=______，再在末尾添上______个0，结果是______。	null	"24\\uff1b2\\uff1b2400"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51716\\u5206"	["\\u5148\\u7b976\\u00d74\\uff0c\\u518d\\u770b600\\u672b\\u5c3e\\u6709\\u51e0\\u4e2a0\\u3002"]	2	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u6574\\u767e\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\uff1a\\u5148\\u7b976\\u00d74=24\\uff0c\\u518d\\u5728\\u672b\\u5c3e\\u6dfb\\u4e0a2\\u4e2a0\\uff0c\\u5f972400\\u3002"}	2026-08-13 11:05:10.787481	2026-08-13 11:05:10.787482
85bb5047-2aaf-4301-8676-f26a42ab23fb	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	在算式 24×3 中，十位上的 2 与 3 相乘得到的是______个十，积是______。	null	"6\\uff1b72"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206"	["\\u5341\\u4f4d\\u4e0a\\u76842\\u8868\\u793a2\\u4e2a\\u5341\\uff0c\\u5148\\u7b972\\u00d73\\u3002", "\\u518d\\u7b974\\u00d73\\uff0c\\u6700\\u540e\\u5408\\u8d77\\u6765\\u3002"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff1a\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u5341\\u4f4d\\u4e0a\\u76842\\u8868\\u793a2\\u4e2a\\u5341\\uff0c2\\u00d73=6\\uff0c\\u6240\\u4ee5\\u5f97\\u52306\\u4e2a\\u5341\\uff1b24\\u00d73=72\\u3002"}	2026-08-13 11:05:10.787483	2026-08-13 11:05:10.787483
04001d1b-e4aa-4eae-9e8e-1d7e8255f9b8	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	因为 0×5=0，所以 0×123=______，0×1000=______。	null	"0\\uff1b0"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206"	["0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3002"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e50\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u7684\\u89c4\\u5f8b\\u3002"}	2026-08-13 11:05:10.787484	2026-08-13 11:05:10.787485
e8bdeb1e-3d3b-4100-8a33-0ea084d0e25d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	估算 49×6 时，把 49 看成______，估算结果是______。	null	"50\\uff1b300"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206"	["49\\u63a5\\u8fd1\\u54ea\\u4e2a\\u6574\\u5341\\u6570\\uff1f", "\\u7528\\u6574\\u5341\\u6570\\u4e586\\u3002"]	2	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u4f30\\u7b97\\u65b9\\u6cd5\\uff1a\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6570\\uff0c49\\u63a5\\u8fd150\\uff0c50\\u00d76=300\\u3002"}	2026-08-13 11:05:10.787485	2026-08-13 11:05:10.787486
f697cbfe-ef54-495c-992d-a5bb98148574	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	估算 203×7 时，把 203 看成______，估算结果是______；实际计算 203×7 时，十位上的 0 与 7 相乘得______，所以积的十位上是______。	null	"200\\uff1b1400\\uff1b0\\uff1b2"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51714\\u5206"	["\\u5148\\u6309\\u6574\\u767e\\u6570\\u4f30\\u7b97\\uff0c\\u518d\\u5217\\u7ad6\\u5f0f\\u60f3\\u6bcf\\u4e00\\u6b65"]	3	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4f30\\u7b97\\u65b9\\u6cd5\\u548c\\u7b14\\u7b97\\u4e58\\u6cd5\\u4e2d0\\u7684\\u5904\\u7406\\u3002\\u4f30\\u7b97\\u65f6\\u628a203\\u770b\\u6210200\\uff0c200\\u00d77=1400\\uff1b\\u7b14\\u7b97\\u65f6\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c0\\u00d77=0\\uff0c\\u5341\\u4f4d\\u4e0a\\u51990\\uff0c\\u4f46\\u767e\\u4f4d2\\u00d77=14\\uff0c\\u5411\\u5343\\u4f4d\\u8fdb1\\uff0c\\u5341\\u4f4d\\u51990\\u540e\\uff0c\\u5b9e\\u9645\\u79ef\\u4e3a1421\\uff0c\\u5341\\u4f4d\\u4e0a\\u662f2\\uff08\\u56e0\\u4e3a\\u4e2a\\u4f4d3\\u00d77=21\\uff0c\\u5411\\u5341\\u4f4d\\u8fdb2\\uff0c\\u5341\\u4f4d0+2=2\\uff09\\u3002"}	2026-08-13 11:05:10.787487	2026-08-13 11:05:10.787487
e59ed21c-994c-474a-bdbd-da067db8386b	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	在算式 305×4 中，积的中间有______个0；如果改成 305×8，积的中间有______个0。	null	"1\\uff1b1"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206"	["\\u5148\\u7b97\\u51fa\\u51c6\\u786e\\u79ef\\uff0c\\u518d\\u770b\\u4e2d\\u95f4\\u6709\\u51e0\\u4e2a0"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u7b14\\u7b97\\u4e58\\u6cd5\\u4e2d0\\u7684\\u5904\\u7406\\u3002305\\u00d74=1220\\uff0c\\u4e2d\\u95f4\\u6ca1\\u67090\\uff08\\u4e2a\\u4f4d5\\u00d74=20\\u51990\\u8fdb2\\uff0c\\u5341\\u4f4d0\\u00d74+2=2\\uff0c\\u767e\\u4f4d3\\u00d74=12\\uff0c\\u6240\\u4ee5\\u79ef\\u4e3a1220\\uff0c\\u4e2d\\u95f4\\u6ca1\\u67090\\uff09\\uff1b305\\u00d78=2440\\uff0c\\u4e2d\\u95f4\\u4e5f\\u6ca1\\u67090\\u3002\\u6ce8\\u610f\\u9898\\u76ee\\u95ee\\u7684\\u662f\\u79ef\\u7684\\u4e2d\\u95f4\\u6709\\u51e0\\u4e2a0\\uff0c\\u9700\\u5b9e\\u9645\\u8ba1\\u7b97\\u3002"}	2026-08-13 11:05:10.787488	2026-08-13 11:05:10.787489
c8b915fe-3db4-43fd-b0ca-3a1ae3f578b4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	fill_blank	要使□3×4的积是三位数，□里最小填______；要使□3×4的积是两位数，□里最大填______。	null	"3\\uff1b2"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206"	["\\u5206\\u522b\\u8bd5\\u586b1\\u30012\\u30013\\uff0c\\u770b\\u79ef\\u7684\\u4f4d\\u6570\\u53d8\\u5316"]	3	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u7b14\\u7b97\\u4e58\\u6cd5\\u7684\\u4f30\\u7b97\\u4e0e\\u79ef\\u7684\\u4f4d\\u6570\\u5224\\u65ad\\u3002\\u25a13\\u00d74\\uff0c\\u5f53\\u25a1=2\\u65f6\\uff0c23\\u00d74=92\\uff0c\\u79ef\\u662f\\u4e24\\u4f4d\\u6570\\uff1b\\u5f53\\u25a1=3\\u65f6\\uff0c33\\u00d74=132\\uff0c\\u79ef\\u662f\\u4e09\\u4f4d\\u6570\\u3002\\u6240\\u4ee5\\u6700\\u5c0f\\u586b3\\uff0c\\u6700\\u5927\\u586b2\\u3002"}	2026-08-13 11:05:10.78749	2026-08-13 11:05:10.78749
144e2ff5-3e9d-40bb-9241-6d26d30cb4ea	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	口算：30×4=？ 700×5=？ 9000×2=？	null	"30\\u00d74=120\\uff1b700\\u00d75=3500\\uff1b9000\\u00d72=18000"	"\\u6bcf\\u4e2a\\u7b97\\u5f0f2\\u5206\\uff0c\\u51716\\u5206\\u3002"	["\\u5148\\u7b973\\u00d74\\uff0c\\u518d\\u5728\\u79ef\\u7684\\u672b\\u5c3e\\u6dfb1\\u4e2a0\\u3002"]	1	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\uff1a\\u5148\\u6309\\u8868\\u5185\\u4e58\\u6cd5\\u8ba1\\u7b97\\uff0c\\u518d\\u5728\\u79ef\\u7684\\u672b\\u5c3e\\u6dfb\\u4e0a\\u76f8\\u5e94\\u4e2a\\u6570\\u76840\\u3002"}	2026-08-13 11:05:10.787491	2026-08-13 11:05:10.787492
263bbed5-225f-4d9d-84a0-81dc7e1fc5d2	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	计算：0×8=？ 0×100=？ 5×0=？	null	"0\\u00d78=0\\uff1b0\\u00d7100=0\\uff1b5\\u00d70=0"	"\\u6bcf\\u4e2a\\u7b97\\u5f0f2\\u5206\\uff0c\\u51716\\u5206\\u3002"	["0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3002"]	1	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e50\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u7684\\u89c4\\u5f8b\\u3002"}	2026-08-13 11:05:10.787493	2026-08-13 11:05:10.787493
2746890f-4d60-4db4-8d2e-75c91f5e48e1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	列竖式计算：23×3=？	null	"23\\u00d73=69\\uff0c\\u7ad6\\u5f0f\\u8fc7\\u7a0b\\uff1a\\u4e2a\\u4f4d3\\u00d73=9\\uff0c\\u5341\\u4f4d2\\u00d73=6\\u3002"	"\\u7ed3\\u679c\\u6b63\\u786e4\\u5206\\uff0c\\u7ad6\\u5f0f\\u8fc7\\u7a0b\\u89c4\\u83031\\u5206\\u3002"	["\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u5148\\u7b973\\u00d73\\uff0c\\u518d\\u7b972\\u00d73\\u3002"]	1	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff1a\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u7528\\u4e00\\u4f4d\\u6570\\u4f9d\\u6b21\\u4e58\\u591a\\u4f4d\\u6570\\u7684\\u6bcf\\u4e00\\u4f4d\\u3002"}	2026-08-13 11:05:10.787494	2026-08-13 11:05:10.787495
64c44e97-ad08-4bb2-ad0c-e6fb82b77d8e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	一栋楼房共有6个单元，每单元住18户。一共可住多少户？	null	"108\\u6237"	"\\u5217\\u5f0f\\u6b63\\u786e\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e"	["6\\u4e2a\\u5355\\u5143\\u5c31\\u662f6\\u4e2a18\\u6237"]	2	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u6c426\\u4e2a18\\u662f\\u591a\\u5c11\\uff0c\\u7528\\u4e58\\u6cd5\\uff1a18\\u00d76\\uff0c\\u5148\\u7b978\\u00d76=48\\uff0c\\u4e2a\\u4f4d\\u51998\\uff0c\\u5411\\u5341\\u4f4d\\u8fdb4\\uff1b1\\u00d76=6\\uff0c\\u52a0\\u8fdb\\u4f4d4\\u5f9710\\uff0c\\u7ed3\\u679c\\u662f108\\u3002"}	2026-08-13 11:05:10.787496	2026-08-13 11:05:10.787496
5fc2c024-0ba2-4a7a-a486-5d80a5f8bcfb	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	先估一估，再列竖式计算：48×6	null	"288"	"\\u4f30\\u7b97\\u5408\\u7406\\uff08\\u5982\\u770b\\u621050\\u00d76=300\\uff09\\uff0c\\u7ad6\\u5f0f\\u6b63\\u786e"	["\\u628a48\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6570\\u518d\\u4f30"]	2	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f30\\u7b97\\uff1a48\\u63a5\\u8fd150\\uff0c50\\u00d76=300\\uff0c\\u6240\\u4ee5\\u79ef\\u63a5\\u8fd1300\\uff1b\\u7ad6\\u5f0f\\uff1a8\\u00d76=48\\uff0c\\u4e2a\\u4f4d\\u51998\\uff0c\\u5411\\u5341\\u4f4d\\u8fdb4\\uff1b4\\u00d76=24\\uff0c\\u52a0\\u8fdb\\u4f4d4\\u5f9728\\uff0c\\u7ed3\\u679c\\u662f288\\u3002"}	2026-08-13 11:05:10.787497	2026-08-13 11:05:10.787498
cc0ac75e-804e-492b-9ad5-74550b403827	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	计算：70×9-120	null	"510"	"\\u5148\\u7b97\\u4e58\\u6cd5\\u518d\\u7b97\\u51cf\\u6cd5\\uff0c\\u7ed3\\u679c\\u6b63\\u786e"	["\\u5148\\u7b97\\u4e58\\u6cd5\\uff0c\\u518d\\u7b97\\u51cf\\u6cd5"]	2	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b9770\\u00d79=630\\uff0c\\u518d\\u7b97630-120=510\\u3002"}	2026-08-13 11:05:10.787498	2026-08-13 11:05:10.787499
88d7d8c1-ecf5-4975-b799-86067003f540	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	列竖式计算：24×9	null	"216"	"\\u7ad6\\u5f0f\\u8fc7\\u7a0b\\u6b63\\u786e\\uff0c\\u7ed3\\u679c\\u6b63\\u786e"	["\\u5148\\u7b97\\u4e2a\\u4f4d4\\u00d79\\uff0c\\u6ee1\\u4e09\\u5341\\u8981\\u8fdb\\u4f4d"]	2	26	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c4\\u00d79=36\\uff0c\\u4e2a\\u4f4d\\u51996\\uff0c\\u5411\\u5341\\u4f4d\\u8fdb3\\uff1b\\u518d\\u7b97\\u5341\\u4f4d2\\u00d79=18\\uff0c\\u52a0\\u4e0a\\u8fdb\\u4f4d\\u76843\\u5f9721\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u662f216\\u3002"}	2026-08-13 11:05:10.7875	2026-08-13 11:05:10.787501
3d43f619-27e6-462c-87f4-4bb821bb1d79	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	小华在计算一道乘法算式时，把其中一个因数6看成了9，算出的结果是270。正确的积是多少？	null	"180"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f973\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f972\\u5206"	["\\u5148\\u6c42\\u51fa\\u53e6\\u4e00\\u4e2a\\u56e0\\u6570"]	3	27	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6839\\u636e\\u9519\\u8bef\\u56e0\\u6570\\u6c42\\u51fa\\u53e6\\u4e00\\u4e2a\\u56e0\\u6570\\uff1a270\\u00f79=30\\uff0c\\u518d\\u6c42\\u6b63\\u786e\\u79ef\\uff1a30\\u00d76=180\\u3002\\u8003\\u67e5\\u7b14\\u7b97\\u4e58\\u6cd5\\u7684\\u9006\\u8fd0\\u7b97\\u548c\\u4e58\\u6cd5\\u7684\\u610f\\u4e49\\u3002"}	2026-08-13 11:05:10.787501	2026-08-13 11:05:10.787502
e05cb28e-c507-4582-bd72-8561421d81bc	c48eadf1-a564-4f86-9806-c3dfbadd04f8	901c0286-a8ed-4314-87cc-a93c63cd633d	short_answer	一本故事书有120页，小军每天看18页，他看了一个星期（7天）后，还剩多少页没看？	null	"120-18\\u00d77=120-126\\uff0c\\u4e0d\\u591f\\u51cf\\uff0c\\u6240\\u4ee5\\u5c0f\\u519b\\u4e00\\u4e2a\\u661f\\u671f\\u5df2\\u7ecf\\u770b\\u5b8c\\uff0c\\u8fd8\\u52690\\u9875\\u3002"	"\\u80fd\\u6b63\\u786e\\u8ba1\\u7b9718\\u00d77=126\\u5e76\\u6bd4\\u8f83\\u5927\\u5c0f\\u5f974\\u5206\\uff0c\\u7ed3\\u8bba\\u6b63\\u786e\\u5f971\\u5206"	["\\u5148\\u7b977\\u5929\\u4e00\\u5171\\u770b\\u4e86\\u591a\\u5c11\\u9875"]	3	28	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b977\\u5929\\u5171\\u770b18\\u00d77=126\\u9875\\uff0c\\u518d\\u4e0e\\u603b\\u9875\\u6570120\\u6bd4\\u8f83\\uff0c126>120\\uff0c\\u8bf4\\u660e\\u5df2\\u7ecf\\u770b\\u5b8c\\uff0c\\u5269\\u4f590\\u9875\\u3002\\u8003\\u67e5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7b14\\u7b97\\u53ca\\u6bd4\\u8f83\\u5927\\u5c0f\\u3002"}	2026-08-13 11:05:10.787503	2026-08-13 11:05:10.787504
f3732c1a-7a3f-4191-be52-fa6150d8b9c8	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	mcq	下面哪个图形是四边形？	[{"label": "A", "text": "\\u4e09\\u89d2\\u5f62", "is_correct": false}, {"label": "B", "text": "\\u4e94\\u8fb9\\u5f62", "is_correct": false}, {"label": "C", "text": "\\u957f\\u65b9\\u5f62", "is_correct": true}, {"label": "D", "text": "\\u5706\\u5f62", "is_correct": false}]	"C"	"\\u9009\\u51fa\\u6b63\\u786e\\u9009\\u9879\\u5373\\u53ef"	["\\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u8fb9\\u3002"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u548c4\\u4e2a\\u89d2\\uff0c\\u957f\\u65b9\\u5f62\\u7b26\\u5408\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81\\uff0c\\u6545\\u9009C\\u3002"}	2026-08-13 11:05:10.789969	2026-08-13 11:05:10.789972
0efeaa42-a339-47c8-8837-ba8dc4dabbcf	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	mcq	下面哪个图形一定是四边形？	[{"label": "A", "text": "\\u4e09\\u89d2\\u5f62", "is_correct": false}, {"label": "B", "text": "\\u957f\\u65b9\\u5f62", "is_correct": true}, {"label": "C", "text": "\\u4e94\\u8fb9\\u5f62", "is_correct": false}, {"label": "D", "text": "\\u5706", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206"	["\\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u3002"]	2	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u56db\\u8fb9\\u5f62\\u662f\\u75314\\u6761\\u76f4\\u8fb9\\u56f4\\u6210\\u7684\\u5c01\\u95ed\\u56fe\\u5f62\\uff0c\\u957f\\u65b9\\u5f62\\u7b26\\u5408\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81\\uff1b\\u4e09\\u89d2\\u5f62\\u67093\\u6761\\u8fb9\\uff0c\\u4e94\\u8fb9\\u5f62\\u67095\\u6761\\u8fb9\\uff0c\\u5706\\u6ca1\\u6709\\u76f4\\u8fb9\\uff0c\\u5747\\u4e0d\\u662f\\u56db\\u8fb9\\u5f62\\u3002"}	2026-08-13 11:05:10.789973	2026-08-13 11:05:10.789974
9d5e4b7e-d214-4a01-8433-9d5c9e7779b4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	mcq	一个长方形长8厘米，宽6厘米。在它里面剪下一个最大的正方形，这个正方形的周长是多少厘米？	[{"label": "A", "text": "24\\u5398\\u7c73", "is_correct": true}, {"label": "B", "text": "28\\u5398\\u7c73", "is_correct": false}, {"label": "C", "text": "32\\u5398\\u7c73", "is_correct": false}, {"label": "D", "text": "48\\u5398\\u7c73", "is_correct": false}]	"A"	"\\u5ba2\\u89c2\\u9898"	["\\u6700\\u5927\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u5c31\\u662f\\u957f\\u65b9\\u5f62\\u7684\\u5bbd\\u3002"]	3	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5728\\u957f\\u65b9\\u5f62\\u4e2d\\u526a\\u6700\\u5927\\u7684\\u6b63\\u65b9\\u5f62\\uff0c\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u7b49\\u4e8e\\u957f\\u65b9\\u5f62\\u7684\\u5bbd\\uff0c\\u53736\\u5398\\u7c73\\u3002\\u6b63\\u65b9\\u5f62\\u5468\\u957f=\\u8fb9\\u957f\\u00d74=6\\u00d74=24\\u5398\\u7c73\\u3002\\u8003\\u67e5\\u6b63\\u65b9\\u5f62\\u7279\\u5f81\\u53ca\\u5468\\u957f\\u516c\\u5f0f\\u7684\\u7efc\\u5408\\u8fd0\\u7528\\u3002"}	2026-08-13 11:05:10.789975	2026-08-13 11:05:10.789976
04d1f921-3a9d-4ae8-8602-5f345023152a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	fill_blank	四边形有______条直的边，有______个角。	[]	"4\\uff1b4"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206"	["\\u76f4\\u63a5\\u6570\\u4e00\\u6570\\u56db\\u8fb9\\u5f62\\u7684\\u8fb9\\u548c\\u89d2\\u3002"]	1	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81\\uff1a\\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u548c4\\u4e2a\\u89d2\\u3002"}	2026-08-13 11:05:10.789977	2026-08-13 11:05:10.789978
cfe78900-7ff3-4deb-8f12-d7b3350e0e78	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	fill_blank	一个长方形长是12厘米，宽是8厘米，从中剪下一个最大的正方形，这个正方形的周长是______厘米，剩下图形的周长是______厘米。	null	"32\\uff1b24"	"\\u4e24\\u4e2a\\u7a7a\\u90fd\\u586b\\u5bf9\\u624d\\u5f97\\u5206"	["\\u6700\\u5927\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u7b49\\u4e8e\\u957f\\u65b9\\u5f62\\u7684\\u5bbd\\u3002"]	3	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u526a\\u4e0b\\u7684\\u6700\\u5927\\u6b63\\u65b9\\u5f62\\u8fb9\\u957f\\u7b49\\u4e8e\\u957f\\u65b9\\u5f62\\u7684\\u5bbd8\\u5398\\u7c73\\uff0c\\u5176\\u5468\\u957f=8\\u00d74=32\\u5398\\u7c73\\u3002\\u5269\\u4e0b\\u56fe\\u5f62\\u662f\\u957f8\\u5398\\u7c73\\u3001\\u5bbd4\\u5398\\u7c73\\u7684\\u957f\\u65b9\\u5f62\\uff0c\\u5468\\u957f=(8+4)\\u00d72=24\\u5398\\u7c73\\u3002\\u8003\\u67e5\\u6b63\\u65b9\\u5f62\\u7279\\u5f81\\u548c\\u5468\\u957f\\u516c\\u5f0f\\u7684\\u7efc\\u5408\\u8fd0\\u7528\\u3002"}	2026-08-13 11:05:10.789978	2026-08-13 11:05:10.789979
b0283575-b0c0-403f-8fff-f1195944a544	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	short_answer	下面哪些图形是四边形？请写出序号。①三角形 ②正方形 ③长方形 ④五边形 ⑤平行四边形	[]	"\\u2461\\u2462\\u2464"	"\\u6bcf\\u9009\\u5bf9\\u4e00\\u4e2a\\u5f971\\u5206\\uff0c\\u9009\\u9519\\u4e00\\u4e2a\\u62631\\u5206\\uff0c\\u6263\\u5b8c\\u4e3a\\u6b62\\u3002"	["\\u6570\\u4e00\\u6570\\u6bcf\\u4e2a\\u56fe\\u5f62\\u6709\\u51e0\\u6761\\u76f4\\u7684\\u8fb9\\u3002"]	1	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81\\uff1a\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u548c4\\u4e2a\\u89d2\\u3002\\u6b63\\u65b9\\u5f62\\u3001\\u957f\\u65b9\\u5f62\\u3001\\u5e73\\u884c\\u56db\\u8fb9\\u5f62\\u90fd\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u548c4\\u4e2a\\u89d2\\uff0c\\u662f\\u56db\\u8fb9\\u5f62\\uff1b\\u4e09\\u89d2\\u5f62\\u67093\\u6761\\u8fb9\\uff0c\\u4e94\\u8fb9\\u5f62\\u67095\\u6761\\u8fb9\\uff0c\\u90fd\\u4e0d\\u662f\\u56db\\u8fb9\\u5f62\\u3002"}	2026-08-13 11:05:10.78998	2026-08-13 11:05:10.789981
b2883666-c206-4ca4-bbf8-9b87727f6fc1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	short_answer	用一根长32厘米的铁丝围成一个正方形，这个正方形的边长是多少厘米？如果用这根铁丝围成一个宽6厘米的长方形，这个长方形的长是多少厘米？	[]	"\\u6b63\\u65b9\\u5f62\\u8fb9\\u957f8\\u5398\\u7c73\\uff1b\\u957f\\u65b9\\u5f62\\u957f10\\u5398\\u7c73"	"\\u6b63\\u65b9\\u5f62\\u8fb9\\u957f\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u957f\\u65b9\\u5f62\\u957f\\u6b63\\u786e\\u5f973\\u5206\\uff0c\\u5355\\u4f4d\\u6b63\\u786e\\u5f971\\u5206\\u3002"	["\\u94c1\\u4e1d\\u957f\\u5ea6\\u4e0d\\u53d8\\uff0c\\u5148\\u6c42\\u957f\\u4e0e\\u5bbd\\u7684\\u548c\\u3002"]	3	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u94c1\\u4e1d\\u957f\\u5ea6\\u5c31\\u662f\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\uff0c\\u8fb9\\u957f=32\\u00f74=8\\u5398\\u7c73\\u3002\\u56f4\\u6210\\u957f\\u65b9\\u5f62\\u65f6\\uff0c\\u5468\\u957f\\u4ecd\\u4e3a32\\u5398\\u7c73\\uff0c\\u957f+\\u5bbd=32\\u00f72=16\\u5398\\u7c73\\uff0c\\u5bbd6\\u5398\\u7c73\\uff0c\\u6240\\u4ee5\\u957f=16-6=10\\u5398\\u7c73\\u3002\\u7efc\\u5408\\u8003\\u67e5\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f\\u548c\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f\\u7684\\u9006\\u5411\\u5e94\\u7528\\u3002"}	2026-08-13 11:05:10.789981	2026-08-13 11:05:10.789982
d8d80b49-7cc9-4700-955a-5b5b206686a8	c48eadf1-a564-4f86-9806-c3dfbadd04f8	adc8748c-0b78-4b5b-b809-0d4c88f75fc3	short_answer	一个长方形菜地的长是15米，宽是8米。如果要用篱笆围一圈，但留出2米宽的门（不围篱笆），需要篱笆多少米？	[]	"46\\u7c73"	"\\u6309\\u6b65\\u9aa4\\u7ed9\\u5206\\uff1a\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u8ba1\\u7b97\\u6b63\\u786e\\u5f972\\u5206\\uff0c\\u51cf\\u53bb\\u95e8\\u5bbd\\u5f971\\u5206\\uff0c\\u5355\\u4f4d\\u6b63\\u786e\\u5f971\\u5206\\u3002"	["\\u5148\\u7b97\\u957f\\u65b9\\u5f62\\u5468\\u957f\\uff0c\\u518d\\u51cf\\u53bb\\u95e8\\u5bbd\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u957f\\u65b9\\u5f62\\u5468\\u957f\\uff1a(15+8)\\u00d72=46\\u7c73\\uff0c\\u518d\\u51cf\\u53bb\\u95e8\\u5bbd2\\u7c73\\uff1a46-2=44\\u7c73\\u3002\\u6ce8\\u610f\\u95e8\\u7684\\u4f4d\\u7f6e\\u4e0d\\u5f71\\u54cd\\u603b\\u957f\\uff0c\\u53ea\\u9700\\u51cf\\u53bb\\u95e8\\u5bbd\\u3002\\u8003\\u67e5\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f\\u53ca\\u5b9e\\u9645\\u5e94\\u7528\\u3002"}	2026-08-13 11:05:10.789983	2026-08-13 11:05:10.789984
a3ac7ca3-082c-40c2-88e5-94acfda4092d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	把一张正方形纸平均分成4份，涂色部分占3份，涂色部分用分数表示是（ ）。	[{"label": "A", "text": "1/4", "is_correct": false}, {"label": "B", "text": "3/4", "is_correct": true}, {"label": "C", "text": "4/3", "is_correct": false}, {"label": "D", "text": "3/1", "is_correct": false}]	"B"	"\\u9009\\u62e9\\u6b63\\u786e\\u9009\\u9879\\u5373\\u53ef"	["3\\u4efd\\u5c31\\u662f3\\u4e2a\\u56db\\u5206\\u4e4b\\u4e00"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5e73\\u5747\\u5206\\u62104\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f1/4\\uff0c3\\u4efd\\u5c31\\u662f3\\u4e2a1/4\\uff0c\\u53733/4\\uff0c\\u8003\\u67e5\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49\\u3002"}	2026-08-13 11:05:10.791816	2026-08-13 11:05:10.79182
88dfa3ff-e66e-47e0-abfa-74db9a238c3e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	把一个圆平均分成3份，每份是它的几分之一？	[{"label": "A", "text": "\\u4e8c\\u5206\\u4e4b\\u4e00", "is_correct": false}, {"label": "B", "text": "\\u4e09\\u5206\\u4e4b\\u4e00", "is_correct": true}, {"label": "C", "text": "\\u56db\\u5206\\u4e4b\\u4e00", "is_correct": false}, {"label": "D", "text": "\\u4e94\\u5206\\u4e4b\\u4e00", "is_correct": false}]	"B"	"\\u9009\\u62e9\\u6b63\\u786e\\u9009\\u9879\\u5373\\u53ef"	["\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u4efd\\uff0c\\u6bcf\\u4efd\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u4e00"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a\\u4e00\\u4e2a\\u5706\\u5e73\\u5747\\u5206\\u62103\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u5b83\\u7684\\u4e09\\u5206\\u4e4b\\u4e00\\uff0c\\u8003\\u67e5\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49\\u3002"}	2026-08-13 11:05:10.791821	2026-08-13 11:05:10.791822
f62f323e-dcf5-4a46-92da-3cd590d34040	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	分数 3/5 中，5 叫什么？	[{"label": "A", "text": "\\u5206\\u5b50", "is_correct": false}, {"label": "B", "text": "\\u5206\\u6570\\u7ebf", "is_correct": false}, {"label": "C", "text": "\\u5206\\u6bcd", "is_correct": true}, {"label": "D", "text": "\\u5206\\u6570\\u503c", "is_correct": false}]	"C"	"\\u9009\\u62e9\\u6b63\\u786e\\u9009\\u9879\\u5373\\u53ef"	["\\u5206\\u6570\\u7ebf\\u4e0b\\u9762\\u7684\\u6570\\u662f\\u5206\\u6bcd"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5206\\u6570\\u4e2d\\uff0c\\u5206\\u6570\\u7ebf\\u4e0b\\u9762\\u7684\\u6570\\u53eb\\u5206\\u6bcd\\uff0c\\u6240\\u4ee55\\u662f\\u5206\\u6bcd\\uff0c\\u8003\\u67e5\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0\\u3002"}	2026-08-13 11:05:10.791823	2026-08-13 11:05:10.791824
04915260-200e-4fef-848c-49b552b3cbab	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	把一根绳子剪成同样长的5段，每段是这根绳子的（ ）。	[{"label": "A", "text": "1/4", "is_correct": false}, {"label": "B", "text": "1/5", "is_correct": true}, {"label": "C", "text": "4/5", "is_correct": false}, {"label": "D", "text": "5/5", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206"	["\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u4efd\\uff0c\\u6bcf\\u4efd\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u4e00\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a\\u4e00\\u6839\\u7ef3\\u5b50\\u5e73\\u5747\\u5206\\u62105\\u6bb5\\uff0c\\u6bcf\\u6bb5\\u662f\\u5b83\\u7684\\u4e94\\u5206\\u4e4b\\u4e00\\uff0c\\u5199\\u4f5c1/5\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49\\u3002"}	2026-08-13 11:05:10.791824	2026-08-13 11:05:10.791825
ff958497-036d-4715-93b7-747f49ea49b1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	比较 3/8 和 5/8 的大小，正确的是（ ）。	[{"label": "A", "text": "3/8 \\uff1e 5/8", "is_correct": false}, {"label": "B", "text": "3/8 \\uff1c 5/8", "is_correct": true}, {"label": "C", "text": "3/8 \\uff1d 5/8", "is_correct": false}, {"label": "D", "text": "\\u65e0\\u6cd5\\u6bd4\\u8f83", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206"	["\\u540c\\u5206\\u6bcd\\u5206\\u6570\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5927\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5c31\\u5927\\u30023/8\\u548c5/8\\u5206\\u6bcd\\u76f8\\u540c\\uff0c\\u5206\\u5b505\\u5927\\u4e8e3\\uff0c\\u6240\\u4ee53/8\\uff1c5/8\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u3002"}	2026-08-13 11:05:10.791826	2026-08-13 11:05:10.791827
73f38cd1-f5f4-4688-99ef-c2c20ff05980	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	分数 4/9 中，4 是（ ）。	[{"label": "A", "text": "\\u5206\\u5b50", "is_correct": true}, {"label": "B", "text": "\\u5206\\u6bcd", "is_correct": false}, {"label": "C", "text": "\\u5206\\u6570\\u7ebf", "is_correct": false}, {"label": "D", "text": "\\u5206\\u6570\\u503c", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206"	["\\u5206\\u6570\\u7ebf\\u4e0a\\u9762\\u7684\\u6570\\u662f\\u5206\\u5b50\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5728\\u5206\\u6570\\u4e2d\\uff0c\\u4e0a\\u9762\\u7684\\u6570\\u53eb\\u5206\\u5b50\\uff0c\\u4e0b\\u9762\\u7684\\u6570\\u53eb\\u5206\\u6bcd\\u30024\\u5728\\u5206\\u6570\\u7ebf\\u7684\\u4e0a\\u9762\\uff0c\\u6240\\u4ee5\\u662f\\u5206\\u5b50\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0\\u3002"}	2026-08-13 11:05:10.791827	2026-08-13 11:05:10.791828
0a97eb65-a96f-44ed-b7df-5b6b47c994f4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	1 减 3/7 等于（ ）。	[{"label": "A", "text": "4/7", "is_correct": true}, {"label": "B", "text": "3/7", "is_correct": false}, {"label": "C", "text": "1/7", "is_correct": false}, {"label": "D", "text": "7/7", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206"	["\\u628a1\\u770b\\u6210\\u4e0e\\u51cf\\u6570\\u5206\\u6bcd\\u76f8\\u540c\\u7684\\u5206\\u6570\\u518d\\u51cf\\u3002"]	2	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8ba1\\u7b971\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u65f6\\uff0c\\u628a1\\u770b\\u4f5c\\u4e0e\\u51cf\\u6570\\u5206\\u6bcd\\u76f8\\u540c\\u7684\\u5206\\u6570\\uff0c\\u53731=7/7\\uff0c7/7-3/7=4/7\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u3002"}	2026-08-13 11:05:10.791829	2026-08-13 11:05:10.791829
80d3092e-3ec7-4b4d-af6d-f40b4f7d1123	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	mcq	一根绳子，第一次用去全长的 2/7，第二次用去全长的 3/7，两次一共用去全长的几分之几？还剩下全长的几分之几？	[{"label": "A", "text": "\\u4e00\\u5171\\u7528\\u53bb 5/7\\uff0c\\u5269\\u4e0b 2/7", "is_correct": true}, {"label": "B", "text": "\\u4e00\\u5171\\u7528\\u53bb 5/7\\uff0c\\u5269\\u4e0b 5/7", "is_correct": false}, {"label": "C", "text": "\\u4e00\\u5171\\u7528\\u53bb 2/7\\uff0c\\u5269\\u4e0b 5/7", "is_correct": false}, {"label": "D", "text": "\\u4e00\\u5171\\u7528\\u53bb 3/7\\uff0c\\u5269\\u4e0b 4/7", "is_correct": false}]	"A"	"\\u6b63\\u786e\\u9009\\u9879A\\uff0c\\u51712\\u5206"	["\\u5148\\u7b97\\u4e24\\u6b21\\u5171\\u7528\\u53bb\\u591a\\u5c11\\uff0c\\u518d\\u75281\\u51cf\\u53bb\\u5171\\u7528\\u53bb\\u7684\\u90e8\\u5206\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u7b97\\u4e00\\u5171\\u7528\\u53bb\\uff1a2/7+3/7=5/7\\uff08\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u6cd5\\uff09\\uff1b\\u518d\\u7b97\\u5269\\u4e0b\\uff1a1-5/7=2/7\\uff081\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\uff09\\u3002\\u4e24\\u4e2a\\u77e5\\u8bc6\\u70b9\\u7efc\\u5408\\uff0c\\u9700\\u8981\\u4e24\\u6b65\\u8ba1\\u7b97\\u3002"}	2026-08-13 11:05:10.79183	2026-08-13 11:05:10.791831
1e0a5e2b-5b7b-4dd8-9b96-049699e3dcff	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	分数 3/8 中，分子是______，分母是______，分数线表示______。	null	"3\\uff1b8\\uff1b\\u5e73\\u5747\\u5206"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51713\\u5206\\u3002"	["\\u5206\\u6570\\u7ebf\\u4e0a\\u9762\\u7684\\u6570\\u53eb\\u5206\\u5b50\\uff0c\\u4e0b\\u9762\\u7684\\u6570\\u53eb\\u5206\\u6bcd\\u3002"]	1	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u201c\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0\\u201d\\u3002\\u5728\\u5206\\u65703/8\\u4e2d\\uff0c\\u4e0a\\u9762\\u76843\\u662f\\u5206\\u5b50\\uff0c\\u4e0b\\u9762\\u76848\\u662f\\u5206\\u6bcd\\uff0c\\u5206\\u6570\\u7ebf\\u8868\\u793a\\u5e73\\u5747\\u5206\\u3002"}	2026-08-13 11:05:10.791832	2026-08-13 11:05:10.791832
4a99f54e-6e61-429d-8766-4651acea8480	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	把一个月饼平均分成4份，每份是它的______分之一，写作______。	null	"\\u56db\\uff1b1/4"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206\\u3002"	["\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u4efd\\uff0c\\u6bcf\\u4efd\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u4e00\\u3002"]	1	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u201c\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49\\u201d\\u53ca\\u5206\\u6570\\u5199\\u6cd5\\u3002\\u5e73\\u5747\\u5206\\u62104\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u56db\\u5206\\u4e4b\\u4e00\\uff0c\\u5199\\u4f5c1/4\\u3002"}	2026-08-13 11:05:10.791833	2026-08-13 11:05:10.791834
81e65fdf-f0dc-481a-9092-db611a15c3cf	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	把一个圆平均分成6份，每份是它的______，读作______。	null	"1/6\\uff1b\\u516d\\u5206\\u4e4b\\u4e00"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51712\\u5206\\u3002"	["\\u5206\\u6bcd\\u8868\\u793a\\u5e73\\u5747\\u5206\\u6210\\u7684\\u4efd\\u6570\\u3002"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u201c\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49\\u201d\\u53ca\\u5206\\u6570\\u8bfb\\u6cd5\\u3002\\u5e73\\u5747\\u5206\\u62106\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f1/6\\uff0c\\u8bfb\\u4f5c\\u516d\\u5206\\u4e4b\\u4e00\\u3002"}	2026-08-13 11:05:10.791859	2026-08-13 11:05:10.79186
5d65d0e6-7108-4338-a64a-3ee88fa35cde	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	在○里填上“＞”“＜”或“＝”。\n(1) 3/7 ○ 5/7\n(2) 1/3 ○ 1/5：______。	null	"(1)\\uff1c\\uff1b(2)\\uff1e"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206"	["\\u540c\\u5206\\u6bcd\\u6bd4\\u5206\\u5b50\\uff0c\\u5206\\u5b50\\u662f1\\u7684\\u6bd4\\u5206\\u6bcd\\uff0c\\u5206\\u6bcd\\u5927\\u7684\\u53cd\\u800c\\u5c0f\\u3002"]	2	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "(1)\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5927\\uff0c3/7\\uff1c5/7\\uff1b(2)\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\uff0c\\u5206\\u6bcd\\u5927\\u7684\\u5206\\u6570\\u53cd\\u800c\\u5c0f\\uff0c1/3\\uff1e1/5\\u3002\\u8003\\u67e5\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u548c\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u3002"}	2026-08-13 11:05:10.791861	2026-08-13 11:05:10.791861
5521b724-995b-4564-a3b0-6274090ff699	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	把一张长方形纸平均分成10份，每份是它的______，这样的4份是______，读作______。	null	"1/10\\uff1b4/10\\uff1b\\u5341\\u5206\\u4e4b\\u56db"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51716\\u5206"	["\\u6bcf\\u4efd\\u662f\\u51e0\\u5206\\u4e4b\\u4e00\\uff0c\\u51e0\\u4efd\\u5c31\\u662f\\u51e0\\u4e2a\\u51e0\\u5206\\u4e4b\\u4e00\\u3002"]	2	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5e73\\u5747\\u5206\\u621010\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u5b83\\u76841/10\\uff0c4\\u4efd\\u662f4\\u4e2a1/10\\uff0c\\u53734/10\\uff0c\\u8bfb\\u4f5c\\u5341\\u5206\\u4e4b\\u56db\\u3002\\u8003\\u67e5\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49\\u3001\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49\\u53ca\\u5206\\u6570\\u7684\\u8bfb\\u6cd5\\u3002"}	2026-08-13 11:05:10.791862	2026-08-13 11:05:10.791863
677c9d9c-7286-43e8-878c-fb58ab0c49cb	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	把一块蛋糕平均分成8份，吃了其中的3份，吃了这块蛋糕的______，还剩______。	null	"3/8\\uff1b5/8"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206"	["\\u5148\\u770b\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u4efd\\uff0c\\u53d6\\u4e86\\u51e0\\u4efd\\u3002"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a\\u86cb\\u7cd5\\u5e73\\u5747\\u5206\\u62108\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u5b83\\u76841/8\\uff0c3\\u4efd\\u5c31\\u662f3\\u4e2a1/8\\uff0c\\u53733/8\\uff1b\\u5269\\u4e0b5\\u4efd\\uff0c\\u53735/8\\u3002\\u8003\\u67e5\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49\\u548c\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u51cf\\u6cd5\\u3002"}	2026-08-13 11:05:10.791863	2026-08-13 11:05:10.791864
15350bca-6037-4c9b-b6f9-2861c0ce5014	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	计算：1 - 4/9 = ______；1 - 7/12 = ______。	null	"5/9\\uff1b5/12"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206"	["\\u628a1\\u5199\\u6210\\u4e0e\\u51cf\\u6570\\u5206\\u6bcd\\u76f8\\u540c\\u7684\\u5206\\u6570\\u518d\\u51cf\\u3002"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "1\\u53ef\\u4ee5\\u770b\\u4f5c\\u5206\\u5b50\\u5206\\u6bcd\\u76f8\\u540c\\u7684\\u5206\\u6570\\uff0c1-4/9=9/9-4/9=5/9\\uff1b1-7/12=12/12-7/12=5/12\\u3002\\u8003\\u67e51\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u3002"}	2026-08-13 11:05:10.791865	2026-08-13 11:05:10.791865
b66a2b94-a6d8-4797-afd4-b3a1c3ad80bd	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	妈妈把一块巧克力平均分成10份，弟弟吃了2份，哥哥吃了3份。两人一共吃了这块巧克力的______，还剩这块巧克力的______。	null	"5/10\\uff08\\u62161/2\\uff09\\uff0c5/10\\uff08\\u62161/2\\uff09"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206\\uff1b\\u5206\\u6570\\u4e66\\u5199\\u6b63\\u786e\\u5373\\u53ef\\uff0c\\u4e0d\\u8981\\u6c42\\u7ea6\\u5206\\u3002"	["\\u5148\\u5206\\u522b\\u5199\\u51fa\\u5f1f\\u5f1f\\u3001\\u54e5\\u54e5\\u5403\\u7684\\u4efd\\u6570\\u5360\\u6574\\u4f53\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff0c\\u518d\\u76f8\\u52a0\\uff1b\\u5269\\u4e0b\\u75281\\u51cf\\u53bb\\u4e00\\u5171\\u5403\\u7684\\u3002"]	3	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5\\u53ca1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u3002\\u5f1f\\u5f1f\\u5403\\u4e862/10\\uff0c\\u54e5\\u54e5\\u5403\\u4e863/10\\uff0c\\u4e00\\u5171\\u5403\\u4e862/10+3/10=5/10\\uff1b\\u5269\\u4e0b1-5/10=5/10\\u3002"}	2026-08-13 11:05:10.791866	2026-08-13 11:05:10.791867
8b67b681-db21-457a-9c2a-da29eca31ab7	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	一根绳子，第一次用去全长的2/7，第二次用去全长的3/7，两次共用去全长的______，还剩全长的______。	null	"5/7\\uff0c2/7"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206\\uff1b\\u5206\\u6570\\u4e66\\u5199\\u6b63\\u786e\\u5373\\u53ef\\u3002"	["\\u4e24\\u6b21\\u7528\\u53bb\\u7684\\u5206\\u6570\\u76f8\\u52a0\\u5f97\\u5230\\u5171\\u7528\\u53bb\\uff1b\\u5269\\u4e0b\\u75281\\u51cf\\u53bb\\u5171\\u7528\\u53bb\\u7684\\u5206\\u6570\\u3002"]	3	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5\\u53ca1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u3002\\u4e24\\u6b21\\u5171\\u7528\\u53bb2/7+3/7=5/7\\uff1b\\u5269\\u4e0b1-5/7=2/7\\u3002"}	2026-08-13 11:05:10.791868	2026-08-13 11:05:10.791869
a02b48bf-b26f-40e0-8d91-c8e8411faad2	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	fill_blank	在 1/6、1/4、1/3 这三个分数中，最大的是______，最小的是______。	null	"1/3\\uff0c1/6"	"\\u6bcf\\u7a7a2\\u5206\\uff0c\\u51714\\u5206\\uff1b\\u586b\\u5206\\u6570\\u6216\\u6587\\u5b57\\u5747\\u53ef\\u3002"	["\\u5206\\u5b50\\u90fd\\u662f1\\uff0c\\u5206\\u6bcd\\u5927\\u7684\\u5206\\u6570\\u53cd\\u800c\\u5c0f\\u3002"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u3002\\u5206\\u5b50\\u76f8\\u540c\\uff0c\\u5206\\u6bcd\\u8d8a\\u5927\\u5206\\u6570\\u8d8a\\u5c0f\\uff0c\\u6240\\u4ee51/3>1/4>1/6\\u3002"}	2026-08-13 11:05:10.79187	2026-08-13 11:05:10.79187
c2552736-3ee8-471f-8d0b-aa2b08f18950	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	比较下面每组分数的大小，在○里填上“＞”“＜”或“＝”。\n（1）1/4 ○ 1/5\n（2）2/7 ○ 4/7\n（3）1/3 ○ 2/3	[]	"\\uff081\\uff09\\uff1e\\uff082\\uff09\\uff1c\\uff083\\uff09\\uff1c"	"\\u6bcf\\u7a7a1\\u5206\\uff0c\\u51713\\u5206\\u3002"	["\\u5206\\u5b50\\u76f8\\u540c\\u770b\\u5206\\u6bcd\\uff0c\\u5206\\u6bcd\\u76f8\\u540c\\u770b\\u5206\\u5b50\\u3002"]	1	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8003\\u67e5\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u548c\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u3002\\u5206\\u5b50\\u76f8\\u540c\\uff0c\\u5206\\u6bcd\\u5927\\u7684\\u5206\\u6570\\u5c0f\\uff1b\\u5206\\u6bcd\\u76f8\\u540c\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5927\\u3002"}	2026-08-13 11:05:10.791871	2026-08-13 11:05:10.791872
6e64dfde-0a79-4cd2-8f92-083f7e948f1d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	把一条彩带平均分成6份，其中的5份是这条彩带的几分之几？	[]	"5/6"	"\\u5199\\u51fa5/6\\u5373\\u53ef"	["\\u6bcf\\u4efd\\u662f1/6"]	2	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5e73\\u5747\\u5206\\u62106\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f1/6\\uff0c5\\u4efd\\u5c31\\u662f5\\u4e2a1/6\\uff0c\\u53735/6\\u3002"}	2026-08-13 11:05:10.791872	2026-08-13 11:05:10.791873
d54732c6-1ed9-4a45-910e-32edc516e820	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	计算：5/8 + 2/8 = ？	[]	"7/8"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u5206\\u6bcd\\u4e0d\\u53d8\\uff0c\\u5206\\u5b50\\u76f8\\u52a0"]	2	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u76f8\\u52a0\\uff0c\\u5206\\u6bcd\\u4e0d\\u53d8\\uff0c\\u5206\\u5b50\\u76f8\\u52a0\\uff1a5+2=7\\uff0c\\u6240\\u4ee5\\u7ed3\\u679c\\u662f7/8\\u3002"}	2026-08-13 11:05:10.791874	2026-08-13 11:05:10.791875
3e939acd-9013-4240-993e-dc6976e2f8a0	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	计算：1 - 3/7 = ？	[]	"4/7"	"\\u7ed3\\u679c\\u6b63\\u786e\\u5373\\u53ef"	["\\u628a1\\u770b\\u4f5c7/7"]	2	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u628a1\\u770b\\u62107/7\\uff0c7/7 - 3/7 = 4/7\\u3002"}	2026-08-13 11:05:10.791875	2026-08-13 11:05:10.791876
358bf0e4-5533-473b-8f8f-ec10d9e9b5d9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	比较大小：3/8 ○ 5/8	[]	"3/8 < 5/8"	"\\u586b\\u5bf9\\u4e0d\\u7b49\\u53f7\\u5373\\u53ef"	["\\u5206\\u6bcd\\u76f8\\u540c\\u770b\\u5206\\u5b50"]	2	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5927\\uff0c3<5\\uff0c\\u6240\\u4ee53/8<5/8\\u3002"}	2026-08-13 11:05:10.791877	2026-08-13 11:05:10.791877
4657cd4d-95d0-4c8e-996a-e0b660189fe4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	一根绳子，第一次用去全长的1/5，第二次用去全长的2/5，第三次用去全长的1/5。三次一共用去全长的几分之几？还剩全长的几分之几？	[]	"\\u4e09\\u6b21\\u4e00\\u5171\\u7528\\u53bb\\u5168\\u957f\\u76844/5\\uff0c\\u8fd8\\u5269\\u5168\\u957f\\u76841/5\\u3002"	"\\u6b63\\u786e\\u8ba1\\u7b971/5+2/5+1/5=4/5\\u5f97\\u4e00\\u534a\\u5206\\uff0c\\u518d\\u7b971-4/5=1/5\\u5f97\\u6ee1\\u5206\\u3002"	["\\u4e09\\u6b21\\u7528\\u53bb\\u7684\\u5206\\u6570\\u76f4\\u63a5\\u76f8\\u52a0\\uff0c\\u6ce8\\u610f\\u5206\\u6bcd\\u4e0d\\u53d8\\u3002"]	3	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u8fde\\u52a0\\u548c1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u3002\\u5148\\u7b971/5+2/5+1/5=4/5\\uff0c\\u518d\\u75281-4/5=1/5\\u3002"}	2026-08-13 11:05:10.791878	2026-08-13 11:05:10.791879
1c97282b-b1e8-4914-9670-6e5e6ff5d14d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	一根彩带，第一次剪去它的1/6，第二次剪去它的2/6，第三次剪去它的3/6。三次一共剪去全长的几分之几？还剩全长的几分之几？	[]	"\\u4e09\\u6b21\\u4e00\\u5171\\u526a\\u53bb\\u5168\\u957f\\u76846/6\\uff08\\u53731\\uff09\\uff0c\\u8fd8\\u5269\\u5168\\u957f\\u76840\\uff08\\u5373\\u6ca1\\u6709\\u5269\\u4f59\\uff09\\u3002"	"\\u6b63\\u786e\\u8ba1\\u7b971/6+2/6+3/6=6/6=1\\u5f97\\u4e00\\u534a\\u5206\\uff0c\\u80fd\\u8bf4\\u660e\\u8fd8\\u52690\\uff08\\u6216\\u6ca1\\u6709\\u5269\\u4f59\\uff09\\u5f97\\u6ee1\\u5206\\u3002"	["\\u7b2c\\u4e09\\u6b21\\u526a\\u53bb\\u76843/6\\u52a0\\u4e0a\\u524d\\u4e24\\u6b21\\uff0c\\u6b63\\u597d\\u7b49\\u4e8e\\u591a\\u5c11\\uff1f"]	3	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u8fde\\u52a0\\u548c1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u30021/6+2/6+3/6=6/6=1\\uff0c\\u8bf4\\u660e\\u6574\\u6839\\u5f69\\u5e26\\u88ab\\u526a\\u5b8c\\uff0c\\u6240\\u4ee5\\u8fd8\\u52690\\u3002"}	2026-08-13 11:05:10.791879	2026-08-13 11:05:10.79188
fc6922d8-7fbd-4b55-8d9d-1e800b967641	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（1）班有45人，其中订阅《数学报》的有28人，订阅《语文报》的有30人，每人至少订阅一种。两种报纸都订阅的有______人。	[]	"13"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b13\\u3002"	["\\u5148\\u7b97\\u4e24\\u79cd\\u62a5\\u7eb8\\u8ba2\\u9605\\u4eba\\u6570\\u4e4b\\u548c\\uff0c\\u518d\\u51cf\\u53bb\\u5168\\u73ed\\u603b\\u4eba\\u6570\\u3002"]	2	15	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5df2\\u77e5\\u603b\\u4eba\\u657045\\uff0c\\u8ba2\\u9605\\u6570\\u5b66\\u62a528\\u4eba\\uff0c\\u8ba2\\u9605\\u8bed\\u6587\\u62a530\\u4eba\\uff0c\\u6bcf\\u4eba\\u81f3\\u5c11\\u8ba2\\u4e00\\u79cd\\uff0c\\u5219\\u4e24\\u79cd\\u90fd\\u8ba2\\u7684\\u4eba\\u6570=28+30-45=13\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\uff08\\u5e76\\u96c6\\u4e0e\\u4ea4\\u96c6\\uff09\\u3002"}	2026-08-13 11:05:10.806797	2026-08-13 11:05:10.806798
435ab459-6ff3-4a4c-abb7-8174ca96ab38	c48eadf1-a564-4f86-9806-c3dfbadd04f8	67e09a10-dd57-4d13-8dae-5eff4558f27c	short_answer	小华看一本故事书，第一天看了全书的2/9，第二天看了全书的4/9。两天一共看了全书的几分之几？还剩全书的几分之几没有看？	[]	"\\u4e24\\u5929\\u4e00\\u5171\\u770b\\u4e86\\u5168\\u4e66\\u76846/9\\uff08\\u53732/3\\uff09\\uff0c\\u8fd8\\u5269\\u5168\\u4e66\\u76843/9\\uff08\\u53731/3\\uff09\\u6ca1\\u6709\\u770b\\u3002"	"\\u80fd\\u6b63\\u786e\\u5217\\u5f0f\\u5e76\\u8ba1\\u7b97\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u6cd5\\u5f976/9\\uff0c\\u518d\\u8ba1\\u7b971-6/9\\u5f973/9\\uff0c\\u4e24\\u4e2a\\u7ed3\\u679c\\u90fd\\u5bf9\\u5f97\\u6ee1\\u5206\\uff1b\\u82e5\\u672a\\u7ea6\\u5206\\u4e0d\\u6263\\u5206\\u3002"	["\\u628a\\u5168\\u4e66\\u770b\\u4f5c1\\uff0c\\u5148\\u7b97\\u4e24\\u5929\\u4e00\\u5171\\u770b\\u4e86\\u591a\\u5c11\\u3002"]	3	26	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5\\u548c1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u3002\\u5148\\u7b972/9+4/9=6/9\\uff0c\\u628a\\u5168\\u4e66\\u770b\\u4f5c1\\uff0c\\u75281-6/9=3/9\\uff0c\\u5373\\u8fd8\\u52693/9\\u3002"}	2026-08-13 11:05:10.791881	2026-08-13 11:05:10.791881
de25ec09-3094-4cec-9330-731f6d6e68f5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（1）班参加跳绳比赛的有9人，参加踢毽比赛的有8人，其中两项都参加的有3人。参加这两项比赛的一共有多少人？	[{"label": "A", "text": "17\\u4eba", "is_correct": false}, {"label": "B", "text": "14\\u4eba", "is_correct": true}, {"label": "C", "text": "20\\u4eba", "is_correct": false}, {"label": "D", "text": "11\\u4eba", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206"	["\\u5148\\u52a0\\u518d\\u51cf\\u53bb\\u91cd\\u590d\\u7684\\u4eba\\u6570"]	1	1	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u53c2\\u52a0\\u8df3\\u7ef3\\u76849\\u4eba\\u52a0\\u4e0a\\u53c2\\u52a0\\u8e22\\u6bfd\\u76848\\u4eba\\uff0c\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u76843\\u4eba\\u88ab\\u91cd\\u590d\\u8ba1\\u7b97\\u4e86\\u4e00\\u6b21\\uff0c\\u6240\\u4ee5\\u603b\\u4eba\\u6570\\u4e3a9+8-3=14\\u4eba\\u3002"}	2026-08-13 11:05:10.80677	2026-08-13 11:05:10.806776
2ec92af3-d892-4ca2-9f43-cb447b94f174	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（2）班参加美术组的有12人，参加音乐组的有10人，两个组都参加的有4人。只参加美术组的有多少人？	[{"label": "A", "text": "8\\u4eba", "is_correct": true}, {"label": "B", "text": "6\\u4eba", "is_correct": false}, {"label": "C", "text": "12\\u4eba", "is_correct": false}, {"label": "D", "text": "16\\u4eba", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206"	["\\u4ece\\u7f8e\\u672f\\u7ec4\\u4eba\\u6570\\u4e2d\\u53bb\\u6389\\u91cd\\u590d\\u76844\\u4eba"]	1	2	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u4ea4\\u96c6\\u4e0e\\u5e76\\u96c6\\u3002\\u53ea\\u53c2\\u52a0\\u7f8e\\u672f\\u7ec4\\u7684\\u4eba\\u6570\\u7b49\\u4e8e\\u53c2\\u52a0\\u7f8e\\u672f\\u7ec4\\u7684\\u603b\\u4eba\\u6570\\u51cf\\u53bb\\u4e24\\u4e2a\\u7ec4\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff0c\\u537312-4=8\\u4eba\\u3002"}	2026-08-13 11:05:10.806778	2026-08-13 11:05:10.806779
b0f908d2-29ac-45d7-9d1a-cf6167c6c122	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	下面哪幅图能清楚地表示出“既喜欢苹果又喜欢香蕉”的人数？	[{"label": "A", "text": "\\u4e24\\u4e2a\\u5206\\u5f00\\u7684\\u5706\\u5708\\uff0c\\u6ca1\\u6709\\u91cd\\u53e0", "is_correct": false}, {"label": "B", "text": "\\u4e24\\u4e2a\\u5706\\u5708\\u6709\\u4e00\\u90e8\\u5206\\u91cd\\u53e0\\u5728\\u4e00\\u8d77", "is_correct": true}, {"label": "C", "text": "\\u4e00\\u4e2a\\u5927\\u5706\\u5708\\u91cc\\u5957\\u7740\\u4e00\\u4e2a\\u5c0f\\u5706\\u5708", "is_correct": false}, {"label": "D", "text": "\\u4e24\\u4e2a\\u5706\\u5708\\u5b8c\\u5168\\u91cd\\u5408", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206"	["\\u60f3\\u60f3\\u4e24\\u4e2a\\u96c6\\u5408\\u6709\\u5171\\u540c\\u5143\\u7d20\\u65f6\\u600e\\u4e48\\u753b"]	1	3	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u96c6\\u5408\\u4e0e\\u97e6\\u6069\\u56fe\\u3002\\u4e24\\u4e2a\\u96c6\\u5408\\u6709\\u516c\\u5171\\u90e8\\u5206\\u65f6\\uff0c\\u7528\\u4e24\\u4e2a\\u76f8\\u4ea4\\u7684\\u5706\\u8868\\u793a\\uff0c\\u91cd\\u53e0\\u90e8\\u5206\\u8868\\u793a\\u65e2\\u559c\\u6b22\\u82f9\\u679c\\u53c8\\u559c\\u6b22\\u9999\\u8549\\u7684\\u4eba\\u3002"}	2026-08-13 11:05:10.80678	2026-08-13 11:05:10.80678
55df3ed3-5d6f-45d3-b5ac-eb80bf388740	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（1）班同学参加语文兴趣小组的有15人，参加数学兴趣小组的有12人，两个小组都参加的有5人。只参加语文兴趣小组的有多少人？	[{"label": "A", "text": "10\\u4eba", "is_correct": true}, {"label": "B", "text": "7\\u4eba", "is_correct": false}, {"label": "C", "text": "15\\u4eba", "is_correct": false}, {"label": "D", "text": "22\\u4eba", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206"	["\\u4ece\\u53c2\\u52a0\\u8bed\\u6587\\u7684\\u603b\\u4eba\\u6570\\u4e2d\\u53bb\\u6389\\u91cd\\u590d\\u53c2\\u52a0\\u6570\\u5b66\\u7684\\u4eba\\u6570\\u3002"]	2	4	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u53ea\\u53c2\\u52a0\\u8bed\\u6587\\u5c0f\\u7ec4\\u7684\\u4eba\\u6570 = \\u53c2\\u52a0\\u8bed\\u6587\\u5c0f\\u7ec4\\u7684\\u603b\\u4eba\\u6570 - \\u4e24\\u4e2a\\u5c0f\\u7ec4\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570 = 15 - 5 = 10\\uff08\\u4eba\\uff09\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u4e2d\\u6c42\\u201c\\u53ea\\u53c2\\u52a0\\u67d0\\u4e00\\u90e8\\u5206\\u201d\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806781	2026-08-13 11:05:10.806782
d5a426e5-c8c1-4af4-b47f-f1b384fcc25a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（3）班有40人，每人至少参加一项兴趣小组。参加绘画组的有25人，参加书法组的有20人。两个组都参加的有多少人？	[{"label": "A", "text": "5\\u4eba", "is_correct": true}, {"label": "B", "text": "10\\u4eba", "is_correct": false}, {"label": "C", "text": "15\\u4eba", "is_correct": false}, {"label": "D", "text": "45\\u4eba", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206"	["\\u5148\\u60f3\\uff1a25+20\\u6bd4\\u5168\\u73ed40\\u4eba\\u591a\\u51fa\\u51e0\\u4eba\\uff1f\\u591a\\u51fa\\u7684\\u5c31\\u662f\\u91cd\\u590d\\u7684\\u4eba\\u6570\\u3002"]	2	5	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u4e2a\\u7ec4\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570 = \\u53c2\\u52a0\\u7ed8\\u753b\\u7ec4\\u7684\\u4eba\\u6570 + \\u53c2\\u52a0\\u4e66\\u6cd5\\u7ec4\\u7684\\u4eba\\u6570 - \\u5168\\u73ed\\u4eba\\u6570 = 25 + 20 - 40 = 5\\uff08\\u4eba\\uff09\\u3002\\u8003\\u67e5\\u5229\\u7528\\u4ea4\\u96c6\\u4e0e\\u5e76\\u96c6\\u5173\\u7cfb\\u9006\\u5411\\u6c42\\u91cd\\u53e0\\u90e8\\u5206\\u3002"}	2026-08-13 11:05:10.806783	2026-08-13 11:05:10.806783
0c8fff73-2185-4d6e-b2ce-67facfe9ffd6	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（2）班参加合唱队的有18人，参加舞蹈队的有14人，两个队都参加的有6人。参加合唱队和舞蹈队的一共有多少人？	[{"label": "A", "text": "32\\u4eba", "is_correct": false}, {"label": "B", "text": "26\\u4eba", "is_correct": true}, {"label": "C", "text": "24\\u4eba", "is_correct": false}, {"label": "D", "text": "38\\u4eba", "is_correct": false}]	"B"	"\\u9009B\\u5f97\\u6ee1\\u5206"	["\\u628a\\u4e24\\u90e8\\u5206\\u4eba\\u6570\\u76f8\\u52a0\\u540e\\uff0c\\u8981\\u51cf\\u53bb\\u91cd\\u590d\\u8ba1\\u7b97\\u7684\\u4eba\\u6570\\u3002"]	2	6	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u603b\\u4eba\\u6570 = \\u53c2\\u52a0\\u5408\\u5531\\u961f\\u7684\\u4eba\\u6570 + \\u53c2\\u52a0\\u821e\\u8e48\\u961f\\u7684\\u4eba\\u6570 - \\u4e24\\u4e2a\\u961f\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570 = 18 + 14 - 6 = 26\\uff08\\u4eba\\uff09\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u4e2d\\u6c42\\u5e76\\u96c6\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806784	2026-08-13 11:05:10.806785
68081271-46c2-4dde-b9f3-12932f08c922	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	下面关于集合图的说法，正确的是（ ）。	[{"label": "A", "text": "\\u4e24\\u4e2a\\u96c6\\u5408\\u76f8\\u4ea4\\u7684\\u90e8\\u5206\\u8868\\u793a\\u65e2\\u5c5e\\u4e8e\\u5de6\\u8fb9\\u53c8\\u5c5e\\u4e8e\\u53f3\\u8fb9\\u7684\\u5143\\u7d20\\u3002", "is_correct": true}, {"label": "B", "text": "\\u4e24\\u4e2a\\u96c6\\u5408\\u76f8\\u4ea4\\u7684\\u90e8\\u5206\\u8868\\u793a\\u53ea\\u5c5e\\u4e8e\\u5de6\\u8fb9\\u96c6\\u5408\\u7684\\u5143\\u7d20\\u3002", "is_correct": false}, {"label": "C", "text": "\\u4e24\\u4e2a\\u96c6\\u5408\\u76f8\\u4ea4\\u7684\\u90e8\\u5206\\u8868\\u793a\\u53ea\\u5c5e\\u4e8e\\u53f3\\u8fb9\\u96c6\\u5408\\u7684\\u5143\\u7d20\\u3002", "is_correct": false}, {"label": "D", "text": "\\u4e24\\u4e2a\\u96c6\\u5408\\u76f8\\u4ea4\\u7684\\u90e8\\u5206\\u8868\\u793a\\u4e24\\u4e2a\\u96c6\\u5408\\u4e2d\\u6240\\u6709\\u7684\\u5143\\u7d20\\u3002", "is_correct": false}]	"A"	"\\u9009A\\u5f97\\u6ee1\\u5206"	["\\u56de\\u5fc6\\u97e6\\u6069\\u56fe\\u4e2d\\u4e24\\u4e2a\\u5708\\u91cd\\u53e0\\u7684\\u90e8\\u5206\\u8868\\u793a\\u4ec0\\u4e48\\u3002"]	2	7	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u97e6\\u6069\\u56fe\\u4e2d\\u4e24\\u4e2a\\u96c6\\u5408\\u91cd\\u53e0\\uff08\\u76f8\\u4ea4\\uff09\\u7684\\u90e8\\u5206\\u8868\\u793a\\u540c\\u65f6\\u5c5e\\u4e8e\\u4e24\\u4e2a\\u96c6\\u5408\\u7684\\u5143\\u7d20\\uff0c\\u5373\\u4ea4\\u96c6\\u3002\\u8003\\u67e5\\u5bf9\\u97e6\\u6069\\u56fe\\u4e2d\\u4ea4\\u96c6\\u542b\\u4e49\\u7684\\u7406\\u89e3\\u3002"}	2026-08-13 11:05:10.806786	2026-08-13 11:05:10.806786
bc457bb6-6e84-4d2d-b369-2c1fd9f56f52	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（2）班参加跑步比赛的有16人，参加跳远比赛的有12人，两项都参加的有5人。下面哪个算式能求出“只参加跑步比赛的人数”？	[{"label": "A", "text": "16\\uff0d5", "is_correct": true}, {"label": "B", "text": "16\\uff0b12\\uff0d5", "is_correct": false}, {"label": "C", "text": "12\\uff0d5", "is_correct": false}, {"label": "D", "text": "16\\uff0b12\\uff0b5", "is_correct": false}]	"A"	"\\u5ba2\\u89c2\\u9898\\uff0c\\u9009A\\u5f97\\u6ee1\\u5206\\u3002"	["\\u201c\\u53ea\\u53c2\\u52a0\\u8dd1\\u6b65\\u201d\\u8981\\u6392\\u9664\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u3002"]	3	8	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u53ea\\u53c2\\u52a0\\u8dd1\\u6b65\\u7684\\u4eba\\u6570 = \\u53c2\\u52a0\\u8dd1\\u6b65\\u7684\\u603b\\u4eba\\u657016 - \\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u76845\\u4eba\\uff0c\\u537316\\uff0d5\\u3002\\u8003\\u67e5\\u4ea4\\u96c6\\u4e0e\\u5e76\\u96c6\\u53ca\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806787	2026-08-13 11:05:10.806788
6f8eadbf-b998-4823-9f08-4a644ac6adf7	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（1）班有45人，每人都至少参加了一个社团。参加绘画社的有28人，参加书法社的有22人。两个社都参加的有多少人？	[{"label": "A", "text": "5\\u4eba", "is_correct": true}, {"label": "B", "text": "6\\u4eba", "is_correct": false}, {"label": "C", "text": "7\\u4eba", "is_correct": false}, {"label": "D", "text": "8\\u4eba", "is_correct": false}]	"A"	"\\u5ba2\\u89c2\\u9898\\uff0c\\u9009A\\u5f97\\u6ee1\\u5206\\u3002"	["\\u5148\\u7b9728+22\\uff0c\\u518d\\u51cf\\u53bb\\u603b\\u4eba\\u657045\\u3002"]	3	9	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u603b\\u4eba\\u657045 = \\u53c2\\u52a0\\u7ed8\\u753b28 + \\u53c2\\u52a0\\u4e66\\u6cd522 - \\u4e24\\u4e2a\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff0c\\u6240\\u4ee5\\u4e24\\u4e2a\\u90fd\\u53c2\\u52a0 = 28+22-45=5\\u4eba\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806789	2026-08-13 11:05:10.806789
23d04f1f-e59b-41ec-8fa7-dde06bf0eae5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	mcq	三（3）班有50人，每人至少参加一项比赛。参加唱歌比赛的有30人，参加跳舞比赛的有25人。两项都参加的有多少人？	[{"label": "A", "text": "5\\u4eba", "is_correct": true}, {"label": "B", "text": "10\\u4eba", "is_correct": false}, {"label": "C", "text": "15\\u4eba", "is_correct": false}, {"label": "D", "text": "20\\u4eba", "is_correct": false}]	"A"	"\\u5ba2\\u89c2\\u9898\\uff0c\\u9009A\\u5f97\\u6ee1\\u5206\\u3002"	["\\u7528\\u201c\\u603b\\u4eba\\u6570 = \\u4e24\\u9879\\u4eba\\u6570\\u548c - \\u91cd\\u590d\\u4eba\\u6570\\u201d\\u6765\\u60f3\\u3002"]	3	10	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u603b\\u4eba\\u657050 = \\u5531\\u6b4c30 + \\u8df3\\u821e25 - \\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff0c\\u6240\\u4ee5\\u4e24\\u9879\\u90fd\\u53c2\\u52a0 = 30+25-50=5\\u4eba\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.80679	2026-08-13 11:05:10.806791
965a68cf-5e28-443e-bd74-98a9da2cb31d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（2）班参加美术组的有12人，参加音乐组的有10人，两个组都参加的有4人。参加美术组和音乐组的一共有______人。	null	"18"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u628a\\u4e24\\u7ec4\\u4eba\\u6570\\u76f8\\u52a0\\uff0c\\u518d\\u51cf\\u53bb\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\u3002"]	1	11	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u603b\\u4eba\\u6570=12+10-4=18\\uff08\\u4eba\\uff09\\uff0c\\u51cf\\u53bb\\u91cd\\u590d\\u76844\\u4eba\\u3002"}	2026-08-13 11:05:10.806791	2026-08-13 11:05:10.806792
b07f6e94-24f7-4f40-bda8-d29c03b97cd6	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（3）班参加书法组的有15人，参加绘画组的有11人，两个组都参加的有5人。参加这两个组的一共有______人。	null	"21"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u752815+11\\u518d\\u51cf\\u53bb\\u91cd\\u590d\\u76845\\u4eba\\u3002"]	1	12	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u603b\\u4eba\\u6570=15+11-5=21\\uff08\\u4eba\\uff09\\u3002"}	2026-08-13 11:05:10.806793	2026-08-13 11:05:10.806793
161d8da3-691a-4086-ba64-65a072c62599	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（1）班参加跳绳的有9人，参加踢毽的有8人，其中两项都参加的有3人。参加这两项比赛的一共有______人。	null	"14"	"\\u7b54\\u6848\\u6b63\\u786e\\u5373\\u53ef"	["\\u5148\\u7b979+8\\uff0c\\u518d\\u51cf\\u53bb\\u91cd\\u590d\\u76843\\u4eba\\u3002"]	1	13	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u53c2\\u52a0\\u8df3\\u7ef3\\u548c\\u8e22\\u6bfd\\u7684\\u603b\\u4eba\\u6570\\u4e2d\\uff0c\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u76843\\u4eba\\u88ab\\u91cd\\u590d\\u8ba1\\u7b97\\u4e86\\u4e00\\u6b21\\uff0c\\u6240\\u4ee5\\u603b\\u4eba\\u6570=9+8-3=14\\uff08\\u4eba\\uff09\\u3002"}	2026-08-13 11:05:10.806794	2026-08-13 11:05:10.806795
f7385978-4d13-4075-a8ef-404f405c81da	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（2）班同学参加兴趣小组，每人至少参加一个。参加书法组的有16人，参加绘画组的有14人，两个组都参加的有6人。三（2）班共有______人。	[]	"24"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b24\\u3002"	["\\u4e24\\u4e2a\\u7ec4\\u7684\\u4eba\\u6570\\u76f8\\u52a0\\uff0c\\u518d\\u51cf\\u53bb\\u91cd\\u590d\\u8ba1\\u7b97\\u76846\\u4eba\\u3002"]	2	14	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u603b\\u4eba\\u6570=\\u4e66\\u6cd5\\u7ec4\\u4eba\\u6570+\\u7ed8\\u753b\\u7ec4\\u4eba\\u6570-\\u4e24\\u4e2a\\u7ec4\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570=16+14-6=24\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\uff08\\u5df2\\u77e5\\u4e24\\u4e2a\\u96c6\\u5408\\u53ca\\u4ea4\\u96c6\\u6c42\\u5e76\\u96c6\\uff09\\u3002"}	2026-08-13 11:05:10.806796	2026-08-13 11:05:10.806796
1a7d58fb-b646-4280-b3c3-048297932e10	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	学校乐队有20人，其中会弹钢琴的有12人，会拉小提琴的有9人，两种都会的有3人。乐队中只会弹钢琴不会拉小提琴的有______人。	[]	"9"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b9\\u3002"	["\\u4ece\\u4f1a\\u5f39\\u94a2\\u7434\\u7684\\u4eba\\u6570\\u91cc\\u53bb\\u6389\\u4e24\\u79cd\\u90fd\\u4f1a\\u76843\\u4eba\\u3002"]	2	16	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4f1a\\u5f39\\u94a2\\u7434\\u768412\\u4eba\\u4e2d\\uff0c\\u67093\\u4eba\\u4e24\\u79cd\\u90fd\\u4f1a\\uff0c\\u6240\\u4ee5\\u53ea\\u4f1a\\u5f39\\u94a2\\u7434\\u7684\\u670912-3=9\\u4eba\\u3002\\u8003\\u67e5\\u4ea4\\u96c6\\u4e0e\\u5e76\\u96c6\\uff08\\u4ece\\u4ea4\\u96c6\\u51fa\\u53d1\\u6c42\\u53ea\\u5c5e\\u4e8e\\u4e00\\u4e2a\\u96c6\\u5408\\u7684\\u5143\\u7d20\\uff09\\u3002"}	2026-08-13 11:05:10.806798	2026-08-13 11:05:10.806799
265a556f-8a97-47c5-ba5a-8893d0ed9b7a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（3）班有40人，参加数学竞赛的有18人，参加作文竞赛的有15人，两项都没参加的有12人。两项都参加的有______人。	[]	"5"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b5\\u3002"	["\\u5148\\u7b97\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u6709\\u591a\\u5c11\\u4eba\\uff0c\\u518d\\u7b97\\u91cd\\u590d\\u7684\\u4eba\\u6570\\u3002"]	2	17	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u51fa\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u4eba\\u6570\\uff1a40-12=28\\u4eba\\uff1b\\u518d\\u6c42\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff1a18+15-28=5\\u4eba\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\uff08\\u542b\\u5e72\\u6270\\u6761\\u4ef6\\uff1a\\u4e24\\u9879\\u90fd\\u6ca1\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff09\\u3002"}	2026-08-13 11:05:10.8068	2026-08-13 11:05:10.806801
7c9ee688-d73a-462a-b3c5-e9e42fe644f4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（2）班有48人，每人至少参加一个兴趣小组。参加书法组的有26人，参加绘画组的有30人，两个组都参加的有______人。	null	"8"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b8\\u3002"	["\\u628a\\u4e24\\u4e2a\\u7ec4\\u7684\\u4eba\\u6570\\u76f8\\u52a0\\uff0c\\u591a\\u51fa\\u6765\\u7684\\u4eba\\u6570\\u5c31\\u662f\\u91cd\\u590d\\u7684\\u3002"]	3	18	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u56e0\\u4e3a\\u6bcf\\u4eba\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u4e2a\\uff0c\\u6240\\u4ee5\\u53c2\\u52a0\\u4e24\\u4e2a\\u7ec4\\u7684\\u603b\\u4eba\\u6b21\\u4e3a26+30=56\\uff0c\\u6bd4\\u5168\\u73ed\\u4eba\\u6570\\u591a\\u51fa\\u7684\\u90e8\\u5206\\u5c31\\u662f\\u4e24\\u4e2a\\u7ec4\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff1a56-48=8\\uff08\\u4eba\\uff09\\u3002\\u8003\\u67e5\\u4ea4\\u96c6\\u4e0e\\u5e76\\u96c6\\u7684\\u5173\\u7cfb\\u3002"}	2026-08-13 11:05:10.806801	2026-08-13 11:05:10.806802
cc805dcb-1dff-4dc0-9c36-a5353e2d2dfe	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（1）班有50人，参加跳绳比赛的有24人，参加踢毽比赛的有20人，两项都参加的有8人，两项都没参加的有______人。	null	"14"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b14\\u3002"	["\\u5148\\u7b97\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u6709\\u591a\\u5c11\\u4eba\\uff0c\\u518d\\u7b97\\u6ca1\\u53c2\\u52a0\\u7684\\u3002"]	3	19	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u51fa\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u4eba\\u6570\\uff1a24+20-8=36\\uff08\\u4eba\\uff09\\uff0c\\u518d\\u7528\\u5168\\u73ed\\u4eba\\u6570\\u51cf\\u53bb\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u4eba\\u6570\\uff1a50-36=14\\uff08\\u4eba\\uff09\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u53ca\\u9006\\u5411\\u601d\\u7ef4\\u3002"}	2026-08-13 11:05:10.806803	2026-08-13 11:05:10.806804
6dd065db-638a-4c63-bca0-e66de08d6aec	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	fill_blank	三（3）班有45人，参加数学竞赛的有20人，参加作文竞赛的有18人，两项都参加的有6人，两项都没参加的有______人。	null	"13"	"\\u7b54\\u6848\\u552f\\u4e00\\uff0c\\u586b13\\u3002"	["\\u5148\\u7b97\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u6709\\u591a\\u5c11\\u4eba\\uff0c\\u518d\\u7b97\\u6ca1\\u53c2\\u52a0\\u7684\\u3002"]	3	20	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u4eba\\u6570\\uff1a20+18-6=32\\uff08\\u4eba\\uff09\\uff0c\\u518d\\u7528\\u603b\\u4eba\\u6570\\u51cf\\u53bb\\u81f3\\u5c11\\u53c2\\u52a0\\u4e00\\u9879\\u7684\\u4eba\\u6570\\uff1a45-32=13\\uff08\\u4eba\\uff09\\u3002\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806804	2026-08-13 11:05:10.806805
297acbcd-9fad-41a7-9f05-f7331c71516f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（1）班每人至少参加一种兴趣小组，参加美术组的有18人，参加书法组的有14人，两个组都参加的有5人。这个班有多少人？	[]	"18 + 14 - 5 = 27\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u4e14\\u7ed3\\u679c\\u6b63\\u786e\\u5f97\\u6ee1\\u5206\\uff1b\\u5217\\u5f0f\\u6b63\\u786e\\u4f46\\u8ba1\\u7b97\\u9519\\u8bef\\u62631\\u5206\\u3002"	["\\u5148\\u52a0\\u518d\\u51cf\\uff0c\\u53bb\\u6389\\u91cd\\u590d\\u76845\\u4eba\\u3002"]	1	21	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u4e2a\\u7ec4\\u90fd\\u53c2\\u52a0\\u76845\\u4eba\\u91cd\\u590d\\uff0c\\u9700\\u8981\\u51cf\\u53bb\\uff0c\\u5f97\\u5230\\u5168\\u73ed\\u4eba\\u6570\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806806	2026-08-13 11:05:10.806807
21e7af39-37b6-47df-b1ef-fb13b94009ff	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	学校举行运动会，参加跑步比赛的有15人，参加跳远比赛的有9人，两项都参加的有3人。参加这两项比赛的一共有多少人？	[]	"15 + 9 - 3 = 21\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u4e14\\u7ed3\\u679c\\u6b63\\u786e\\u5f97\\u6ee1\\u5206\\uff1b\\u5217\\u5f0f\\u6b63\\u786e\\u4f46\\u8ba1\\u7b97\\u9519\\u8bef\\u62631\\u5206\\u3002"	["\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u53ea\\u80fd\\u7b97\\u4e00\\u6b21\\u3002"]	1	22	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u76843\\u4eba\\u88ab\\u91cd\\u590d\\u8ba1\\u7b97\\uff0c\\u6240\\u4ee5\\u4ece\\u603b\\u548c\\u4e2d\\u51cf\\u53bb3\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806808	2026-08-13 11:05:10.806808
7fb9b215-1489-43e6-b750-c65acbcd35b5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（2）班参加合唱队的有12人，参加舞蹈队的有10人，两个队都参加的有4人。参加这两个队的一共有多少人？	[]	"12 + 10 - 4 = 18\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u4e14\\u7ed3\\u679c\\u6b63\\u786e\\u5f97\\u6ee1\\u5206\\uff1b\\u5217\\u5f0f\\u6b63\\u786e\\u4f46\\u8ba1\\u7b97\\u9519\\u8bef\\u62631\\u5206\\u3002"	["\\u5148\\u7b97\\u4e24\\u4e2a\\u961f\\u7684\\u603b\\u4eba\\u6570\\uff0c\\u518d\\u51cf\\u53bb\\u91cd\\u590d\\u76844\\u4eba\\u3002"]	1	23	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u8fd9\\u662f\\u91cd\\u53e0\\u95ee\\u9898\\uff0c\\u4e24\\u4e2a\\u961f\\u90fd\\u53c2\\u52a0\\u76844\\u4eba\\u88ab\\u91cd\\u590d\\u8ba1\\u7b97\\uff0c\\u6240\\u4ee5\\u752812\\u52a010\\u518d\\u51cf\\u53bb4\\uff0c\\u5f97\\u5230\\u5b9e\\u9645\\u603b\\u4eba\\u6570\\u3002\\u5bf9\\u5e94\\u77e5\\u8bc6\\u70b9\\uff1a\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002"}	2026-08-13 11:05:10.806809	2026-08-13 11:05:10.80681
8b68800b-9952-4f15-9686-7dc85620740c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（1）班有45人，每人至少参加一项课外活动。参加绘画组的有28人，参加书法组的有22人。两个组都参加的有多少人？	null	"28+22-45=5\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f974\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\u3002"	["\\u5148\\u7b97\\u53c2\\u52a0\\u4e24\\u7ec4\\u7684\\u603b\\u4eba\\u6b21\\uff0c\\u518d\\u51cf\\u53bb\\u5168\\u73ed\\u4eba\\u6570\\u3002"]	2	24	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u5148\\u6c42\\u53c2\\u52a0\\u4e24\\u7ec4\\u7684\\u603b\\u4eba\\u6b21\\uff0828+22=50\\uff09\\uff0c\\u518d\\u51cf\\u53bb\\u5168\\u73ed\\u4eba\\u657045\\uff0c\\u5f97\\u5230\\u91cd\\u590d\\u8ba1\\u7b97\\u7684\\u4eba\\u6570\\uff0c\\u5373\\u4e24\\u4e2a\\u7ec4\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\u3002"}	2026-08-13 11:05:10.806817	2026-08-13 11:05:10.806819
54ecc8c4-e48b-4623-8329-89796315444f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（3）班有36人，每人至少参加一项比赛。参加跳绳比赛的有20人，参加踢毽比赛的有18人，两项都参加的有多少人？	null	"20+18-36=2\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f974\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\u3002"	["\\u7528\\u53c2\\u52a0\\u6bd4\\u8d5b\\u7684\\u603b\\u4eba\\u6b21\\u51cf\\u53bb\\u5168\\u73ed\\u4eba\\u6570\\u3002"]	2	25	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u53c2\\u52a0\\u4e24\\u9879\\u6bd4\\u8d5b\\u7684\\u603b\\u4eba\\u6b21\\u4e3a20+18=38\\uff0c\\u51cf\\u53bb\\u73ed\\u7ea7\\u603b\\u4eba\\u657036\\uff0c\\u5f97\\u5230\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\u3002"}	2026-08-13 11:05:10.80682	2026-08-13 11:05:10.806821
32a1c885-6414-42f4-bf48-ae44ec8e9d43	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	学校乐队有24人，其中会弹钢琴的有15人，会拉小提琴的有12人，每人至少会一种乐器。两种乐器都会的有多少人？	null	"15+12-24=3\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f974\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\u3002"	["\\u5148\\u6c42\\u603b\\u4eba\\u6b21\\uff0c\\u518d\\u51cf\\u53bb\\u603b\\u4eba\\u6570\\u3002"]	2	26	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u4f1a\\u5f39\\u94a2\\u7434\\u548c\\u4f1a\\u62c9\\u5c0f\\u63d0\\u7434\\u7684\\u603b\\u4eba\\u6b21\\u4e3a15+12=27\\uff0c\\u51cf\\u53bb\\u4e50\\u961f\\u603b\\u4eba\\u657024\\uff0c\\u5f97\\u5230\\u4e24\\u79cd\\u90fd\\u4f1a\\u7684\\u4eba\\u6570\\u3002"}	2026-08-13 11:05:10.806822	2026-08-13 11:05:10.806822
026f4530-2900-436e-b5a6-b02def3e1cd3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（2）班有40人，订《数学报》的有26人，订《语文报》的有18人，每人至少订一种。两种报都订的有多少人？	null	"26+18-40=4\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u5f974\\u5206\\uff0c\\u8ba1\\u7b97\\u6b63\\u786e\\u5f971\\u5206\\u3002"	["\\u7528\\u603b\\u4eba\\u6b21\\u51cf\\u53bb\\u5168\\u73ed\\u4eba\\u6570\\u3002"]	2	27	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u672c\\u9898\\u8003\\u67e5\\u91cd\\u53e0\\u95ee\\u9898\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002\\u603b\\u4eba\\u6b2126+18=44\\uff0c\\u51cf\\u53bb\\u73ed\\u7ea7\\u4eba\\u657040\\uff0c\\u5f97\\u5230\\u4e24\\u79cd\\u62a5\\u90fd\\u8ba2\\u7684\\u4eba\\u6570\\u3002"}	2026-08-13 11:05:10.806823	2026-08-13 11:05:10.806824
0806565b-c908-44dd-85ad-ec26e2da3dc9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（6）班有50人，每人至少参加一项比赛。参加跑步比赛的有28人，参加跳远比赛的有22人，两项都参加的有8人。有多少人只参加跑步比赛？	null	"28 - 8 = 20\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u4e14\\u7ed3\\u679c\\u6b63\\u786e\\u5f97\\u6ee1\\u5206\\uff1b\\u5217\\u5f0f\\u6b63\\u786e\\u4f46\\u8ba1\\u7b97\\u9519\\u8bef\\u62631\\u5206\\u3002"	["\\u5148\\u7b97\\u51fa\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff0c\\u518d\\u7528\\u53c2\\u52a0\\u8dd1\\u6b65\\u7684\\u4eba\\u6570\\u51cf\\u53bb\\u5b83\\u3002"]	3	28	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5148\\u6c42\\u51fa\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u6570\\uff08\\u4ea4\\u96c6\\uff09\\uff0c\\u518d\\u7528\\u53c2\\u52a0\\u8dd1\\u6b65\\u7684\\u603b\\u4eba\\u6570\\u51cf\\u53bb\\u4ea4\\u96c6\\uff0c\\u5f97\\u5230\\u53ea\\u53c2\\u52a0\\u8dd1\\u6b65\\u7684\\u4eba\\u6570\\u3002"}	2026-08-13 11:05:10.806825	2026-08-13 11:05:10.806825
9be95dc4-2898-4cae-903b-f72479ea1f48	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（5）班有42人，每人至少参加一种社团。参加合唱团的有24人，参加舞蹈团的有18人，两个团都参加的有6人。这个班有多少人？	null	"24 + 18 - 6 = 36\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u4e14\\u7ed3\\u679c\\u6b63\\u786e\\u5f97\\u6ee1\\u5206\\uff1b\\u5217\\u5f0f\\u6b63\\u786e\\u4f46\\u8ba1\\u7b97\\u9519\\u8bef\\u62631\\u5206\\u3002"	["\\u628a\\u53c2\\u52a0\\u5408\\u5531\\u56e2\\u548c\\u821e\\u8e48\\u56e2\\u7684\\u4eba\\u6570\\u76f8\\u52a0\\uff0c\\u518d\\u51cf\\u53bb\\u91cd\\u590d\\u8ba1\\u7b97\\u7684\\u4eba\\u6570\\u3002"]	3	29	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5df2\\u77e5\\u4e24\\u4e2a\\u96c6\\u5408\\u53ca\\u4ea4\\u96c6\\uff0c\\u6c42\\u5e76\\u96c6\\uff08\\u5168\\u73ed\\u4eba\\u6570\\uff09\\uff0c\\u7528\\u5e76\\u96c6\\u516c\\u5f0f\\uff1a\\u5e76\\u96c6 = \\u96c6\\u5408A + \\u96c6\\u5408B - \\u4ea4\\u96c6\\u3002"}	2026-08-13 11:05:10.806826	2026-08-13 11:05:10.806827
1cec1bed-0b91-4302-b594-ce9b421a2366	c48eadf1-a564-4f86-9806-c3dfbadd04f8	118e7370-104e-4a37-8c26-8a6ab0163063	short_answer	三（4）班有48人，每人至少参加一项比赛。参加绘画比赛的有30人，参加书法比赛的有25人。两项比赛都参加的有多少人？	null	"30 + 25 - 48 = 7\\uff08\\u4eba\\uff09"	"\\u5217\\u5f0f\\u6b63\\u786e\\u4e14\\u7ed3\\u679c\\u6b63\\u786e\\u5f97\\u6ee1\\u5206\\uff1b\\u5217\\u5f0f\\u6b63\\u786e\\u4f46\\u8ba1\\u7b97\\u9519\\u8bef\\u62631\\u5206\\u3002"	["\\u5148\\u7b97\\u53c2\\u52a0\\u4e24\\u9879\\u6bd4\\u8d5b\\u7684\\u603b\\u4eba\\u6b21\\uff0c\\u518d\\u51cf\\u53bb\\u73ed\\u7ea7\\u603b\\u4eba\\u6570\\u3002"]	3	30	{"source": "deepseek", "version": "practice-v4-grounded", "explanation": "\\u5df2\\u77e5\\u603b\\u4eba\\u6570\\u548c\\u4e24\\u4e2a\\u96c6\\u5408\\u7684\\u4eba\\u6570\\uff0c\\u6c42\\u4ea4\\u96c6\\u4eba\\u6570\\uff0c\\u7528\\u5e76\\u96c6\\u516c\\u5f0f\\uff1a\\u4ea4\\u96c6 = \\u96c6\\u5408A + \\u96c6\\u5408B - \\u5e76\\u96c6\\u3002"}	2026-08-13 11:05:10.806828	2026-08-13 11:05:10.806828
\.


--
-- Data for Name: course_review_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.course_review_items (id, user_id, course_id, chapter_id, exercise_id, interval_index, consecutive_correct, consecutive_wrong, review_count, next_review_at, last_result, mastered, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: course_source_chunks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.course_source_chunks (id, course_id, chunk_index, content, source_file, char_start, char_end, created_at) FROM stdin;
93de78a6-f28b-49aa-bf40-73ff6d628932	c48eadf1-a564-4f86-9806-c3dfbadd04f8	0	# 文件：义务教育教科书___数学三年级上册.pdf 教育部审定 2022 义务教育教科书数学三年级上册民教育出版社三年级上册义务教育教科书数学 ·北 京· 人民教育出版社 课程教材研究所小学数学教材编委会义务教育教科书 数学 三年级 上册人民教育出版社 课程教材研究所小学数学教材编委会出 版 （北京市海淀区中关村南大街17 号院1 号楼 邮编：100081）网 址 http://www.pep.com.cn 重 印 ××× 出版社发 行 ××× 新华书店印 刷 ××× 印刷厂版 次 2022 年8 月第2 版印 次 年 月第 次印刷开 本 787 毫米×1092 毫米 1/16 印 张 7.5 字 数 150 千字印 数 册书 号 ISBN 978-7-107-36924-7 定 价 元 版权所有·未经许可不得采用任何方式擅自复制或使用本产品任何部分·违者必究如发现印、装质量问题，影响阅读，请与本社联系。\n电话：400-810-5788绘 图：中央美术学院小学数学教材插图绘制团队责任编辑：周小川美术编辑：房海莹 朱 颖亲爱的同学：新学期开始了，你将和聪聪一起继续探索神奇的数学世界。\n生活中处处有数学，你注意到了吗？\n计量很短的时间，需要比“分”更小的时间单位—秒把一个物品平均分成几份，可以用一种新的数—分数，来表示分 的结果在解决问题时，有时候需要精确计算，有时候用估算就可以了……\n现在就和聪聪一起继续学习数学、探索数学吧！\n编者 2022年7月编者的话一个月饼平均分成 2 份，每份是……\n多位数乘一位数倍的认识万以内的加法和减法（二） 万以内的加法和减法（一） 时、分、秒测	义务教育教科书_·_数学三年级上册.pdf	0	700	2026-08-13 11:05:10.80936
3e3ce8bd-f271-4331-9698-80229de19876	c48eadf1-a564-4f86-9806-c3dfbadd04f8	1	学吧！\n编者 2022年7月编者的话一个月饼平均分成 2 份，每份是……\n多位数乘一位数倍的认识万以内的加法和减法（二） 万以内的加法和减法（一） 时、分、秒测量目 录数学广角—集合总复习分数的初步认识长方形和正方形数字编码时、分、秒 10、9、8、7、6、 5、4、3、2、1。\n1 分钟到，115 个。\n9 秒。\n新年的钟声敲响了！\n计量很短的时间，常用秒。\n秒是比分更小的时间单位。\n钟面上最长最细的针是秒针。\n秒针走1 小格的时间是1 秒。\n观察一下，秒针走一圈，分针走多少小格。\n你发现了什么？\n1 分=（ ）秒 1 秒有多长？\n有的电子表可以显示到秒。\n这些是秒表。\n一般在体育运动中用来记录以秒为单位的时间。\n6 时55 分57 秒 1秒钟可以做哪些事情呢？\n钟表滴答一声是1 秒。\n30 秒有多长？\n分别用30 秒进行下面的活动，记录结果。\n60 秒=（ ）分 4 时=（ ）分 1 分40 秒=（ ）秒 1 分钟有多长？\n2 时=（ ）分 1 时是60 分。\n深呼吸走路写数次米从1 写到另选一项活动，做30 秒。\n像上面那样记录活动的结果。\n想一想：3 分=（ ）秒 1，2，3，…，59，60。\n2 时是（ ）个60 分。\n小明从家走到学校用了多长时间？\n分析与解答回顾与反思阅读与理解问题是什么？\n需要利用哪些信息？\n答：小明从家走到学校用了15分钟。\n20-5=15（分） 8：05 过15 分钟就是8：20。\n解答正确。\n到校离家现在才上午8：40，我还要等多久才开门呢？\n我直接计算。\n可以直接数一数，分针走了 3 个大格，是15 分钟。\n8：05 8：20 圈出合适的	义务教育教科书_·_数学三年级上册.pdf	702	1402	2026-08-13 11:05:10.809367
eed85656-d576-4e70-97aa-6c1a76d70795	c48eadf1-a564-4f86-9806-c3dfbadd04f8	2	答正确。\n到校离家现在才上午8：40，我还要等多久才开门呢？\n我直接计算。\n可以直接数一数，分针走了 3 个大格，是15 分钟。\n8：05 8：20 圈出合适的答案。\n记录自己完成下面的事情分别要用多长时间。\n估计用： 实际用： 估计用： 实际用： 读一遍这首古诗少于1 分钟多于1 分钟做一遍广播体操少于1 分钟多于1 分钟在 里填上“>”“<”或“=”。\n3 时 200 分 140 秒 2 分 1 时30 分 90 分 在教室里按绿线走照样画登 鹳 雀 楼 [ 唐] 王之涣白日依山尽，黄河入海流。\n欲穷千里目，更上一层楼。\n9 分 90 秒 1 分15 秒 65 秒 4 时 24 分 在（ ）里填上合适的时间单位。\n（1）小红每天大约睡10（ ）。\n（2）小亮系红领巾大约需要20（ ）。\n（3）爸爸做一顿饭大约需要35（ ）。\n小组中的一名同学计时，其他同学闭上眼睛，如果认为到了 30 秒，就把手举起来。\n（1）核对一下，每人估计的30 秒实际是多长时间。\n（2）比一比，看谁估计得最准。\n请这名同学说说自己是怎么估计的。\n（3）如果估得不准，你打算怎样调整自己估计的方式？\n做下面的事情，大约要用多长时间？\n（1）打开一盏电灯用 。\n（2）唱一首歌用 。\n（3）刷牙用 。\n跑50 米运动前，1 分钟心跳约（ ）下， 呼吸约（ ）次。\n运动后，1 分钟心跳约（ ）下， 呼吸约（ ）次。\n运动后，1 分钟心跳约（ ）下， 呼吸约（ ）次。\n跳80 下运动前，1 分钟心跳约（ ）下， 呼吸约（ ）次。\n（20 分） （ ） （ ） （ ） 11：20 ： ： ： ： ： 蓝天小学作息	义务教育教科书_·_数学三年级上册.pdf	1404	2104	2026-08-13 11:05:10.809369
594b1f57-de56-4db4-be4e-791a4b901ce4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	3	吸约（ ）次。\n跳80 下运动前，1 分钟心跳约（ ）下， 呼吸约（ ）次。\n（20 分） （ ） （ ） （ ） 11：20 ： ： ： ： ： 蓝天小学作息时间表（上午） 8 ：20—8 ：40第一节课8 ：40—9 ：20 早操 9 ：30—10 ：10第二节课10 ：10—10 ：15 眼保健操 10 ：25—11 ：05第三节课第四节课某市1 号线地铁运行全程需要35 分钟。\n9：15 从始发站发出的列车，什么时候能到达终点站？\n连一连。\n（1）上午第一节课是多长时间？\n（2）上午10：02 同学们正在做什么？\n（3）如果你从家到学校要走10 分 钟，你最晚什么时候从家里出发才能不迟到？\n说说你的理由。\n我跑得最慢。\n我跑得最快。\n本单元结束了， 你有什么收获？\n成长小档案我的收获是： 1 分钟能做好多事情呢！\n（4）你能发现上课时间的规律吗？\n请你填出上午第四节课的上课时间。\n万以内的加法和减法（一） 我们要去参观植物园啦！\n（1）一年级一共需要多少个座位？\n你是怎样口算的？\n和同学交流一下。\n（2）二年级一共需要多少个座位？\n想一想：还可以怎样算？\n39+44=83 40 4\n35+34=69 30 4\n35+34=69\n35+34= 39+44= 请你利用上页主题图中的信息完成下面的题目，并说说是怎样计算的。\n（1）三年级一共需要多少个座位？\n（2）四年级一共需要多少个座位？\n（3）你还能提出其他数学问题并解答吗？\n先算30+30=60， 再算5+4=9……\n先算35+30=65， 再算65+4……\n先算39+40=79，再算79+4……\n你还能提出其他数学问题	义务教育教科书_·_数学三年级上册.pdf	2106	2806	2026-08-13 11:05:10.809371
e3723f8b-b360-4a49-8268-fffab965a9f9	c48eadf1-a564-4f86-9806-c3dfbadd04f8	4	并解答吗？\n先算30+30=60， 再算5+4=9……\n先算35+30=65， 再算65+4……\n先算39+40=79，再算79+4……\n你还能提出其他数学问题并解答吗？\n（1）折扇比水杯贵多少元？\n想：先算45 - 30=15， 再算15 - 4。\n45-34=\n（2）书签比折扇便宜多少元？\n想：先算45 - = ， 再算 。\n45-28= 你是怎样想的？\n把你的想法和同学说一说。\n45-34=11 30 4 45 元 34 元 8 元 28 元\n54+28= 76+23= 48+29= 14+73= 74+16= 64+22= 33+45= 14+37= 口算。\n我买……\n我买一个和一个 ， 一共_____ 元。\n+16= 34+ = 两个小组回收矿泉水瓶的情况见右表。\n这两个小组一共回收了多少个矿泉水瓶？\n小组一组二组个数 +12 - 28 +33 - 42练习二37 元 25 元 58 元 72 元\n（1）上衣比裤子贵多少元？\n（2）上衣和裤子一共多少元？\n（1）上半场二队领先多少分？\n（2）下半场二队得了多少分？\n上半场比赛结束了。\n全场比赛结束了。\n57-36=21\n57+36=93 一辆公交车从车站出发时，车内有乘客42 人。\n到下一站时， 下去5 人，上来18 人，这时车内有乘客多少人？\n照样子算一算。\n三年级共有96 人，每人都参加了周三下午的一项社团活动。\n参加科技类的有33 人，参加文艺类的有27 人。\n参加其他社团活动的有多少人？\n一队二队二队一队 38 元 46 元 植物园里的一个纪念品商店，上午卖出380 个钥匙扣，下午卖出550 个钥匙扣。\n（1）	义务教育教科书_·_数学三年级上册.pdf	2808	3508	2026-08-13 11:05:10.809373
9449651b-310a-4099-8ba4-2cb1657833c6	c48eadf1-a564-4f86-9806-c3dfbadd04f8	5	人。\n参加其他社团活动的有多少人？\n一队二队二队一队 38 元 46 元 植物园里的一个纪念品商店，上午卖出380 个钥匙扣，下午卖出550 个钥匙扣。\n（1）上午和下午一共卖出多少个钥匙扣？\n个十百 + 380+550= 二 年 级 卫 生 评 比\n（2）下午比上午多卖出多少个钥匙扣？\n个十百 550- 380= 410+250 为什么百位上要用4 减3 ？\n38+55=93\n380+550=930\n55-38=17\n550-380=170 我是列竖式计算的。\n我是列竖式计算的。\n为什么得数的百位上不是8 ？\n列竖式计算。\n两所初中分别有196 名和226 名学生，这两所初中的学生同时去这家影院看电影，坐得下吗？\n科技馆的影院有445 个座位，六个年级的学生同时看电影坐得下吗？\n一到三年级来了223人， 四到六年级来了234人。\n阅读与理解分析与解答回顾与反思问题是什么？\n需要利用哪些信息？\n答：六个年级的学生同时看电影坐不下。\n223>220，234>230， 220+230=450， 223+234 一定大于450， 450 大于445，坐不下。\n判断能不能坐得下，估一估就行。\n223>200，234>200， 223+234 一定大于400， 但还是不能确定是否大于445。\n把223 看成220， 把234 看成230。\n我的估算合理吗？\n一年级有150 名学生，二年级有170 名学生。\n两个年级的学生一起接种疫苗，一共需要多少个一次性注射器？\n张阿姨家去年收了780 千克苹果，今年收了850 千克苹果。\n今年比去年多收了多少千克苹果？\n+ + + + 按要求把下面的数	义务教育教科书_·_数学三年级上册.pdf	3510	4210	2026-08-13 11:05:10.809376
d7c040c4-63c1-4c31-b772-4fe39a3e15ff	c48eadf1-a564-4f86-9806-c3dfbadd04f8	6	苗，一共需要多少个一次性注射器？\n张阿姨家去年收了780 千克苹果，今年收了850 千克苹果。\n今年比去年多收了多少千克苹果？\n+ + + + 按要求把下面的数填在相应的圈中。\n（1）203 195 123 285 308 215 114 接近100 接近200 接近300\n（2）452 441 447 459 436 458 463 接近440 接近450 接近460练习三北京到郑州，飞机票价700 元，高铁票价309 元。\n从北京到郑州，坐高铁比坐飞机大约便宜多少钱？\n博物馆三天的进馆参观人数见右表。\n这三天一共有多少人进馆参观？\n比500 大比400 小连一连。\n（1）小军说今天卖出的雪糕不到600 根，他说的对吗？\n（2）你还能提出其他数学问题并解答吗？\n电影院的1 号放映厅有336 个座位，2 号放映厅有142 个座位。\n1 号放映厅大约比2号放映厅多多少个座位？\n402 根 219 根下午卖出上午卖出 528 瓶 184 瓶原有卖出妈妈想买右面的两件商品， 400 元够吗？\n187 元 245 元 一本书有237 页，小丽读了143 页。\n大约还有多少页没读？\n某工程队计划维修道路840 米，上午维修了350 米，下午维修了240 米。\n还剩多少米道路没有维修？\n计算两位数加、减两位数和几百几十加、减几百几十时要注意什么？\n它们之间有什么联系？\n52+35= 86-34= 47+33= 36+20= 23+69= 62-18= 70-26= 65-15= 口算。\n840-560 750-540 440-150 600-240 650+340 370+480 390+	义务教育教科书_·_数学三年级上册.pdf	4212	4912	2026-08-13 11:05:10.809378
be7d7785-2cae-42ad-a569-a7aa55a40d0a	c48eadf1-a564-4f86-9806-c3dfbadd04f8	7	9= 62-18= 70-26= 65-15= 口算。\n840-560 750-540 440-150 600-240 650+340 370+480 390+250 520+300 计算下面各题。\n（1）广州塔比中央广播电视塔大约高几百米？\n（2）你还能提出其他数学问题并解答吗？\n中央广播电视塔高405 米东方明珠广播电视塔高468 米广州塔高600 米 650 减340，其实就是65 个十减34 个十。\n相同数位上的数才能相加减。\n340-180=160\n340+180=520 自己想一些几百几十的数，照样子做做看。\n小玲做一道加法题，把一个加数26 错看成了62，得到的结果是84。\n这道加法题的正确结果是多少？\n邮局、电影院和超市在笔直的创业大路的同一侧，邮局距超市 280 米，电影院距超市350 米。\n邮局距电影院多少米？\n本单元结束了， 你有什么收获？\n成长小档案我会利用两位数加、 减两位数的方法来计算几百几十加、 减几百几十。\n我的收获是：练习四有几种可能？\n数学书的厚度不到 1 厘米，怎么办？\n量出的宽是……\n量出的长是……\n量比较短的物体的长度或者要求量得比较精确时，可以用毫米（mm）作单位。\n毫米、分米的认识估一估数学书的长、宽和厚各是多少厘米。\n厚大约是……\n宽大约是……\n同学们估得准确吗？\n用尺子量量看！\n1cm 测量数学书的长大约是……\n1 厘米里的每一个小格的长度是1 毫米。\n数一数，1厘米里有多少毫米。\n1 厘米=10 毫米先用手势表示出1 毫米的长度，再说一说哪些物品的长度大约是1 毫米。\n说一说，生活中测量哪些物品一般用毫米作单位。\n填一填。\n量	义务教育教科书_·_数学三年级上册.pdf	4914	5614	2026-08-13 11:05:10.80938
25e4ebc6-749e-4636-81c7-e805db0e1aac	c48eadf1-a564-4f86-9806-c3dfbadd04f8	8	多少毫米。\n1 厘米=10 毫米先用手势表示出1 毫米的长度，再说一说哪些物品的长度大约是1 毫米。\n说一说，生活中测量哪些物品一般用毫米作单位。\n填一填。\n量一量。\n____ 厘米____ 毫米 ____ 厘米____ 毫米 ____ 毫米 ____ 毫米 ____ 毫米身份证大约厚1 毫米。\n量物体的长度有时也用分米（dm）作单位。\n在直尺上，指出10 厘米的长度。\n10 厘米是1 分米。\n1 分米=10 厘米想一想：1\n米等于多少分米？\n1 米=10 分米 3 厘米=（ ）毫米 70 厘米=（ ）分米想：1 厘米是10 毫米， 3 厘米是（ ）个10 毫米。\n想：10 厘米是1 分米， 70 厘米里面有（ ）个10 厘米。\n8 分米=（ ）厘米 5 米=（ ）分米 60 毫米=（ ）厘米用手势表示出1 分米的长度。\n3 厘米 1 分米 70 厘米先判断下面哪个图形是正方形，再量一量，看你判断得是否正确。\n要测量的量估计测量粉笔的长厘米厘米毫米文具盒的宽厘米厘米毫米练习五量出每条边的长度（以毫米作单位）。\n在（ ）里填上合适的长度单位。\n90 厘米=（ ）分米 100 毫米=（ ）分米 2 米=（ ）厘米 6 分米=（ ）厘米先估计，再测量。\n高1（ ） 粗7（ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） 长16（ ）有一些大小相同的铁环连在一起，拉紧后如下图。\n这3 个铁环连在一起有多长？\n按要求画线段。\n（1）画一条长5 厘米8 毫米的线段。\n（2）画一条长1 分米的线段。\n在（ ）里填上合适的单位或数。\n5 分米 5 毫	义务教育教科书_·_数学三年级上册.pdf	5616	6316	2026-08-13 11:05:10.809382
7d6db188-d26b-4fcc-b183-9fca9d7bc9c6	c48eadf1-a564-4f86-9806-c3dfbadd04f8	9	个铁环连在一起有多长？\n按要求画线段。\n（1）画一条长5 厘米8 毫米的线段。\n（2）画一条长1 分米的线段。\n在（ ）里填上合适的单位或数。\n5 分米 5 毫米 8 毫米 2 厘米 6 厘米 60 毫米 1 米 7 分米 9 毫米 3 分米 4 分米 4 米在 里填上“>”“<”或“=”。\n把一根长2 米的木料，锯成同样长的4 根做凳子腿。\n这个凳子的高大约是多少？\n一根长4 分米的绳子，对折后再对折，每段绳子有多长？\n身长6（ ） 4 厘米 5 毫米一步长5（ ） 厚（ ）毫米运动场的跑道，通常1 圈是400 米，2 圈半是1000 米。\n1000 米用较大的单位表示是1 千米。\n计量比较长的路程，通常用千米（km）作单位。\n1 千米=1000 米到操场上量出100米的距离，走一走，看看有多远。\n几个这样的长度是 1千米？\n和老师一起到校外走1 千米的路程，体验1 千米有多长。\n“千米”也叫“公里”。\n千米的认识 10 个100 米就是1 千米。\n5000 米=（ ）千米想：1 千米是1000 米，3 千米是（ ）个1000 米。\n想：1000 米是1 千米，5000 米里面有（ ）个1000 米。\n你是怎样估计的？\n3 千米=（ ）米 2000 米 （ ）米 1 千米 （ ）千米 （ ）千米估一估从你家到学校大约有多远。\n我坐3站公共汽车， 每站约500 米，大约1500米。\n100米我大约要走200步， 从家到学校我走了600 步， 大约300 米。\n走100 米我大约要用2 分钟，从家到学校我大约要走10 分钟，约500 米。\n（ ）米估计教室的长、宽各是多少。\n估计	义务教育教科书_·_数学三年级上册.pdf	6318	7018	2026-08-13 11:05:10.809384
e95a29c7-1eaf-443a-a720-1d785caa58f3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	10	校我走了600 步， 大约300 米。\n走100 米我大约要用2 分钟，从家到学校我大约要走10 分钟，约500 米。\n（ ）米估计教室的长、宽各是多少。\n估计一下，从你家到附近的商店大约有多远。\n（1）马拉松长跑比赛全程约42（ ）。\n（2）语文书厚约6（ ）。\n（3）过街天桥长约30（ ）。\n15 秒 15 分 1 小时在（ ）里填上合适的长度单位。\n（1）一根黄瓜长20（ ）。\n（2）小丽立定跳远跳了15（ ）。\n8 千米=（ ）米 700 米+300 米=（ ）千米 6000 米=（ ）千米 3 千米-1 千米=（ ）米练习六在（ ）里填上合适的长度单位。\n用下面的出行方式行1千米需要多长时间？\n圈出合适的答案。\n一个游泳池长50 米，如果游1 千米， 要游多少个来回？\n选一段距离，估计一下它有多长。\n1 秒 1 小时 1 分 4 秒 1 小时 4 分 往返一次就是一个来回。\n跑道一圈长400 米。\n小明跑了5 圈，他一共跑了几千米？\n了解下面这些交通标志的含义。\n25 km 下一出口 300 m\n（1）一本小学生字典厚40 毫米。\n（2）一条毛巾长7 厘米。\n（3）小红家距奶奶家50 千米，她最好步行去。\n（ ） 下面的说法正确吗？\n正确的画“ ”，错误的画“× ”。\n从小军家到少年宫怎么走最近？\n要走多少米？\n把最近的路线描出来。\n300 厘米=（ ）米 90 毫米=（ ）厘米 7 分米=（ ）厘米 4 千米=（ ）米 50 分米=（ ）米 20 厘米=（ ）毫米超市社区医院 450 米 300 米少年宫 250 米 250 米小军家 300 米街心花园 460 米	义务教育教科书_·_数学三年级上册.pdf	7020	7720	2026-08-13 11:05:10.809386
76ce2e42-3971-4bdc-acff-667b29f16548	c48eadf1-a564-4f86-9806-c3dfbadd04f8	11	=（ ）米 50 分米=（ ）米 20 厘米=（ ）毫米超市社区医院 450 米 300 米少年宫 250 米 250 米小军家 300 米街心花园 460 米宾馆 150 米生活中的数学王老师每天从家步行20 分钟到学校，他每分钟大约走100 米。\n王老师的家距学校大约有多远？\n● 手指甲约10 天长1 毫米。\n● 新生儿出生时身长约50 厘米。\n● 暴雨红色预警信号：3 小时内降雨量将达100 毫米以上， 或者已达100 毫米以上且降雨可能持续。\n● 我国时速600 千米的高速磁浮试验样车成功试跑。\n明天要去植物园看花展。\n周末表姐要带我们去沙湖玩。\n植物园离我们这里有3千米。\n沙湖离我们这里有30 千米。\n妈妈带小亮和妹妹坐长途汽车去看望爷爷奶奶，途中汽车要走308千米。\n他们上午8时出发，汽车平均每小时行80千米， 中午12时能到达吗？\n下面的小朋友选择什么出行方式比较合适？\n了解一下，大概需要多长时间才能到达。\n到黄山大约有 1200 千米。\n“十一”假期到黄山去吧！\n计量较重的或大宗物品的质量，通常用吨（t）作单位。\n每袋粮食重100 千克，10袋重多少千克？\n这名同学的体重是25 千克，10 名这样重的同学一共重多少千克？\n40 名这样重的同学呢？\n吨的认识 40 名这样重的同学一共重1 吨！\n1 吨=1000 千克 1 1 一头非洲象重6000 千克，也就是（ ）吨。\n2 1 一辆卡车载质量5 吨，也就是（ ）千克。\n想：1 吨是1000 千克，4 吨是（ ） 个 1000 千克。\n想：1000 千克是1 吨，3000 千克里面有（ ）个1000 千克。\n4 吨	义务教育教科书_·_数学三年级上册.pdf	7722	8422	2026-08-13 11:05:10.809388
c1d2d1df-187d-4a5e-81af-51a6dfbe40d7	c48eadf1-a564-4f86-9806-c3dfbadd04f8	12	（ ）千克。\n想：1 吨是1000 千克，4 吨是（ ） 个 1000 千克。\n想：1000 千克是1 吨，3000 千克里面有（ ）个1000 千克。\n4 吨=（ ）千克 3000 千克=（ ）吨说一说日常生活中什么情况下用吨作单位。\n在（ ）里填上适当的数，使每种东西的总重恰好是1 吨。\n500 千克 （ ）头 （ ）桶 100 千克 1 吨 （ ）袋 50 千克水泥油 250 千克 （ ）只虎鲸的体重用吨作单位，可达8 吨。\n载质量8 吨载质量6吨小丽买右面的文具用了24 元， 有几种可能的购买方法？\n下面两辆车可以用来运煤。\n如果每次运煤的车都装满，怎样安排能恰好运完36 吨煤？\n答：方案②和⑤都可以恰好把煤运完。\n阅读与理解分析与解答回顾与反思检验一下，看②、⑤两种方案是不是恰好运完36 吨煤。\n怎样安排能恰好把36 吨煤运完？\n方案运煤吨数 ① ② ③ ④ ⑤ 4 次 1 次 3 次 2 次 2 次 4 次 1 次 0 次 5 次 6 次 38 吨 38 吨 40 吨 36 吨 36 吨 8 吨 6吨可以用列表的方法，把不同的方案都列出来。\n4 元 3 元 连一连。\n30 吨 80 千克 10 千克 4 吨在（ ）里填上合适的单位。\n（1）一个苹果约重220（ ）。\n（2）一头犀牛约重3（ ）。\n（3）一辆出租车每天大约行驶300（ ）。\n7 吨=（ ）千克 9000 千克=（ ）吨 1600 千克-600 千克=（ ）吨 1 吨-400 千克=（ ）千克用两辆载质量2 吨的货车运下面这些货物，怎样装车能一次运走？\n（1）了解一下，你家最近6个月每月用多少吨水。\n（	义务教育教科书_·_数学三年级上册.pdf	8424	9124	2026-08-13 11:05:10.80939
9ba0df13-73bc-4db5-b667-6de691e76a0e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	13	千克=（ ）吨 1 吨-400 千克=（ ）千克用两辆载质量2 吨的货车运下面这些货物，怎样装车能一次运走？\n（1）了解一下，你家最近6个月每月用多少吨水。\n（2）每个月少用1 吨水，你认为能做到吗？\n和爸爸妈妈商量一下，可以采用哪些节水方法。\n货物 1 号 2 号 3 号 4 号 5 号质量/ 千克 1000 28 人去划船。\n（1） 如果每条船都坐满，可以怎样租船？\n（2）如果租一条大船50 元，租一条小船 40 元， 哪种租船方案最省钱？\n下面的说法正确吗？\n正确的画“ ”，错误的画“×”。\n（1）一个书包重5吨。\n（2）一台冰箱高15分米。\n（3）小军重30克。\n（ ） 240 千克 500 千克 340 千克 160千克哪几个可以一起过桥？\n这里有牌子。\n小船限坐4 人大船限坐6 人本单元结束了， 你有什么收获？\n成长小档案 40 名体重25千克的同学一共重1 吨。\n我的收获是： 丹顶鹤（hF） 蜥（xU）蜴（yK） 麋（mI）鹿狐狸哺乳类动物的主要特征是胎生、哺乳，体温恒定，一般身体表面长有体毛。\n如狐狸、麋鹿都属于哺乳类动物。\n万以内的加法和减法（二） 1. 加法湿地孕育了丰富多样的野生动物。\n中国湿地三种动物类群的种数类 群种 数爬行类哺（bL）乳类鸟 类相同数位对齐， 从个位加起。\n我国湿地有鸟类和爬行类动物共多少种？\n想一想：竖式应该怎样写？\n271+122= 2 7 1 1 2\n2 + 想一想：271+903，怎样计算？\n2 7 1 9 0 3 7 4 + 小组讨论：计算万以内的加法要注意什么？\n我国湿地有鸟类和哺乳类动物共多少种？\n从哪一位加起？\n百位上	义务教育教科书_·_数学三年级上册.pdf	9126	9826	2026-08-13 11:05:10.809393
c1b29434-9cc6-4afe-a4e0-c40b2b3ac45b	c48eadf1-a564-4f86-9806-c3dfbadd04f8	14	1+903，怎样计算？\n2 7 1 9 0 3 7 4 + 小组讨论：计算万以内的加法要注意什么？\n我国湿地有鸟类和哺乳类动物共多少种？\n从哪一位加起？\n百位上相加满十， 怎么办？\n271+31= 2 7 1 3\n1 + 十位上3+7=10， 怎样写？\n哪一位上的数相加满十， 就要向前一位进1。\n某湿地有野生植物445 种，野生动物298 种。\n该湿地的野生植物和野生动物共有多少种？\n你是怎样验算的？\n+ + 445+298= 可以交换445、298 的位置，再算一遍。\n做练习时要养成验算的好习惯哟！\n他算得对不对呢？\n你能验算一下吗？\n我列竖式计算。\n列竖式计算。\n919+80 545+54 476+121 93+802 281+64 365+825 719+252 65+93 + + + + 先想一想是否有进位，再计算并验算。\n+ + + + 659+306 483+321 806+574 68+527 238+91 353+726 先估一估，再计算下面各题。\n连一连。\n638+93 697+235 475+126 532+407 169+450 986+114 + + 1011 + 下面的计算正确吗？\n把错误的改正过来。\n下面哪两个数相加得1000 ？\n连一连。\n（1）买一个台灯和一个书包共需要多少钱？\n（2）你想买什么？\n需要多少钱？\n（3）和同桌互相提一个数学问题并解答。\n星期天上午，小玲要去买书、买食品，然后回家。\n小玲可以怎样走？\n走哪条路最近？\n只用数字8 组成五个数，填入下面的方框里，使等式成立。\n商品名称台灯羽毛球拍书包耳机价格/ 元 =1000 + + +	义务教育教科书_·_数学三年级上册.pdf	9828	10528	2026-08-13 11:05:10.809395
9b554e81-bfc2-4ec3-9b04-a4248f87380f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	15	回家。\n小玲可以怎样走？\n走哪条路最近？\n只用数字8 组成五个数，填入下面的方框里，使等式成立。\n商品名称台灯羽毛球拍书包耳机价格/ 元 =1000 + + + + 连一连。\n书店 440 米 75 米邮局 329 米超市 218 米 510 米 125 米小玲家 410 米街心花园光明小学各年级捐赠图书情况统计表 2. 减法年级一二三四五六图书本数 217-98= 一年级比四年级少捐多少本图书？\n9 8 2 1 7 小组讨论：计算万以内的减法要注意什么？\n十位怎样算？\n相同数位对齐， 从个位减起。\n哪一位上的数不够减，要从前一位退1……\n五年级比二年级多捐多少本图书？\n276-124= 2 7 6 1 2 4\n怎样列竖式？\n从哪一位减起？\n在“心连心”读书活动中，光明小学各年级为希望小学捐赠了一些图书。\n六年级比三年级多捐多少本图书？\n怎样验算呢？\n想一想，拨一拨，再计算。\n500-268 420-56 306-197 1000-520 百位十位个位百位十位个位百位千位十位个位 + 百位十位个位也可以用加法验算。\n可以用被减数减去差， 看是不是等于减数。\n3 0 1 1 4 5 301-145= 个位不够减，十位上是0，该怎么退1 呢？\n列竖式计算。\n844-21 353-123 406-102 278-75 354-66 480-85 133-74 261-52 问题是什么？\n需要利用哪些信息？\n请你在生活中发现并提出一些数学问题，选择合适的计算策略并解决它们。\n答： 。\n170+230+560 =400+560 =960（元） 166+225+558=949（元） + 阅	义务教育教科书_·_数学三年级上册.pdf	10530	11230	2026-08-13 11:05:10.809397
0d7e8f18-8c4e-4eff-b5b8-20e097048b1f	c48eadf1-a564-4f86-9806-c3dfbadd04f8	16	出一些数学问题，选择合适的计算策略并解决它们。\n答： 。\n170+230+560 =400+560 =960（元） 166+225+558=949（元） + 阅读与理解分析与解答回顾与反思收银员收钱要准确， 要精确计算。\n大约需要准备多少钱， 不用精确计算，取它们的近似数算一算就行。\n解决实际问题时，要认真分析具体情况，再灵活选择解决的策略。\n买这三种商品一共多少钱？\n销售清单吹风机空调扇商品名称护眼灯价格/ 元妈妈大约需要准备多少钱呢？\n643-57 差减数被减数练习九先说说十位、百位各怎样减，再计算。\n科技园内上午有游客892 人，中午有265 人离开，下午又来了 403 位游客。\n这时园内有多少位游客？\n全天来了多少位游客？\n连一连。\n加数加数和差减数被减数 610-456 705-245 305-187 900-325 594-129 计算下面各题，并验算。\n500-437 602-375 1000-599 508-229 把表格补充完整。\n980-76 256+475 806-327 538+94 选择合适的方法计算。\n每张卡片上的两个数的和是多少？\n差是多少？\n夏季，要用网在湖里围出一块水域作为垂钓区，如右图。\n需要准备多长的网？\n194 米 165 米 248 米把得数相等的算式连起来。\n737-520 208-129 900-461 352-135 528-89 405-228 259-180 556-379 水果部销售情况统计表苹果梨香蕉橘子水果种类原有／千克卖出／千克还剩／千克\n（1） 要用数字卡片摆出两个三位数，百位上的数已经摆好了。\n如果继续摆下去，摆出	义务教育教科书_·_数学三年级上册.pdf	11232	11932	2026-08-13 11:05:10.8094
2d8066c4-2c21-4673-9765-1fde8438ac83	c48eadf1-a564-4f86-9806-c3dfbadd04f8	17	79 水果部销售情况统计表苹果梨香蕉橘子水果种类原有／千克卖出／千克还剩／千克\n（1） 要用数字卡片摆出两个三位数，百位上的数已经摆好了。\n如果继续摆下去，摆出的两个三位数的和接近多少？\n差呢？\n你是怎样想的？\n（2）同桌两人像这样只摆最高位，说一说和接近多少，差接近多少。\n运几次可以把货物全部运完？\n写出你的方案（一种即可）。\n个位十位百位个位十位百位在 里填上合适的数。\n+ 4 2 4 7 156+199= 537-398= 156+200-1= 537-400+2= 观察下面两组算式，你有什么发现？\n限重450 千克 360 千克 280 千克 213 千克 165 千克 156 千克 294千克 93 千克 68 千克 394 千克 175 千克 + 413+587 229+85 671+322 160+594\n（1）哪些算式中的个位相加不需要进位？\n哪些算式中个位、十位都要进位？\n（2）计算时要注意哪些问题？\n今天准备600 张快递单够吗？\n如果不够，还差多少张快递单？\n（1）哪些算式中的十位相减不需要退位？\n哪些算式中个位、十位相减都要退位？\n（2）计算时要注意哪些问题？\n（1）计算下面各题。\n（2）圈出得数大于200 的算式。\n159+97 969-789 104+89 300-101 我的网店上午接了279 个订单， 下午接了395 个订单。\n从以上的加减法算式中各选一题进行验算，并说说你是怎样做的。\n1000 1152 + 计算下面各题，并验算。\n+ + + +练习十养鸡场要把900 个鸡蛋孵成小鸡。\n上午孵出了337 只小鸡， 下午比上午多孵出118 只。	义务教育教科书_·_数学三年级上册.pdf	11934	12633	2026-08-13 11:05:10.809402
35893847-8f94-4c74-9a7e-a1be02f37278	c48eadf1-a564-4f86-9806-c3dfbadd04f8	18	000 1152 + 计算下面各题，并验算。\n+ + + +练习十养鸡场要把900 个鸡蛋孵成小鸡。\n上午孵出了337 只小鸡， 下午比上午多孵出118 只。\n（1）下午孵出了多少只小鸡？\n（2） 这一天共孵出了多少只小鸡？\n（3） 还剩下多少个鸡蛋没有孵出小鸡？\n下面的计算正确吗？\n把错误的改正过来。\n计算下面各题。\n计算下面各题。\n（1）用500元可以买哪些商品？\n（2）选中你要买的商品，算一算要付多少钱。\n上层位置本数中层下层有一个三层书架，每层放书情况见右表。\n提出一个数学问题，并选择合适的方法解决它。\n在右面同样的图形中，填上相同的数字，使算式成立。\n+ 85 元 245 元 328 元 120 元 208 元 152 元 110 元 98 元 259 元 496 元 本单元结束了， 你有什么收获？\n成长小档案我发现万以内的加减法和百以内的加减法的计算方法是一致的。\n我的收获是： 2 根 3 个2 根我们说的根数是的3 倍。\n圈一圈， 有（ ）个2 根， 的根数是的（ ）倍。\n倍的认识的个数是 的（ ）倍， 的个数是 的（ ）倍。\n第一行摆： 第二行摆： 第一行的4 倍第二行摆（ ）个5 根，一共有（ ）根。\n教室里扫地的有4 人，擦桌椅的有12 人。\n擦桌椅的人数是扫地的几倍？\n知道了……\n要解决的问题是……\n分析与解答阅读与理解擦桌椅的： 扫地的： 12÷ 4=3 答：擦桌椅的人数是扫地的3 倍。\n回顾与反思扫地的有4 人，4 的3 倍是12， 正好是擦桌椅的人数，解答正确。\n刘奶奶家养了5 只黑山羊，25 只白山羊。\n白山羊的只数是黑山羊的几倍？\n我画了一张示意	义务教育教科书_·_数学三年级上册.pdf	12635	13335	2026-08-13 11:05:10.809404
57b46b06-cb70-4808-8a57-2f2e2082ab4c	c48eadf1-a564-4f86-9806-c3dfbadd04f8	19	思扫地的有4 人，4 的3 倍是12， 正好是擦桌椅的人数，解答正确。\n刘奶奶家养了5 只黑山羊，25 只白山羊。\n白山羊的只数是黑山羊的几倍？\n我画了一张示意图，能清楚地看出擦桌椅的人数是扫地的3 倍。\n求擦桌椅的人数是扫地的几倍，就是求12 里面有几个4，用除法计算。\n跳棋的价钱是8 元，象棋的价钱是跳棋的4 倍。\n象棋的价钱是多少元？\n32÷ 8=4 答：象棋的价钱是32 元。\n分析与解答阅读与理解回顾与反思象棋的价钱是跳棋的4 倍。\n可以画图帮助理解。\n想：要求象棋的价钱，就是求（ ）个（ ）是多少。\n（元） 8×4=32 跳棋： 8 元 ？\n元 象棋： 是跳棋的4 倍知道了……\n要解决的问题是……\n从北京乘坐高铁到济南大约需要2 小时，到广州的时间是到济南的4 倍。\n从北京乘坐高铁到广州大约需要几小时？\n（1） 桃的个数是香蕉的（ ）倍。\n苹果的个数是梨的（ ）倍。\n长跳绳的长度是短跳绳的几倍？\n长跳绳： 短跳绳：\n（2）请给第二行的涂上两种不同的颜色。\n再根据涂色结果，提出数学问题并解答。\n（1）第一行 的个数是 的几倍？\n（1）有5只蝴蝶，蜻蜓的只数是蝴蝶的4倍。\n蜻蜓有多少只？\n（2）每包饼干8元，每块巧克力的价钱是饼干的3倍。\n每块巧克力多少元？\n（3） 有3只母鸡，小鸡的只数是母鸡的5倍。\n小鸡有多少只？\n同学们一起踢毽子。\n小红踢了18个，小亮踢了3个。\n（1）小红踢的个数是小亮的几倍？\n（2）小明踢的个数是小亮的2倍。\n小明踢了几个？\n（3）你还能提出其他数学问题并解答吗？\n（1）李奶奶养了6只鹅，养的鸭的只数是鹅的7倍。\n李奶奶养了多少只鸭？\n（2）李	义务教育教科书_·_数学三年级上册.pdf	13337	14037	2026-08-13 11:05:10.809406
f1077c1f-9459-4241-b619-fcb9fae89586	c48eadf1-a564-4f86-9806-c3dfbadd04f8	20	踢的个数是小亮的2倍。\n小明踢了几个？\n（3）你还能提出其他数学问题并解答吗？\n（1）李奶奶养了6只鹅，养的鸭的只数是鹅的7倍。\n李奶奶养了多少只鸭？\n（2）李奶奶养了6只鹅，42只鸭。\n鸭的只数是鹅的几倍？\n？\n（2） 2米 1米 ？\n米 = （ ） = （ ） 根据图意列算式。\n（1）小鹿的只数是小猴的几倍？\n（2）你还能提出其他数学问题并解答吗？\n= 24 只 18 只 8 只 6 只小丽今年6岁，爸爸的年龄是她的6倍。\n（1）爸爸今年多少岁？\n（2）去年爸爸的年龄是小丽的几倍？\n有8颗黄珠子，红珠子的数量比黄珠子的6倍多6颗。\n（1）红珠子有多少颗？\n（2） 红珠子的数量不变，要使红珠子的数量是黄珠子的6倍， 需要增加几颗黄珠子？\n熊妈妈原来有多少根玉米？\n我有5 根玉米。\n把我的玉米给你3 根后，我的玉米根数是你的2 倍。\n本单元结束了， 你有什么收获？\n成长小档案我的收获是： 我知道一个数的几倍表示什么意思。\n一种细菌，每过1 分 钟，就由原来的1 个变成2个。\n经过3分钟， 这种细菌的数量是原来的几倍？\n1 分钟 1 分钟 1 分钟多位数乘一位数 1. 口算乘法你能提出用乘法解决的数学问题吗？\n项目名称价格旋转木马 8 元 激流勇进 10 元 碰碰车 12 元 过山车 20 元 口算下面各题，说说你是怎样想的。\n20× 7= 200× 7= 700× 2= 坐过山车每人20 元，3\n人需要多少钱？\n想一想：200× 3= 20× 3= 21× 4= 23× 2= 32× 3= 坐碰碰车每人12 元，3\n人需要多少钱？\n想一想：12× 4= 10× 3=30\n2 ×	义务教育教科书_·_数学三年级上册.pdf	14039	14739	2026-08-13 11:05:10.809409
b49fdd89-a75e-4ae3-bd25-7e3b49834299	c48eadf1-a564-4f86-9806-c3dfbadd04f8	21	200× 3= 20× 3= 21× 4= 23× 2= 32× 3= 坐碰碰车每人12 元，3\n人需要多少钱？\n想一想：12× 4= 10× 3=30\n2 × 3=6\n30+6=36 我是这样算的。\n一辆儿童三轮车的价钱是90 元。\n幼儿园买了4 辆，一共用了多少钱？\n口算。\n13× 2= 34× 2= 33× 2= 21× 2= 12× 2= 42× 2= 22× 3= 23× 3= 21× 3= 31× 3= 43× 2= 22× 2=\n（1） 4筒羽毛球一共多少只？\n（2）一只羽毛球3元，一筒多少钱？\n12 只 × 4 2000 用一位数乘整十、整百、整千的数，怎样计算简便？\n× 9 果蔬店运来6筐西红柿、 5筐黄瓜。\n（1）一共运来多少千克西红柿？\n（2）你还能提出其他数学问题并解答吗？\n西红柿每筐20千克， 黄瓜每筐30 千克。\n一瓶矿泉水2 元，买24瓶需要多少钱？\n雨燕每小时飞行的距离是野兔每小时奔跑距离的4 倍。\n每小时跑40 千米每小时飞（ ）千米乘数乘数积校园里共栽了21 棵槐树，栽的杨树比槐树的2 倍多5 棵。\n栽了多少棵杨树？\n小军每个月攒20 元零花钱，请填写下表。\n1 个月 2 个月 3 个月 4 个月 5 个月 6 个月 20 元 整十数乘一位数且积是240 的乘法算式，你能写出多少个？\n求积是240 的算式，可以先想哪两个数的积是24。\n四六二十四 7× 8+6 20× 3+98 2000× 4+1980 4× 6+6 70× 9-120 （406-385）× 3 计算下面各题。\n一共有多少支彩笔？\n你能说说乘的顺序吗？\n2.笔算乘法还可以列竖	义务教育教科书_·_数学三年级上册.pdf	14741	15441	2026-08-13 11:05:10.809411
200f9020-bb08-4c92-af48-fad77b5a63c5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	22	0× 4+1980 4× 6+6 70× 9-120 （406-385）× 3 计算下面各题。\n一共有多少支彩笔？\n你能说说乘的顺序吗？\n2.笔算乘法还可以列竖式计算。\n我这样算。\n我用口算。\n一套连环画16本， 王老师一共买了多少本连环画？\n16× 3= 2\n7 × 5 1 × 4 2 1 × 5 1 2 × 列竖式计算。\n我买3套。\n1 8 1 6 × 3 0 4 8 6 × 3 十位上的4是怎样得来的？\n× 4 8 1 6 × 9箱饮料一共有多少瓶？\n列竖式计算。\n小组讨论：多位数乘一位数的乘法怎样计算？\n2 4 × 20× 9=180\n30× 9=270 比20 大比30 小 24× 9 的得数在180 和270 之间。\n10 箱是240 瓶，9 箱一定比240 瓶少。\n哪一位上乘得的积满几十，就……\n从个位起，用一位数依次乘多位数的每一位。\n列竖式计算。\n（1）买2辆小汽车多少钱？\n（2）小红买2 个小熊付50 元，应找回多少钱？\n（3）你还能提出其他数学问题并解答吗？\n列竖式计算。\n12× 8 13× 7 61× 6 321× 4 14× 5 18× 3 71× 4 911 × 6 一栋楼房共有6 个单元，每单元住18 户。\n一共可住多少户？\n先估一估，再列竖式计算。\n36× 7 48× 6 59× 8 72× 4 27× 9 313× 5 499× 3 824× 5 动物园有一只东北虎重 213 千克，一头野牛的体重是东北虎的3 倍。\n这头野牛有多重？\n14 元 23 元32 元 × 9 × 6 小玲上初中了，每天骑自行车上学。\n她每分钟骑行185 米， 从家到学	义务教育教科书_·_数学三年级上册.pdf	15443	16143	2026-08-13 11:05:10.809413
b752ffec-1399-43d1-976d-34f6a28407a4	c48eadf1-a564-4f86-9806-c3dfbadd04f8	23	野牛的体重是东北虎的3 倍。\n这头野牛有多重？\n14 元 23 元32 元 × 9 × 6 小玲上初中了，每天骑自行车上学。\n她每分钟骑行185 米， 从家到学校要骑行7 分钟。\n小玲家到学校有多少米？\n× × × × 下面的计算正确吗？\n把错误的改正过来。\n一只身长5厘米的蚱（zhS）蜢（mDng） 一次跳跃的距离是它身长的25倍。\n这只蚱蜢一次能跳多远？\n你一次跳远的距离能超过这只蚱蜢吗？\n每名学生发6 个练习本。\n（1）班有32 名学生，一共要发多少个练习本？\n（1）买7 台风扇，一共多少钱？\n（2）你还能提出其他数学问题并解答吗？\n24 元 36 元 65 元 78 元 12 元 电影院有278 个座位，每天放映4 场电影。\n每天最多能有多少人看电影？\n根据发现的规律，你能不计算就说出最下面两道算式的积吗？\n99× 1=99\n99× 2=198\n99× 3=297\n99× 4=396\n99× 8= 99× 9= 观察下面各题，你能发现什么规律？\n根据下面的线段图，你能想到什么实际问题？\n说一说，再列式解答。\n？\n（1） ？\n（2）甲： 乙： 400 名学生乘7 辆汽车去郊游。\n前6 辆车各坐57 名学生，第 7辆车要坐多少名学生？\n学校的乐队有女生18 人，男生17 人。\n合唱队的人数是乐队的3 倍，合唱队有多少人？\n4=4\n4=0\n7=0\n0=0\n0=0\n0+0+0+0+0+0+0=0 （个） （个） 0× 7=0 （个） 7× 0=0 想一想： 0× 3= 9× 0= 0× 0= 0 和任何数相乘都得0。\n在 里填上适当的运算符号。\n口算。\n7个盘子里一共有多少个桃	义务教育教科书_·_数学三年级上册.pdf	16145	16845	2026-08-13 11:05:10.809415
296287f9-d378-49a6-b44d-3978da00fe38	c48eadf1-a564-4f86-9806-c3dfbadd04f8	24	=0 （个） 7× 0=0 想一想： 0× 3= 9× 0= 0× 0= 0 和任何数相乘都得0。\n在 里填上适当的运算符号。\n口算。\n7个盘子里一共有多少个桃子？\n小红用加法算： 小明用乘法算： 运动场的看台分为8 个区，每个区有604 个座位。\n运动场一共有多少个座位？\n把乘得的积填在下面的空格里。\n604× 8= 还可以这样写： 2 8 0 8 4\n420× 6 370× 5 130× 9 260× 7学校图书室买了3 套科普丛书，每套280 元。\n一共花了多少钱？\n600× 8=4800，应该比4800 个多一些。\n你喜欢哪一种写法？\n6 0 4 × 十位上写几？\n你能很快说出下面两个算式哪个得数大吗？\n1+2+3+4+5+6+7+8+9+0 1× 2× 3× 4× 5× 6× 7× 8× 9× 0 708× 3 607× 5 309× 4 502× 3 109× 7 406× 6 列竖式计算。\n每个方阵有108 名学生，3个方阵共有多少名学生？\n505 千克 （ ）千克我的体重是你的8倍。\n一条蚕吐的丝大约长1500 米。\n6条蚕共吐丝约多少米？\n× 4 × 3 刘叔叔每小时检测230 个零件，他每天工作8 小时，一天共检测多少个零件？\n在里填上合适的数。\n981+982+983+984+985+986+987 =984× = 计算下面各题，你有什么发现？\n210× 3= 340× 2= 40× 7= 21× 3= 34× 2= 4× 7= 400× 7= 2100× 3= 3400× 2= 8032 × × × 下面的计算正确吗？\n把错误的改正过来。\n640× 2	义务教育教科书_·_数学三年级上册.pdf	16847	17546	2026-08-13 11:05:10.809417
c5416bfd-52dd-4152-8a68-ea14a268c0a1	c48eadf1-a564-4f86-9806-c3dfbadd04f8	25	3= 34× 2= 4× 7= 400× 7= 2100× 3= 3400× 2= 8032 × × × 下面的计算正确吗？\n把错误的改正过来。\n640× 2 450× 6 380× 5 460× 7 列竖式计算。\n植物园门票每人8 元。\n（1）班有29人去参观， 带250元买门票够吗？\n陈伯伯家一共摘了180 千克苹果。\n一个箱子最多能装6 千克， 32 个箱子能装下这些苹果吗？\n想一想：如果92 人参观，带700元买门票够吗？\n800 元呢？\n知道了……\n要解决的问题是……\n阅读与理解 29× 8 240（元） 接近30 约等号 ≈ 分析与解答答：带250元买门票够了。\n回顾与反思我直接算29× 8。\n30人买门票需要240 元，所以 29人买门票250 元肯定够了。\n可以估一估。\n29<30， 30× 8=240，29× 8<240……\n8元/人门票妈妈买3 个碗用了18 元。\n如果买8 个同样的碗，需要多少钱？\n答：需要48 元。\n想一想：18元可以买3 个碗，30元可以买几个同样的碗？\n小红读一本故事书，3天读了24页。\n（1）照这种速度，7天可以读多少页？\n（2）照这种速度，全书64页，几天可以读完？\n18 元 ？\n元求买8个同样的碗用多少钱，要先算什么？\n阅读与理解分析与解答回顾与反思 18÷ 3=6\n6× 8=48 （元） （元） 18÷ 3× 8 （元） =6× 8 =48 我列的是综合算式。\n我画图来表示。\n先算1个碗多少钱， 再算8个碗多少钱。\n8 个碗48 元，48÷ 8=6，一个碗6 元，3 个碗18 元。\n对了！\n6 元一个的碗，妈妈买了6 个。\n用	义务教育教科书_·_数学三年级上册.pdf	17548	18248	2026-08-13 11:05:10.80942
384eaaaa-8389-45c2-97d4-59467d53d3c8	c48eadf1-a564-4f86-9806-c3dfbadd04f8	26	表示。\n先算1个碗多少钱， 再算8个碗多少钱。\n8 个碗48 元，48÷ 8=6，一个碗6 元，3 个碗18 元。\n对了！\n6 元一个的碗，妈妈买了6 个。\n用这些钱买9 元一个的碗， 可以买几个？\n答：可以买4 个。\n小亮读一本书，每天读6页，4天可以读完。\n（1）如果每天读8页，几天可以读完？\n（2）如果他3天读完这本书，平均每天读几页？\n你是怎样解答的？\n6 个 ？\n个 6 元 9 元 阅读与理解分析与解答回顾与反思 6× 6÷ 9 （个） =36÷ 9 =4\n6× 6=36（元） 36÷ 9=4（个） 我画线段图来表示。\n我列的是综合算式。\n可以先算出总钱数， 再算……\n4 个9 元的碗和6 个6 元 的碗总钱数一样。\n对了！\n先估一估，再计算。\n76× 9 432× 2 246× 4 106× 5 305× 8 490× 4 503× 7 123× 3 129× 3 张大爷家的稻谷大约有多少千克？\n59 kg 63 kg 62 kg 60 kg 57 kg 58 kg 62 kg 58 kg 一篇文章500 字，丁叔叔平均每分钟录入78 个字，6 分钟能录完吗？\n（1）买4 个足球，需要多少钱？\n（2）买8 个篮球，500 元够吗？\n（3）买5 个排球，付了200 元，应找回多少钱？\n实验小学417 名师生乘车去参观博物馆。\n每辆车限乘49 人， 8 辆车够吗？\n限乘人数里包括司机。\n34 元 46 元 58 元 8箱蜜蜂可以酿48 千克蜂蜜。\n照这样计算，24箱蜜蜂可以酿多少千克蜂蜜？\n豆腐坊用5 千克黄豆做出20 千克豆腐。\n照这样计算，用75千克黄豆可以做出多少	义务教育教科书_·_数学三年级上册.pdf	18250	18950	2026-08-13 11:05:10.809423
ab03af6c-ea1e-4743-8ce8-4e51e006f081	c48eadf1-a564-4f86-9806-c3dfbadd04f8	27	元 8箱蜜蜂可以酿48 千克蜂蜜。\n照这样计算，24箱蜜蜂可以酿多少千克蜂蜜？\n豆腐坊用5 千克黄豆做出20 千克豆腐。\n照这样计算，用75千克黄豆可以做出多少千克豆腐？\n先估一估，再计算。\n189× 6 404× 8 82× 3 309× 6 514× 4 890× 7 720× 5 665× 9 小丽用小棒摆了8 个三角形。\n如果用这些小棒摆正方形，可以摆多少个？\n（图形的边不能重合。）买2 个文具盒要用18 元。\n照这样的价格，填写下表。\n个数总价/ 元 把电焊车间的工人师傅分成 6 组，每组6 人。\n如果每组 9 人，可以分成几组？\n计算下面各题，说一说乘的顺序。\n选择合适的方法解决下面的问题。\n（1）学校新买来200套课桌椅，每套课桌椅坐2个学生，一共可以坐多少个学生？\n（2）阳光小学每个年级都有136个学生，全校6个年级一共有多少个学生？\n（3）小军家距学校400米，他每分钟走65米。\n从家到学校7分钟能走到吗？\n7 9 × 4 2 6 × 2 0 5 × 3 8 0 × 第一个问题计算200× 2，可以口算出来。\n第二个问题计算6 个年级的学生数是136× 6，用笔算不容易出错。\n第三个问题可以用估算。\n65× 7 的结果肯定比400 大，所以能走到。\n1× 9+2=11\n12× 9+3=111\n123× 9+4=1111 × 9+ =11111 =111111 =1111111 =11111111 × 9+ × 9+ × 9+ × 9+ =111111111 你能发现什么规律？\n在里填上合适的数。\n口算。\n60× 5= 700× 6= 24× 2= 32× 3=	义务教育教科书_·_数学三年级上册.pdf	18952	19652	2026-08-13 11:05:10.809425
2cffcf26-a8c7-45b9-91a5-de9329e95145	c48eadf1-a564-4f86-9806-c3dfbadd04f8	36	示更清楚。\n我把两项比赛都参加的人连起来，就能清楚地看出有3 个重复的。\n跳绳杨明陈东刘红李芳王爱华马超丁旭赵军徐强踢毽刘红于丽周晓杨明朱小东李芳陶伟卢强把下面动物的序号填写在合适的圈里。\n会游泳的会飞的表示什么？\n（1）既荣获“语文之星”又荣获“数学之星”的有（ ）人。\n（2）上光荣榜的一共有（ ）人。\n学校举行乒乓球比赛。\nA、B 两个小组各有16 人， 每组两人一对进行比赛，负者被淘汰，胜者进入下一轮，最后两组第一名进行决赛。\n两个小组一共要进行多少场比赛？\n“语文之星”获奖名单李小红王 青陈 力赵 阳杨 柳刘 海周 丽马红艳田 宇魏东东罗晓梅申 明 “数学之星”获奖名单吕 明刘 海王 青张 芳申 明张可欣田 宇陈静蕾马红艳刘 多罗晓梅赵 东大于50 小于70 大于60 小于80 昨天进的水果品种今天进的水果品种\n（1）商店两天一共进了几种水果？\n（2）你还能提出其他数学问题并解答吗？\n在下面的圈中填上合适的数。\n（1）两个圈里都出现的数有多少个？\n请你用画图的方法表示出来。\n（2）你还能提出其他数学问题并解答吗？\n小明一家去采摘。\n爷爷、爸爸、外公、舅妈、小明、叔叔6 人采摘了西红柿，奶奶、妈妈、爷爷、小明4 人采摘了草莓，姑姑、舅舅、外婆3 人采摘了黄瓜。\n（1）采摘西红柿和黄瓜的共有几人？\n（2）采摘西红柿和草莓的共有几人？\n采摘西红柿采摘草莓采摘黄瓜同学们到动物园游玩，参观熊猫馆的有25 人，参观大象馆的有30 人，两个馆都参观的有18 人。\n参观熊猫馆的参观大象馆的都参观的\n（1）填写下图。\n三个小朋友比赛，看谁写出带“春”字的成语多。\n小亮写出了 15个，小丽	义务教育教科书_·_数学三年级上册.pdf	25269	25969	2026-08-13 11:05:10.809446
335a2a31-e56a-4b7c-8ca6-9ff3cda36949	c48eadf1-a564-4f86-9806-c3dfbadd04f8	28	+ × 9+ × 9+ × 9+ =111111111 你能发现什么规律？\n在里填上合适的数。\n口算。\n60× 5= 700× 6= 24× 2= 32× 3= 56÷ 7= 34+8= 92-6= 3000× 3= 6 分=（ ）秒 9 千米-4 千米=（ ）米 3 时15 分=（ ）分 2 吨-5 千克=（ ）千克把3 本相同的书摞起来，高度是18 毫米。\n如果把30 本这样的书摞起来，高度是多少？\n先想一想第一行的数怎样计算才能得到第二行的数，再把表填完整。\n一所希望小学收到一批捐赠的电脑。\n如果每班分3 台，正好可以分给15 个班。\n如果每班分5 台，可以分给几个班？\n本单元结束了， 你有什么收获？\n成长小档案有时候估算也能解决问题。\n我的收获是： 96× 4 905× 9 108× 6 670× 7 127× 8 604× 5 405× 0 234× 9 计算下面各题。\n数字编码你知道邮政编码和公民身份号码中的数字或字母表示的含义吗？\n邮政编码由六位数字组成： 前两位表示省（自治区、直辖市）第三位表示邮区第四位表示县（市）最后两位表示投递局（所）。\n湖北省荆门邮区沙洋县邮局五里镇支局投递局生活中还有哪些数字编码？\n你知道这些编码包含的信息吗？\n我发现公民身份号码中 20140221 是我的出生日期。\n邮局的叔叔阿姨告诉了我一些关于邮政编码的信息。\n试试看，给学校的每名学生编一个学号。\n姓名年级班级性别入学年份班级排序学号王奕飞三男 2020 202001011 丁小琪四女 2019 201903282 小学 学号登记表年级每年都要变，但入学年份是不变的。\n要包含年级和	义务教育教科书_·_数学三年级上册.pdf	19654	20354	2026-08-13 11:05:10.809428
9f17bb1e-bb39-4435-976b-3d15b5b8dcc3	c48eadf1-a564-4f86-9806-c3dfbadd04f8	29	级排序学号王奕飞三男 2020 202001011 丁小琪四女 2019 201903282 小学 学号登记表年级每年都要变，但入学年份是不变的。\n要包含年级和班级， 还要包含性别……\n要给全班同学排一下序号。\n可以用1 表示男生，2 表示女生。\n学号中要包含哪些信息呢？\n这么多信息， 怎么排序呢？\n说说身边哪些物体的表面是四边形。\n在下面的点子图上画几个不同的四边形。\n四边形有什么特点？\n把你认为是四边形的图形圈出来。\n长方形和正方形四边形有4条直的边。\n有4个角。\n在下面的方格纸上画出一个长方形和一个正方形。\n按照右面的样子，用一张长方形纸剪出一个正方形。\n说一说为什么这样剪。\n长方形和正方形有什么特点？\n正方形的4条边都相等。\n长方形的对边相等。\n长方形和正方形都有4个直角。\n边长长方形宽正方形下面的图形哪些是长方形？\n哪些是正方形？\n哪些是平行四边形？\n把序号填出来。\n信封里装的是个四边形，猜一猜可能是什么形状。\n填一填。\n5 厘米 4 厘米 6 厘米 （ ）\n（1） 四边形有4条直的边。\n（2） 四边形有4个直角。\n（3） 四边形的对边相等。\n（ ） 下面的说法正确吗？\n正确的画“ ”，错误的画“×”。\n① ② ③ ④ ⑤ ⑥ ⑦ ⑧ 长方形： 正方形： 平行四边形： （ ） （ ） （ ） （ ）练习十七\n（1） 在图中画出一个最大的正方形，这个正方形的边长是（ ）厘米。\n（2） 剩下的图形是一个长方形，长是（ ） 厘米，宽是（ ）厘米。\n（3） 在剩下的图形里再画出一个最大的正方形，这个正方形的边长是 （ ）厘米。\n用两副同样的三角尺，分别拼成一个长方形和一个正方	义务教育教科书_·_数学三年级上册.pdf	20356	21056	2026-08-13 11:05:10.80943
5632f333-302e-4c4d-b857-dcedf396d033	c48eadf1-a564-4f86-9806-c3dfbadd04f8	30	（ ） 厘米，宽是（ ）厘米。\n（3） 在剩下的图形里再画出一个最大的正方形，这个正方形的边长是 （ ）厘米。\n用两副同样的三角尺，分别拼成一个长方形和一个正方形。\n在下面的方格纸上按要求画图形。\n（1） 长3厘米、宽2厘米的长方形。\n（2） 边长为4厘米的正方形。\n下图是一个长方形。\n1 厘米 1 厘米 6 厘米 8 厘米\n，把一个正方形折成相同的两部分。\n还有其他折法吗？\n封闭图形一周的长度，是它的周长。\n你有办法知道上面这些图形的周长吗？\n先量一量，再算出下面图形的周长各是多少。\n我用尺子量……\n我用……\n周长下面各图中，哪些是封闭图形？\n描出封闭图形的边线。\n右图是一个公园的示意图。\n王奶奶绕着公园走一圈大约是多少米？\n下面每组图形的周长一样吗？\n你是怎样想的？\n（2） 量一量，填一填。\n20 米 180 米 80 米 150 米 100 米姓名头围胸围腰围厘米厘米厘米练习十八5 厘米 6 厘米 4 厘米长方形的周长： 6+4+6+4=20（厘米） 正方形的周长： 5+5+5+5=20（厘米） 长方形的周长： （6+4）× 2=20（厘米） 正方形的周长： 5× 4=20（厘米）一个长方形花坛的长是5米，宽是3米。\n这个花坛的周长是多少米？\n一块正方形桌布（如右图），要在它的四周缝上花边，花边的长是多少分米？\n长方形的周长= 正方形的周长= 20 分米计算下面长方形和正方形的周长。\n你喜欢哪种方法？\n我这样算。\n我这样算。\n阅读与理解分析与解答回顾与反思要解决的问题是什么？\n怎样拼使周长最短？\n。\n小亮拼出的图形周长最短。\n如果用36张正方形纸拼呢？\n你有什么发现？\n用	义务教育教科书_·_数学三年级上册.pdf	21058	21758	2026-08-13 11:05:10.809433
7d9cd5f5-5a20-4efd-966c-e85a1d455a16	c48eadf1-a564-4f86-9806-c3dfbadd04f8	31	我这样算。\n阅读与理解分析与解答回顾与反思要解决的问题是什么？\n怎样拼使周长最短？\n。\n小亮拼出的图形周长最短。\n如果用36张正方形纸拼呢？\n你有什么发现？\n用16张边长是1分米的正方形纸拼长方形和正方形。\n怎样拼才能使拼成的图形周长最短？\n用16张正方形纸拼图形，有不同的拼法。\n我这样拼，周长是分米。\n只有这三种拼法吗？\n小明我这样拼，周长是分米。\n小丽这样拼呢？\n先量一量，再计算周长。\n篮球场长28米，宽15米。\n篮球场的周长是多少米？\n把18 幅绘画作品贴在一起，做一个“绘画园地”。\n要在“绘画园地”的四周贴上花边。\n用一根36 厘米长的铁丝恰好围成一个正方形，这个正方形的边长是多少厘米？\n怎样设计“绘画园地”，才能使贴的花边最少？\n每幅作品都是正方形。\n边长都是2分米。\n小玲家学校一个长方形的宽是4 厘米，长是宽的3 倍。\n这个长方形的长是多少厘米？\n周长是多少厘米？\n一块长方形菜地，长6 米， 宽3 米。\n四周围上篱笆， 篱笆要多少米？\n如果一面靠墙，篱笆至少要多少米？\n下图的长方形纸片被分成了两个部分，哪个部分的周长长？\n下图中大正方形纸片的周长是 24 厘米，小正方形纸片的周长是12 厘米。\n这两个正方形纸片拼成的图形的周长是多少厘米？\n右图是从小玲家到学校的路线示意图，从小玲家到学校有几条路可以走？\n哪条路近？\n哪条路远？\n本单元结束了， 你有什么收获？\n成长小档案我的收获是： 我会计算一个图形的周长了。\n② ① 分数的初步认识 1. 分数的初步认识这个月饼我们一人一半。\n把一个圆平均分成3份，每份是它的（ ）分之（ ），写作 。\n把一张长方形纸平均分 成5 份	义务教育教科书_·_数学三年级上册.pdf	21760	22460	2026-08-13 11:05:10.809435
b938b049-243c-497f-a454-9cbdfa3ec9e5	c48eadf1-a564-4f86-9806-c3dfbadd04f8	32	② ① 分数的初步认识 1. 分数的初步认识这个月饼我们一人一半。\n把一个圆平均分成3份，每份是它的（ ）分之（ ），写作 。\n把一张长方形纸平均分 成5 份。\n指出它的五分之一， 并涂上颜色。\n像 、 、 、 这样的数，都是分数。\n分子分数线分母读作：三分之一把一个月饼平均分成 4 份，每份是它的（ ） 分之一，写作 。\n（ ） （ ） （ ） 把一个月饼平均分成2份， 每份是这个月饼的一半，也就是它的二分之一，写作 。\n几分之一比一比。\n看图写出分数，并比较每组分数的大小。\n（ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） 拿一张正方形纸折一折，表示出它的 。\n我这样折！\n你发现了什么？\n把各图中的涂色部分用分数表示出来。\n把一张正方形纸折成同样大的4 份，再把其中的一份或几份涂上颜色。\n把1 分米长的彩条平均分成10 份。\n把各图中的涂色部分用分数表示出来。\n（ ） （ ） 想：每份是它的 。\n（ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） （ ） 像 、 、 、 这样的数，也都是分数。\n3 份是它的 。\n每份是它的 ，这样的2份是2个 ，就是它的 。\n几分之几看图写出分数。\n涂一涂，比一比。\n把各图中的涂色部分用分数表示出来，再比较每组分数的大小。\n看图写出分数，再比较每组分数的大小。\n是一个图形的 。\n这个图形可能是什么形状？\n请你在方格纸上画出来。\n下面是三\n（1）班黑板报的布局。\n“作品展示”大约占黑板报的几分之一？\n“科学世界”	义务教育教科书_·_数学三年级上册.pdf	22462	23161	2026-08-13 11:05:10.809437
a6e09ad8-09f7-42bf-b145-e2581ba6d1bf	c48eadf1-a564-4f86-9806-c3dfbadd04f8	33	大小。\n是一个图形的 。\n这个图形可能是什么形状？\n请你在方格纸上画出来。\n下面是三\n（1）班黑板报的布局。\n“作品展示”大约占黑板报的几分之一？\n“科学世界”呢？\n哪一部分大？\n涂一涂。\n下面的分数能表示各图中的涂色部分吗？\n能表示的画“ ”， 不能表示的画“×”。\n（ ） （ ） （ ） （ ）练习二十作品展示科学世界历史故事名人名言用分数表示下面各图的涂色部分和没有涂色的部分。\n比一比。\n涂色部分是整个图形的几分之几？\n涂色部分： 没有涂色的部分： > > （ ） （ ） （ ） （ ） （ ） （ ） 我吃 。\n（ ） （ ） 我吃 。\n我吃 。\n（ ） （ ） （ ） （ ） 剩下 。\n（ ） （ ） 一个西瓜，哥哥吃了 ，弟弟吃了 。\n兄弟俩一共吃了这个西瓜的几分之几？\n（ ）个 （ ）个 （ ）个想：5 个 减去2 个 ，剩下3 个 ，就是 。\n+ = 想：2 个 加1 个 是3 个 ，就是 。\n= （ ）个1 （ ）个1 去掉（ ）个 。\n2. 分数的简单计算计算下面各题。\n看图计算。\n1可以看作4 个 ，就是 。\n+ （ ） （ ） = - （ ） （ ） = = （ ）个1 （ ）个1 = = + = = = + = + = = 一杯果汁，喝了 ， 杯中还有几分之几？\n一块菜地的 种白菜，剩下的种芹菜。\n种芹菜的地占整块菜地的几分之几？\n+ = = = + 1 = = + 2 = = + 1 = = + 3 = = 一张长方形纸的 涂红色， 涂黄色。\n没涂色的部分 占这张纸的几分之几？\n一块巧克力，妹妹吃了 ， 姐姐吃了 。\n两人一共吃了这块巧克力的几分之几	义务教育教科书_·_数学三年级上册.pdf	23163	23863	2026-08-13 11:05:10.80944
ff8d7bb1-ca42-404f-ad54-0c5ca6631160	c48eadf1-a564-4f86-9806-c3dfbadd04f8	34	+ 3 = = 一张长方形纸的 涂红色， 涂黄色。\n没涂色的部分 占这张纸的几分之几？\n一块巧克力，妹妹吃了 ， 姐姐吃了 。\n两人一共吃了这块巧克力的几分之几？\n？\n看图计算。\n计算下面各题。\n你知道吗？\n分数在我国很早以前就有了。\n最初分数的表示法跟现在不一样，例如， 表示成 。\n后来，印度出现了和我国相似的分数表示法， 表示成 。\n再往后，阿拉伯人发明了分数线， 分数的表示法就成为现在这样了。\n工人师傅给一个礼堂铺地砖，上午铺了 ，下午铺了 。\n共有几种填法？\n拿一张长方形的纸对折、再对折……观察并填写下表。\n你能发现什么规律？\n= 1 （ ） （ ） + = 5 （ ） （ ） 你能提出什么数学问题？\n对折次数平均分成的份数每份是这张纸的几分之一 + = = =\n（1）用分数表示涂色部分。\n有10根小棒， 取出它的 。\n（2） （ ） （ ） （ ） （ ） 6个苹果平均分成3份： 1份苹果是总数的2份苹果是总数的 。\n用分数表示各图的涂色部分。\n有9个 ，把其中的 涂上红色， 涂上蓝色。\n（ ） （ ） （ ） （ ） （ ） （ ） 3. 分数的简单应用取出了（ ）根。\n阅读与理解分析与解答回顾与反思有12 名学生，其中 是女生， 是男生。\n男女生各有多少人？\n怎样求男生的人数呢？\n12÷ 3=4 （人） 12÷ 3=4 （人） （人） 4× 2=8 答：女生有4 人，男生有8 人。\n怎样求女生的人数呢？\n知道了什么信息？\n“其中 是女生， 是男生”是什么意思呢？\n求女生人数就要把 12 平均分成3 份， 求出1份是多少。\n回顾一下解答的过程。\n求男生人数就要把 1	义务教育教科书_·_数学三年级上册.pdf	23865	24565	2026-08-13 11:05:10.809442
b44778cd-3ea8-4bfc-9565-bdd881b0629d	c48eadf1-a564-4f86-9806-c3dfbadd04f8	35	道了什么信息？\n“其中 是女生， 是男生”是什么意思呢？\n求女生人数就要把 12 平均分成3 份， 求出1份是多少。\n回顾一下解答的过程。\n求男生人数就要把 12 平均分成3 份， 求出2份是多少。\n涂色表示下面的分数。\n分一分，算一算。\n涂色部分占总数的几分之几？\n这些菠萝的 是（ ）个。\n这些草莓的 是（ ）个。\n（ ） （ ） （ ） （ ） （ ） （ ） 把8个 平均分成4份，1份是 总数的 ，有（ ）个2份是 总数的 ，有（ ）个。\n（ ） （ ） （ ） （ ）练习二十二一盘鱼有15 条。\n谁吃得多？\n在每幅图里涂上颜色，分别表示出它的 。\n我吃了 。\n我吃了 。\n一堆小棒有18根。\n拿出这堆小棒的 ，拿出了（ ）根。\n学校饲养组养了20只兔子。\n其中 是黑兔，黑兔有多少只？\n图书角有45本图书。\n其中 是故事书，故事书有多少本？\n本单元结束了， 你有什么收获？\n成长小档案我的收获是： 半个月饼可以说成 个月饼， 真有意思！\n参加这两项比赛的共有多少人？\n想一想：可以怎样列式解答？\n杨明 陈东 刘红 李芳 王爱华 马超 丁旭 赵军 徐强刘红 于丽 周晓 杨明 朱小东 李芳 陶伟 卢强踢毽的学生跳绳的学生两项都参加的学生跳绳的有9 人， 踢毽的有8 人。\n一共有17人。\n数学广角—集合下面是三\n（1）班参加跳绳、踢毽比赛的学生名单。\n可是参加这两项比赛的没有17 人呀？\n我发现有的人两项比赛都参加了。\n用图表示更清楚。\n我把两项比赛都参加的人连起来，就能清楚地看出有3 个重复的。\n跳绳杨明陈东刘红李芳王爱华马超丁旭赵军徐强踢毽刘红于丽周晓杨明朱小东李芳陶伟卢强把下面	义务教育教科书_·_数学三年级上册.pdf	24567	25267	2026-08-13 11:05:10.809444
bc022ad0-610e-469d-b10d-b4de34ca829e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	37	30 人，两个馆都参观的有18 人。\n参观熊猫馆的参观大象馆的都参观的\n（1）填写下图。\n三个小朋友比赛，看谁写出带“春”字的成语多。\n小亮写出了 15个，小丽写出了8个，小红写出了10个。\n小丽写出的8个成语小亮都写出来了，小红写出的成语中有5个小亮也写出来了。\n（1）小亮和小丽一共写出了多少个成语？\n（2）小亮和小红一共写出了多少个成语？\n本单元结束了， 你有什么收获？\n成长小档案用画图的方法解决问题容易理解。\n我的收获是：\n（2）去动物园的一共有 （ ）人。\n（3）你还能提出其他数学问题并解答吗？\n。\n学习中最有趣的事情是什么？\n进一步认识了长方形和正方形， 还会求一个图形的周长了。\n学会了乘数是一位数的乘法……\n用数数的方法可以估计出30 秒的时间，很有意思！\n1 5 9 0 × 这学期学习有什么收获？\n请你用自己的方法整理一下。\n认识了分数……\n认识了时、分、秒……\n1 时= 60 分\n1 分= 60 秒总复习成长小档案从公民身份号码中可以知道一个人的生日， 真有趣！\n你还能提出一个用加法或减法计算的问题并解答吗？\n1小时飞行约900（ ）。\n最大起飞质量约72（ ）。\n机身全长约39（ ）。\n在右图上画出飞机的起飞时间。\n1907+690= （千米） -2541= （千米）\n（1）在（ ）里填上合适的单位。\n（3）一架飞机先从北京飞到广州，再飞行690 千米到三亚， 一共飞行了多少千米？\n比从北京直接飞到三亚多飞多少千米？\n再过20 分钟，飞往成都的飞机就要起飞了。\n计算万以内的加、减法要注意什么？\n航线北京—成都北京—广州北京—三亚 北京—乌鲁木齐飞行里程/ 千米	义务教育教科书_·_数学三年级上册.pdf	25971	26671	2026-08-13 11:05:10.809448
128d3b3b-4290-4a23-83a9-b40234735186	c48eadf1-a564-4f86-9806-c3dfbadd04f8	38	多飞多少千米？\n再过20 分钟，飞往成都的飞机就要起飞了。\n计算万以内的加、减法要注意什么？\n航线北京—成都北京—广州北京—三亚 北京—乌鲁木齐飞行里程/ 千米 1542 1907 2541 2464\n（4）1架飞机可以载客180 人，3架这样的飞机可以载客多少人？\n估一估，5 架这样的飞机大约可以载客多少人。\n用两个长是6 厘米、宽是3厘米的长方形可以拼成一个长方形， 也可以拼成一个正方形。\n它们的周长分别是多少厘米？\n180× 3= （人） （时） = 在“分数墙”里你能找到哪些分数？\n把它们从小到大排列起来。\n1 里面有几个 、几个 、几个 ……\n几个 ？\n哪几个分数相加的和等于1 ？\n你还能提出其他数学问题并解答吗？\n（5）飞机从北京飞往西安大约用2 小时，飞往乌鲁木齐用的时间是飞往西安的2 倍。\n北京飞往乌鲁木齐大约用几小时？\n下面是用分数砌成的“分数墙”。\n（4） 多位数乘一位数要注意些什么？\n小明家超市学校书店 5 厘米=（ ）毫米 4 千米=（ ）米 8000 千克=（ ）吨 70 厘米=（ ）分米 3 分=（ ）秒 120 分=（ ）时这部影片放映了多长时间？\n小明家到学校有2500 米，到超市有6000 米。\n书店到超市有 4000 米。\n在（ ）里填上合适的单位。\n（1）北京到上海的高速铁路长1318（ ）。\n（2）一袋大米重5（ ）。\n（3）一个鸭蛋约重60（ ）。\n（4）一部手机大约厚1（ ）。\n（1） 学校到超市的距离是（ ）米，书店到学校的距离是 （ ）米。\n（2）小明家到书店的距离是（ ）米，合（ ）千米。\n在（ ）里填上适当的数。\n太震撼啦！	义务教育教科书_·_数学三年级上册.pdf	26673	27372	2026-08-13 11:05:10.809451
50f80d80-6231-48fc-b54a-f088e93bd852	c48eadf1-a564-4f86-9806-c3dfbadd04f8	39	（1） 学校到超市的距离是（ ）米，书店到学校的距离是 （ ）米。\n（2）小明家到书店的距离是（ ）米，合（ ）千米。\n在（ ）里填上适当的数。\n太震撼啦！\n神奇的宇宙 2 05 2 50 下午 175+62 985-423 259+148 627+86 806-714 325+464 310-207 804-546 计算下面各题，能口算的用口算。\n展览馆一天售出870 张门票，每张8 元。\n一共收入多少钱？\n（1）笔袋的价钱是三角尺的几倍？\n（2）彩笔的价钱是三角尺的9倍。\n一盒彩笔多少钱？\n（3）笔袋的价钱是钢笔的2倍。\n一支钢笔多少钱？\n（4）你还能提出哪些数学问题？\n计算下面各题。\n4 元 16 元 （ ）元 （ ）元 计算下面各题。\n（单位：厘米） 右图中小正方形的边长是10 厘米， 大正方形的周长是多少？\n小军初中毕业了，假期和爸爸妈妈去旅游。\n回来还乘坐同样票价的火车，这次旅游买火车票一共花了多少钱？\n（ ） （ ） （ ） （ ） 一张长方形纸，长30 厘米，宽21 厘米。\n从这张纸上剪下一个最大的正方形。\n正方形的周长是多少厘米？\n剩下的图形的周长是多少厘米？\n分针从“12”转到下面各个位置，所经过的区域占整个钟面的几分之几？\n用分数表示出来。\n你知道分别经过了多少分钟吗？\n每张火车票215 元。\n妈妈做16 个小蛋糕，用了4 个鸡蛋。\n（1）照这样计算，12个鸡蛋可以做多少个小蛋糕？\n（2）如果要做36个小蛋糕，需要多少个鸡蛋？\n买3 张票……\n李叔叔靠墙角用篱笆围了一块长方形地用来养鸡。\n这块地长 8 米，宽6 米，篱笆长多少米？\n兴华村前年只有16 户	义务教育教科书_·_数学三年级上册.pdf	27374	28073	2026-08-13 11:05:10.809453
7c900091-ffdd-4a62-89ca-e3b16919727e	c48eadf1-a564-4f86-9806-c3dfbadd04f8	40	36个小蛋糕，需要多少个鸡蛋？\n买3 张票……\n李叔叔靠墙角用篱笆围了一块长方形地用来养鸡。\n这块地长 8 米，宽6 米，篱笆长多少米？\n兴华村前年只有16 户使用天然气，去年使用天然气的户数是前年的4 倍，今年使用天然气的用户又比去年增加了20 户。\n今年使用天然气的一共有多少户？\n爷爷今年64 岁。\n小红的年龄是爷爷的 ，爸爸的年龄是小红的4 倍。\n小红和爸爸各是多少岁？\n货架上摆放着大、中、 小三种规格的牙膏。\n已知小盒牙膏每盒50 克，每层摆放的牙膏总质量相同。\n大盒、中盒牙膏每盒各多少克？\n小明参加猜谜活动，得到了 5 分和2 分的奖票各6 张。\n他想兑换一筒彩色铅笔，有几种付奖票的方式？\n如果兑换一盒水彩笔呢？\n+ + 在里填上合适的数。\n30 分 20 分 同学们，这学期要结束了，给自己的表现画上小红花吧！\n学习表现喜欢学习数学愿意参加数学活动上课专心听讲积极思考老师提出的问题主动举手发言发现并提出数学问题敢于把自己的想法讲给同学听愿意和同学讨论学习中的问题认真完成作业你觉得自己还应该在哪些方面更努力些？	义务教育教科书_·_数学三年级上册.pdf	28075	28541	2026-08-13 11:05:10.809456
\.


--
-- Data for Name: courses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.courses (id, owner_user_id, title, description, status, class_scope, template_version, ai_layout, source_outline, source_file_name, source_mime_type, protected_file_path, downloadable, knowledge_graph_status, created_at, updated_at, published_at) FROM stdin;
c48eadf1-a564-4f86-9806-c3dfbadd04f8	a5eb8eb4-3c9b-4ff7-b2b9-84ae6f576cf9	义务教育教科书_·_数学三年级上册	本课程依据教育部审定2022年义务教育教科书《数学三年级上册》编写，涵盖时、分、秒，万以内的加法和减法，测量，倍的认识，多位数乘一位数，长方形和正方形，分数的初步认识，数学广角—集合等内容，旨在培养学生的数感、量感、运算能力、几何直观和逻辑推理能力。	published	["1\\u73ed", "6\\u73ed", "7\\u73ed", "2\\u73ed", "3\\u73ed", "5\\u73ed", "10\\u73ed", "9\\u73ed", "4\\u73ed", "8\\u73ed"]	practice-v2	{"summary": "\\u672c\\u8bfe\\u7a0b\\u4f9d\\u636e\\u6559\\u80b2\\u90e8\\u5ba1\\u5b9a2022\\u5e74\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u300a\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u300b\\u7f16\\u5199\\uff0c\\u6db5\\u76d6\\u65f6\\u3001\\u5206\\u3001\\u79d2\\uff0c\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff0c\\u6d4b\\u91cf\\uff0c\\u500d\\u7684\\u8ba4\\u8bc6\\uff0c\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\uff0c\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\uff0c\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u7b49\\u5185\\u5bb9\\uff0c\\u65e8\\u5728\\u57f9\\u517b\\u5b66\\u751f\\u7684\\u6570\\u611f\\u3001\\u91cf\\u611f\\u3001\\u8fd0\\u7b97\\u80fd\\u529b\\u3001\\u51e0\\u4f55\\u76f4\\u89c2\\u548c\\u903b\\u8f91\\u63a8\\u7406\\u80fd\\u529b\\u3002", "target_audience": "\\u5c0f\\u5b66\\u4e09\\u5e74\\u7ea7\\u5b66\\u751f", "generation_source": "deepseek", "import_task_id": "8dc443ec05ae4ea38cc0cec358a3872e", "source_files": [{"name": "\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66_\\u00b7_\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf", "relative_path": "\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf", "size": 29858964, "status": "processed", "error": null}], "source_text": "# \\u6587\\u4ef6\\uff1a\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf\\n\\n\\u6559\\u80b2\\u90e8\\u5ba1\\u5b9a 2022 \\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u6c11\\u6559\\u80b2\\u51fa\\u7248\\u793e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66 \\u00b7\\u5317 \\u4eac\\u00b7 \\u4eba\\u6c11\\u6559\\u80b2\\u51fa\\u7248\\u793e \\u8bfe\\u7a0b\\u6559\\u6750\\u7814\\u7a76\\u6240\\u5c0f\\u5b66\\u6570\\u5b66\\u6559\\u6750\\u7f16\\u59d4\\u4f1a\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66 \\u6570\\u5b66 \\u4e09\\u5e74\\u7ea7 \\u4e0a\\u518c\\u4eba\\u6c11\\u6559\\u80b2\\u51fa\\u7248\\u793e \\u8bfe\\u7a0b\\u6559\\u6750\\u7814\\u7a76\\u6240\\u5c0f\\u5b66\\u6570\\u5b66\\u6559\\u6750\\u7f16\\u59d4\\u4f1a\\u51fa \\u7248 \\uff08\\u5317\\u4eac\\u5e02\\u6d77\\u6dc0\\u533a\\u4e2d\\u5173\\u6751\\u5357\\u5927\\u885717 \\u53f7\\u96621 \\u53f7\\u697c \\u90ae\\u7f16\\uff1a100081\\uff09\\u7f51 \\u5740 http://www.pep.com.cn \\u91cd \\u5370 \\u00d7\\u00d7\\u00d7 \\u51fa\\u7248\\u793e\\u53d1 \\u884c \\u00d7\\u00d7\\u00d7 \\u65b0\\u534e\\u4e66\\u5e97\\u5370 \\u5237 \\u00d7\\u00d7\\u00d7 \\u5370\\u5237\\u5382\\u7248 \\u6b21 2022 \\u5e748 \\u6708\\u7b2c2 \\u7248\\u5370 \\u6b21 \\u5e74 \\u6708\\u7b2c \\u6b21\\u5370\\u5237\\u5f00 \\u672c 787 \\u6beb\\u7c73\\u00d71092 \\u6beb\\u7c73 1/16 \\u5370 \\u5f20 7.5 \\u5b57 \\u6570 150 \\u5343\\u5b57\\u5370 \\u6570 \\u518c\\u4e66 \\u53f7 ISBN 978-7-107-36924-7 \\u5b9a \\u4ef7 \\u5143 \\u7248\\u6743\\u6240\\u6709\\u00b7\\u672a\\u7ecf\\u8bb8\\u53ef\\u4e0d\\u5f97\\u91c7\\u7528\\u4efb\\u4f55\\u65b9\\u5f0f\\u64c5\\u81ea\\u590d\\u5236\\u6216\\u4f7f\\u7528\\u672c\\u4ea7\\u54c1\\u4efb\\u4f55\\u90e8\\u5206\\u00b7\\u8fdd\\u8005\\u5fc5\\u7a76\\u5982\\u53d1\\u73b0\\u5370\\u3001\\u88c5\\u8d28\\u91cf\\u95ee\\u9898\\uff0c\\u5f71\\u54cd\\u9605\\u8bfb\\uff0c\\u8bf7\\u4e0e\\u672c\\u793e\\u8054\\u7cfb\\u3002\\n\\u7535\\u8bdd\\uff1a400-810-5788\\u7ed8 \\u56fe\\uff1a\\u4e2d\\u592e\\u7f8e\\u672f\\u5b66\\u9662\\u5c0f\\u5b66\\u6570\\u5b66\\u6559\\u6750\\u63d2\\u56fe\\u7ed8\\u5236\\u56e2\\u961f\\u8d23\\u4efb\\u7f16\\u8f91\\uff1a\\u5468\\u5c0f\\u5ddd\\u7f8e\\u672f\\u7f16\\u8f91\\uff1a\\u623f\\u6d77\\u83b9 \\u6731 \\u9896\\u4eb2\\u7231\\u7684\\u540c\\u5b66\\uff1a\\u65b0\\u5b66\\u671f\\u5f00\\u59cb\\u4e86\\uff0c\\u4f60\\u5c06\\u548c\\u806a\\u806a\\u4e00\\u8d77\\u7ee7\\u7eed\\u63a2\\u7d22\\u795e\\u5947\\u7684\\u6570\\u5b66\\u4e16\\u754c\\u3002\\n\\u751f\\u6d3b\\u4e2d\\u5904\\u5904\\u6709\\u6570\\u5b66\\uff0c\\u4f60\\u6ce8\\u610f\\u5230\\u4e86\\u5417\\uff1f\\n\\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u9700\\u8981\\u6bd4\\u201c\\u5206\\u201d\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u2014\\u79d2\\u628a\\u4e00\\u4e2a\\u7269\\u54c1\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u4efd\\uff0c\\u53ef\\u4ee5\\u7528\\u4e00\\u79cd\\u65b0\\u7684\\u6570\\u2014\\u5206\\u6570\\uff0c\\u6765\\u8868\\u793a\\u5206 \\u7684\\u7ed3\\u679c\\u5728\\u89e3\\u51b3\\u95ee\\u9898\\u65f6\\uff0c\\u6709\\u65f6\\u5019\\u9700\\u8981\\u7cbe\\u786e\\u8ba1\\u7b97\\uff0c\\u6709\\u65f6\\u5019\\u7528\\u4f30\\u7b97\\u5c31\\u53ef\\u4ee5\\u4e86\\u2026\\u2026\\n\\u73b0\\u5728\\u5c31\\u548c\\u806a\\u806a\\u4e00\\u8d77\\u7ee7\\u7eed\\u5b66\\u4e60\\u6570\\u5b66\\u3001\\u63a2\\u7d22\\u6570\\u5b66\\u5427\\uff01\\n\\u7f16\\u8005 2022\\u5e747\\u6708\\u7f16\\u8005\\u7684\\u8bdd\\u4e00\\u4e2a\\u6708\\u997c\\u5e73\\u5747\\u5206\\u6210 2 \\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u2026\\u2026\\n\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u500d\\u7684\\u8ba4\\u8bc6\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09 \\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09 \\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002\\n1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002\\n9 \\u79d2\\u3002\\n\\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01\\n\\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002\\n\\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002\\n\\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002\\n\\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002\\n\\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002\\n\\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f\\n1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f\\n\\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002\\n\\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002\\n\\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002\\n6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f\\n\\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002\\n30 \\u79d2\\u6709\\u591a\\u957f\\uff1f\\n\\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002\\n60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2\\n1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f\\n2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002\\n\\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002\\n\\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002\\n\\u60f3\\u4e00\\u60f3\\uff1a3 \\u5206=\\uff08 \\uff09\\u79d2 1\\uff0c2\\uff0c3\\uff0c\\u2026\\uff0c59\\uff0c60\\u3002\\n2 \\u65f6\\u662f\\uff08 \\uff09\\u4e2a60 \\u5206\\u3002\\n\\u5c0f\\u660e\\u4ece\\u5bb6\\u8d70\\u5230\\u5b66\\u6821\\u7528\\u4e86\\u591a\\u957f\\u65f6\\u95f4\\uff1f\\n\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u95ee\\u9898\\u662f\\u4ec0\\u4e48\\uff1f\\n\\u9700\\u8981\\u5229\\u7528\\u54ea\\u4e9b\\u4fe1\\u606f\\uff1f\\n\\u7b54\\uff1a\\u5c0f\\u660e\\u4ece\\u5bb6\\u8d70\\u5230\\u5b66\\u6821\\u7528\\u4e8615\\u5206\\u949f\\u3002\\n20-5=15\\uff08\\u5206\\uff09 8\\uff1a05 \\u8fc715 \\u5206\\u949f\\u5c31\\u662f8\\uff1a20\\u3002\\n\\u89e3\\u7b54\\u6b63\\u786e\\u3002\\n\\u5230\\u6821\\u79bb\\u5bb6\\u73b0\\u5728\\u624d\\u4e0a\\u53488\\uff1a40\\uff0c\\u6211\\u8fd8\\u8981\\u7b49\\u591a\\u4e45\\u624d\\u5f00\\u95e8\\u5462\\uff1f\\n\\u6211\\u76f4\\u63a5\\u8ba1\\u7b97\\u3002\\n\\u53ef\\u4ee5\\u76f4\\u63a5\\u6570\\u4e00\\u6570\\uff0c\\u5206\\u9488\\u8d70\\u4e86 3 \\u4e2a\\u5927\\u683c\\uff0c\\u662f15 \\u5206\\u949f\\u3002\\n8\\uff1a05 8\\uff1a20 \\u5708\\u51fa\\u5408\\u9002\\u7684\\u7b54\\u6848\\u3002\\n\\u8bb0\\u5f55\\u81ea\\u5df1\\u5b8c\\u6210\\u4e0b\\u9762\\u7684\\u4e8b\\u60c5\\u5206\\u522b\\u8981\\u7528\\u591a\\u957f\\u65f6\\u95f4\\u3002\\n\\u4f30\\u8ba1\\u7528\\uff1a \\u5b9e\\u9645\\u7528\\uff1a \\u4f30\\u8ba1\\u7528\\uff1a \\u5b9e\\u9645\\u7528\\uff1a \\u8bfb\\u4e00\\u904d\\u8fd9\\u9996\\u53e4\\u8bd7\\u5c11\\u4e8e1 \\u5206\\u949f\\u591a\\u4e8e1 \\u5206\\u949f\\u505a\\u4e00\\u904d\\u5e7f\\u64ad\\u4f53\\u64cd\\u5c11\\u4e8e1 \\u5206\\u949f\\u591a\\u4e8e1 \\u5206\\u949f\\u5728 \\u91cc\\u586b\\u4e0a\\u201c>\\u201d\\u201c<\\u201d\\u6216\\u201c=\\u201d\\u3002\\n3 \\u65f6 200 \\u5206 140 \\u79d2 2 \\u5206 1 \\u65f630 \\u5206 90 \\u5206 \\u5728\\u6559\\u5ba4\\u91cc\\u6309\\u7eff\\u7ebf\\u8d70\\u7167\\u6837\\u753b\\u767b \\u9e73 \\u96c0 \\u697c [ \\u5510] \\u738b\\u4e4b\\u6da3\\u767d\\u65e5\\u4f9d\\u5c71\\u5c3d\\uff0c\\u9ec4\\u6cb3\\u5165\\u6d77\\u6d41\\u3002\\n\\u6b32\\u7a77\\u5343\\u91cc\\u76ee\\uff0c\\u66f4\\u4e0a\\u4e00\\u5c42\\u697c\\u3002\\n9 \\u5206 90 \\u79d2 1 \\u520615 \\u79d2 65 \\u79d2 4 \\u65f6 24 \\u5206 \\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002\\n\\uff081\\uff09\\u5c0f\\u7ea2\\u6bcf\\u5929\\u5927\\u7ea6\\u776110\\uff08 \\uff09\\u3002\\n\\uff082\\uff09\\u5c0f\\u4eae\\u7cfb\\u7ea2\\u9886\\u5dfe\\u5927\\u7ea6\\u9700\\u898120\\uff08 \\uff09\\u3002\\n\\uff083\\uff09\\u7238\\u7238\\u505a\\u4e00\\u987f\\u996d\\u5927\\u7ea6\\u9700\\u898135\\uff08 \\uff09\\u3002\\n\\u5c0f\\u7ec4\\u4e2d\\u7684\\u4e00\\u540d\\u540c\\u5b66\\u8ba1\\u65f6\\uff0c\\u5176\\u4ed6\\u540c\\u5b66\\u95ed\\u4e0a\\u773c\\u775b\\uff0c\\u5982\\u679c\\u8ba4\\u4e3a\\u5230\\u4e86 30 \\u79d2\\uff0c\\u5c31\\u628a\\u624b\\u4e3e\\u8d77\\u6765\\u3002\\n\\uff081\\uff09\\u6838\\u5bf9\\u4e00\\u4e0b\\uff0c\\u6bcf\\u4eba\\u4f30\\u8ba1\\u768430 \\u79d2\\u5b9e\\u9645\\u662f\\u591a\\u957f\\u65f6\\u95f4\\u3002\\n\\uff082\\uff09\\u6bd4\\u4e00\\u6bd4\\uff0c\\u770b\\u8c01\\u4f30\\u8ba1\\u5f97\\u6700\\u51c6\\u3002\\n\\u8bf7\\u8fd9\\u540d\\u540c\\u5b66\\u8bf4\\u8bf4\\u81ea\\u5df1\\u662f\\u600e\\u4e48\\u4f30\\u8ba1\\u7684\\u3002\\n\\uff083\\uff09\\u5982\\u679c\\u4f30\\u5f97\\u4e0d\\u51c6\\uff0c\\u4f60\\u6253\\u7b97\\u600e\\u6837\\u8c03\\u6574\\u81ea\\u5df1\\u4f30\\u8ba1\\u7684\\u65b9\\u5f0f\\uff1f\\n\\u505a\\u4e0b\\u9762\\u7684\\u4e8b\\u60c5\\uff0c\\u5927\\u7ea6\\u8981\\u7528\\u591a\\u957f\\u65f6\\u95f4\\uff1f\\n\\uff081\\uff09\\u6253\\u5f00\\u4e00\\u76cf\\u7535\\u706f\\u7528 \\u3002\\n\\uff082\\uff09\\u5531\\u4e00\\u9996\\u6b4c\\u7528 \\u3002\\n\\uff083\\uff09\\u5237\\u7259\\u7528 \\u3002\\n\\u8dd150 \\u7c73\\u8fd0\\u52a8\\u524d\\uff0c1 \\u5206\\u949f\\u5fc3\\u8df3\\u7ea6\\uff08 \\uff09\\u4e0b\\uff0c \\u547c\\u5438\\u7ea6\\uff08 \\uff09\\u6b21\\u3002\\n\\u8fd0\\u52a8\\u540e\\uff0c1 \\u5206\\u949f\\u5fc3\\u8df3\\u7ea6\\uff08 \\uff09\\u4e0b\\uff0c \\u547c\\u5438\\u7ea6\\uff08 \\uff09\\u6b21\\u3002\\n\\u8fd0\\u52a8\\u540e\\uff0c1 \\u5206\\u949f\\u5fc3\\u8df3\\u7ea6\\uff08 \\uff09\\u4e0b\\uff0c \\u547c\\u5438\\u7ea6\\uff08 \\uff09\\u6b21\\u3002\\n\\u8df380 \\u4e0b\\u8fd0\\u52a8\\u524d\\uff0c1 \\u5206\\u949f\\u5fc3\\u8df3\\u7ea6\\uff08 \\uff09\\u4e0b\\uff0c \\u547c\\u5438\\u7ea6\\uff08 \\uff09\\u6b21\\u3002\\n\\uff0820 \\u5206\\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 11\\uff1a20 \\uff1a \\uff1a \\uff1a \\uff1a \\uff1a \\u84dd\\u5929\\u5c0f\\u5b66\\u4f5c\\u606f\\u65f6\\u95f4\\u8868\\uff08\\u4e0a\\u5348\\uff09 8 \\uff1a20\\u20148 \\uff1a40\\u7b2c\\u4e00\\u8282\\u8bfe8 \\uff1a40\\u20149 \\uff1a20 \\u65e9\\u64cd 9 \\uff1a30\\u201410 \\uff1a10\\u7b2c\\u4e8c\\u8282\\u8bfe10 \\uff1a10\\u201410 \\uff1a15 \\u773c\\u4fdd\\u5065\\u64cd 10 \\uff1a25\\u201411 \\uff1a05\\u7b2c\\u4e09\\u8282\\u8bfe\\u7b2c\\u56db\\u8282\\u8bfe\\u67d0\\u5e021 \\u53f7\\u7ebf\\u5730\\u94c1\\u8fd0\\u884c\\u5168\\u7a0b\\u9700\\u898135 \\u5206\\u949f\\u3002\\n9\\uff1a15 \\u4ece\\u59cb\\u53d1\\u7ad9\\u53d1\\u51fa\\u7684\\u5217\\u8f66\\uff0c\\u4ec0\\u4e48\\u65f6\\u5019\\u80fd\\u5230\\u8fbe\\u7ec8\\u70b9\\u7ad9\\uff1f\\n\\u8fde\\u4e00\\u8fde\\u3002\\n\\uff081\\uff09\\u4e0a\\u5348\\u7b2c\\u4e00\\u8282\\u8bfe\\u662f\\u591a\\u957f\\u65f6\\u95f4\\uff1f\\n\\uff082\\uff09\\u4e0a\\u534810\\uff1a02 \\u540c\\u5b66\\u4eec\\u6b63\\u5728\\u505a\\u4ec0\\u4e48\\uff1f\\n\\uff083\\uff09\\u5982\\u679c\\u4f60\\u4ece\\u5bb6\\u5230\\u5b66\\u6821\\u8981\\u8d7010 \\u5206 \\u949f\\uff0c\\u4f60\\u6700\\u665a\\u4ec0\\u4e48\\u65f6\\u5019\\u4ece\\u5bb6\\u91cc\\u51fa\\u53d1\\u624d\\u80fd\\u4e0d\\u8fdf\\u5230\\uff1f\\n\\u8bf4\\u8bf4\\u4f60\\u7684\\u7406\\u7531\\u3002\\n\\u6211\\u8dd1\\u5f97\\u6700\\u6162\\u3002\\n\\u6211\\u8dd1\\u5f97\\u6700\\u5feb\\u3002\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a 1 \\u5206\\u949f\\u80fd\\u505a\\u597d\\u591a\\u4e8b\\u60c5\\u5462\\uff01\\n\\uff084\\uff09\\u4f60\\u80fd\\u53d1\\u73b0\\u4e0a\\u8bfe\\u65f6\\u95f4\\u7684\\u89c4\\u5f8b\\u5417\\uff1f\\n\\u8bf7\\u4f60\\u586b\\u51fa\\u4e0a\\u5348\\u7b2c\\u56db\\u8282\\u8bfe\\u7684\\u4e0a\\u8bfe\\u65f6\\u95f4\\u3002\\n\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09 \\u6211\\u4eec\\u8981\\u53bb\\u53c2\\u89c2\\u690d\\u7269\\u56ed\\u5566\\uff01\\n\\uff081\\uff09\\u4e00\\u5e74\\u7ea7\\u4e00\\u5171\\u9700\\u8981\\u591a\\u5c11\\u4e2a\\u5ea7\\u4f4d\\uff1f\\n\\u4f60\\u662f\\u600e\\u6837\\u53e3\\u7b97\\u7684\\uff1f\\n\\u548c\\u540c\\u5b66\\u4ea4\\u6d41\\u4e00\\u4e0b\\u3002\\n\\uff082\\uff09\\u4e8c\\u5e74\\u7ea7\\u4e00\\u5171\\u9700\\u8981\\u591a\\u5c11\\u4e2a\\u5ea7\\u4f4d\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff1a\\u8fd8\\u53ef\\u4ee5\\u600e\\u6837\\u7b97\\uff1f\\n39+44=83 40 4\\n35+34=69 30 4\\n35+34=69\\n35+34= 39+44= \\u8bf7\\u4f60\\u5229\\u7528\\u4e0a\\u9875\\u4e3b\\u9898\\u56fe\\u4e2d\\u7684\\u4fe1\\u606f\\u5b8c\\u6210\\u4e0b\\u9762\\u7684\\u9898\\u76ee\\uff0c\\u5e76\\u8bf4\\u8bf4\\u662f\\u600e\\u6837\\u8ba1\\u7b97\\u7684\\u3002\\n\\uff081\\uff09\\u4e09\\u5e74\\u7ea7\\u4e00\\u5171\\u9700\\u8981\\u591a\\u5c11\\u4e2a\\u5ea7\\u4f4d\\uff1f\\n\\uff082\\uff09\\u56db\\u5e74\\u7ea7\\u4e00\\u5171\\u9700\\u8981\\u591a\\u5c11\\u4e2a\\u5ea7\\u4f4d\\uff1f\\n\\uff083\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u5148\\u7b9730+30=60\\uff0c \\u518d\\u7b975+4=9\\u2026\\u2026\\n\\u5148\\u7b9735+30=65\\uff0c \\u518d\\u7b9765+4\\u2026\\u2026\\n\\u5148\\u7b9739+40=79\\uff0c\\u518d\\u7b9779+4\\u2026\\u2026\\n\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\uff081\\uff09\\u6298\\u6247\\u6bd4\\u6c34\\u676f\\u8d35\\u591a\\u5c11\\u5143\\uff1f\\n\\u60f3\\uff1a\\u5148\\u7b9745 - 30=15\\uff0c \\u518d\\u7b9715 - 4\\u3002\\n45-34=\\n\\uff082\\uff09\\u4e66\\u7b7e\\u6bd4\\u6298\\u6247\\u4fbf\\u5b9c\\u591a\\u5c11\\u5143\\uff1f\\n\\u60f3\\uff1a\\u5148\\u7b9745 - = \\uff0c \\u518d\\u7b97 \\u3002\\n45-28=\\n\\u4f60\\u662f\\u600e\\u6837\\u60f3\\u7684\\uff1f\\n\\u628a\\u4f60\\u7684\\u60f3\\u6cd5\\u548c\\u540c\\u5b66\\u8bf4\\u4e00\\u8bf4\\u3002\\n45-34=11 30 4 45 \\u5143 34 \\u5143 8 \\u5143 28 \\u5143\\n54+28= 76+23= 48+29= 14+73= 74+16= 64+22= 33+45= 14+37= \\u53e3\\u7b97\\u3002\\n\\u6211\\u4e70\\u2026\\u2026\\n\\u6211\\u4e70\\u4e00\\u4e2a\\u548c\\u4e00\\u4e2a \\uff0c \\u4e00\\u5171_____ \\u5143\\u3002\\n+16= 34+ = \\u4e24\\u4e2a\\u5c0f\\u7ec4\\u56de\\u6536\\u77ff\\u6cc9\\u6c34\\u74f6\\u7684\\u60c5\\u51b5\\u89c1\\u53f3\\u8868\\u3002\\n\\u8fd9\\u4e24\\u4e2a\\u5c0f\\u7ec4\\u4e00\\u5171\\u56de\\u6536\\u4e86\\u591a\\u5c11\\u4e2a\\u77ff\\u6cc9\\u6c34\\u74f6\\uff1f\\n\\u5c0f\\u7ec4\\u4e00\\u7ec4\\u4e8c\\u7ec4\\u4e2a\\u6570 +12 - 28 +33 - 42\\u7ec3\\u4e60\\u4e8c37 \\u5143 25 \\u5143 58 \\u5143 72 \\u5143\\n\\uff081\\uff09\\u4e0a\\u8863\\u6bd4\\u88e4\\u5b50\\u8d35\\u591a\\u5c11\\u5143\\uff1f\\n\\uff082\\uff09\\u4e0a\\u8863\\u548c\\u88e4\\u5b50\\u4e00\\u5171\\u591a\\u5c11\\u5143\\uff1f\\n\\uff081\\uff09\\u4e0a\\u534a\\u573a\\u4e8c\\u961f\\u9886\\u5148\\u591a\\u5c11\\u5206\\uff1f\\n\\uff082\\uff09\\u4e0b\\u534a\\u573a\\u4e8c\\u961f\\u5f97\\u4e86\\u591a\\u5c11\\u5206\\uff1f\\n\\u4e0a\\u534a\\u573a\\u6bd4\\u8d5b\\u7ed3\\u675f\\u4e86\\u3002\\n\\u5168\\u573a\\u6bd4\\u8d5b\\u7ed3\\u675f\\u4e86\\u3002\\n57-36=21\\n57+36=93 \\u4e00\\u8f86\\u516c\\u4ea4\\u8f66\\u4ece\\u8f66\\u7ad9\\u51fa\\u53d1\\u65f6\\uff0c\\u8f66\\u5185\\u6709\\u4e58\\u5ba242 \\u4eba\\u3002\\n\\u5230\\u4e0b\\u4e00\\u7ad9\\u65f6\\uff0c \\u4e0b\\u53bb5 \\u4eba\\uff0c\\u4e0a\\u676518 \\u4eba\\uff0c\\u8fd9\\u65f6\\u8f66\\u5185\\u6709\\u4e58\\u5ba2\\u591a\\u5c11\\u4eba\\uff1f\\n\\u7167\\u6837\\u5b50\\u7b97\\u4e00\\u7b97\\u3002\\n\\u4e09\\u5e74\\u7ea7\\u5171\\u670996 \\u4eba\\uff0c\\u6bcf\\u4eba\\u90fd\\u53c2\\u52a0\\u4e86\\u5468\\u4e09\\u4e0b\\u5348\\u7684\\u4e00\\u9879\\u793e\\u56e2\\u6d3b\\u52a8\\u3002\\n\\u53c2\\u52a0\\u79d1\\u6280\\u7c7b\\u7684\\u670933 \\u4eba\\uff0c\\u53c2\\u52a0\\u6587\\u827a\\u7c7b\\u7684\\u670927 \\u4eba\\u3002\\n\\u53c2\\u52a0\\u5176\\u4ed6\\u793e\\u56e2\\u6d3b\\u52a8\\u7684\\u6709\\u591a\\u5c11\\u4eba\\uff1f\\n\\u4e00\\u961f\\u4e8c\\u961f\\u4e8c\\u961f\\u4e00\\u961f 38 \\u5143 46 \\u5143 \\u690d\\u7269\\u56ed\\u91cc\\u7684\\u4e00\\u4e2a\\u7eaa\\u5ff5\\u54c1\\u5546\\u5e97\\uff0c\\u4e0a\\u5348\\u5356\\u51fa380 \\u4e2a\\u94a5\\u5319\\u6263\\uff0c\\u4e0b\\u5348\\u5356\\u51fa550 \\u4e2a\\u94a5\\u5319\\u6263\\u3002\\n\\uff081\\uff09\\u4e0a\\u5348\\u548c\\u4e0b\\u5348\\u4e00\\u5171\\u5356\\u51fa\\u591a\\u5c11\\u4e2a\\u94a5\\u5319\\u6263\\uff1f\\n\\u4e2a\\u5341\\u767e + 380+550= \\u4e8c \\u5e74 \\u7ea7 \\u536b \\u751f \\u8bc4 \\u6bd4\\n\\uff082\\uff09\\u4e0b\\u5348\\u6bd4\\u4e0a\\u5348\\u591a\\u5356\\u51fa\\u591a\\u5c11\\u4e2a\\u94a5\\u5319\\u6263\\uff1f\\n\\u4e2a\\u5341\\u767e 550- 380= 410+250\\n\\u4e3a\\u4ec0\\u4e48\\u767e\\u4f4d\\u4e0a\\u8981\\u75284 \\u51cf3 \\uff1f\\n38+55=93\\n380+550=930\\n55-38=17\\n550-380=170 \\u6211\\u662f\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u7684\\u3002\\n\\u6211\\u662f\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u7684\\u3002\\n\\u4e3a\\u4ec0\\u4e48\\u5f97\\u6570\\u7684\\u767e\\u4f4d\\u4e0a\\u4e0d\\u662f8 \\uff1f\\n\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u4e24\\u6240\\u521d\\u4e2d\\u5206\\u522b\\u6709196 \\u540d\\u548c226 \\u540d\\u5b66\\u751f\\uff0c\\u8fd9\\u4e24\\u6240\\u521d\\u4e2d\\u7684\\u5b66\\u751f\\u540c\\u65f6\\u53bb\\u8fd9\\u5bb6\\u5f71\\u9662\\u770b\\u7535\\u5f71\\uff0c\\u5750\\u5f97\\u4e0b\\u5417\\uff1f\\n\\u79d1\\u6280\\u9986\\u7684\\u5f71\\u9662\\u6709445 \\u4e2a\\u5ea7\\u4f4d\\uff0c\\u516d\\u4e2a\\u5e74\\u7ea7\\u7684\\u5b66\\u751f\\u540c\\u65f6\\u770b\\u7535\\u5f71\\u5750\\u5f97\\u4e0b\\u5417\\uff1f\\n\\u4e00\\u5230\\u4e09\\u5e74\\u7ea7\\u6765\\u4e86223\\u4eba\\uff0c \\u56db\\u5230\\u516d\\u5e74\\u7ea7\\u6765\\u4e86234\\u4eba\\u3002\\n\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u95ee\\u9898\\u662f\\u4ec0\\u4e48\\uff1f\\n\\u9700\\u8981\\u5229\\u7528\\u54ea\\u4e9b\\u4fe1\\u606f\\uff1f\\n\\u7b54\\uff1a\\u516d\\u4e2a\\u5e74\\u7ea7\\u7684\\u5b66\\u751f\\u540c\\u65f6\\u770b\\u7535\\u5f71\\u5750\\u4e0d\\u4e0b\\u3002\\n223>220\\uff0c234>230\\uff0c 220+230=450\\uff0c 223+234 \\u4e00\\u5b9a\\u5927\\u4e8e450\\uff0c 450 \\u5927\\u4e8e445\\uff0c\\u5750\\u4e0d\\u4e0b\\u3002\\n\\u5224\\u65ad\\u80fd\\u4e0d\\u80fd\\u5750\\u5f97\\u4e0b\\uff0c\\u4f30\\u4e00\\u4f30\\u5c31\\u884c\\u3002\\n223>200\\uff0c234>200\\uff0c 223+234 \\u4e00\\u5b9a\\u5927\\u4e8e400\\uff0c \\u4f46\\u8fd8\\u662f\\u4e0d\\u80fd\\u786e\\u5b9a\\u662f\\u5426\\u5927\\u4e8e445\\u3002\\n\\u628a223 \\u770b\\u6210220\\uff0c \\u628a234 \\u770b\\u6210230\\u3002\\n\\u6211\\u7684\\u4f30\\u7b97\\u5408\\u7406\\u5417\\uff1f\\n\\u4e00\\u5e74\\u7ea7\\u6709150 \\u540d\\u5b66\\u751f\\uff0c\\u4e8c\\u5e74\\u7ea7\\u6709170 \\u540d\\u5b66\\u751f\\u3002\\n\\u4e24\\u4e2a\\u5e74\\u7ea7\\u7684\\u5b66\\u751f\\u4e00\\u8d77\\u63a5\\u79cd\\u75ab\\u82d7\\uff0c\\u4e00\\u5171\\u9700\\u8981\\u591a\\u5c11\\u4e2a\\u4e00\\u6b21\\u6027\\u6ce8\\u5c04\\u5668\\uff1f\\n\\u5f20\\u963f\\u59e8\\u5bb6\\u53bb\\u5e74\\u6536\\u4e86780 \\u5343\\u514b\\u82f9\\u679c\\uff0c\\u4eca\\u5e74\\u6536\\u4e86850 \\u5343\\u514b\\u82f9\\u679c\\u3002\\n\\u4eca\\u5e74\\u6bd4\\u53bb\\u5e74\\u591a\\u6536\\u4e86\\u591a\\u5c11\\u5343\\u514b\\u82f9\\u679c\\uff1f\\n+ + + + \\u6309\\u8981\\u6c42\\u628a\\u4e0b\\u9762\\u7684\\u6570\\u586b\\u5728\\u76f8\\u5e94\\u7684\\u5708\\u4e2d\\u3002\\n\\uff081\\uff09203 195 123 285 308 215 114 \\u63a5\\u8fd1100 \\u63a5\\u8fd1200 \\u63a5\\u8fd1300\\n\\uff082\\uff09452 441 447 459 436 458 463 \\u63a5\\u8fd1440 \\u63a5\\u8fd1450 \\u63a5\\u8fd1460\\u7ec3\\u4e60\\u4e09\\u5317\\u4eac\\u5230\\u90d1\\u5dde\\uff0c\\u98de\\u673a\\u7968\\u4ef7700 \\u5143\\uff0c\\u9ad8\\u94c1\\u7968\\u4ef7309 \\u5143\\u3002\\n\\u4ece\\u5317\\u4eac\\u5230\\u90d1\\u5dde\\uff0c\\u5750\\u9ad8\\u94c1\\u6bd4\\u5750\\u98de\\u673a\\u5927\\u7ea6\\u4fbf\\u5b9c\\u591a\\u5c11\\u94b1\\uff1f\\n\\u535a\\u7269\\u9986\\u4e09\\u5929\\u7684\\u8fdb\\u9986\\u53c2\\u89c2\\u4eba\\u6570\\u89c1\\u53f3\\u8868\\u3002\\n\\u8fd9\\u4e09\\u5929\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u4eba\\u8fdb\\u9986\\u53c2\\u89c2\\uff1f\\n\\u6bd4500 \\u5927\\u6bd4400 \\u5c0f\\u8fde\\u4e00\\u8fde\\u3002\\n\\uff081\\uff09\\u5c0f\\u519b\\u8bf4\\u4eca\\u5929\\u5356\\u51fa\\u7684\\u96ea\\u7cd5\\u4e0d\\u5230600 \\u6839\\uff0c\\u4ed6\\u8bf4\\u7684\\u5bf9\\u5417\\uff1f\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u7535\\u5f71\\u9662\\u76841 \\u53f7\\u653e\\u6620\\u5385\\u6709336 \\u4e2a\\u5ea7\\u4f4d\\uff0c2 \\u53f7\\u653e\\u6620\\u5385\\u6709142 \\u4e2a\\u5ea7\\u4f4d\\u3002\\n1 \\u53f7\\u653e\\u6620\\u5385\\u5927\\u7ea6\\u6bd42\\u53f7\\u653e\\u6620\\u5385\\u591a\\u591a\\u5c11\\u4e2a\\u5ea7\\u4f4d\\uff1f\\n402 \\u6839 219 \\u6839\\u4e0b\\u5348\\u5356\\u51fa\\u4e0a\\u5348\\u5356\\u51fa 528 \\u74f6 184 \\u74f6\\u539f\\u6709\\u5356\\u51fa\\u5988\\u5988\\u60f3\\u4e70\\u53f3\\u9762\\u7684\\u4e24\\u4ef6\\u5546\\u54c1\\uff0c 400 \\u5143\\u591f\\u5417\\uff1f\\n187 \\u5143 245 \\u5143 \\u4e00\\u672c\\u4e66\\u6709237 \\u9875\\uff0c\\u5c0f\\u4e3d\\u8bfb\\u4e86143 \\u9875\\u3002\\n\\u5927\\u7ea6\\u8fd8\\u6709\\u591a\\u5c11\\u9875\\u6ca1\\u8bfb\\uff1f\\n\\u67d0\\u5de5\\u7a0b\\u961f\\u8ba1\\u5212\\u7ef4\\u4fee\\u9053\\u8def840 \\u7c73\\uff0c\\u4e0a\\u5348\\u7ef4\\u4fee\\u4e86350 \\u7c73\\uff0c\\u4e0b\\u5348\\u7ef4\\u4fee\\u4e86240 \\u7c73\\u3002\\n\\u8fd8\\u5269\\u591a\\u5c11\\u7c73\\u9053\\u8def\\u6ca1\\u6709\\u7ef4\\u4fee\\uff1f\\n\\u8ba1\\u7b97\\u4e24\\u4f4d\\u6570\\u52a0\\u3001\\u51cf\\u4e24\\u4f4d\\u6570\\u548c\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u3001\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u65f6\\u8981\\u6ce8\\u610f\\u4ec0\\u4e48\\uff1f\\n\\u5b83\\u4eec\\u4e4b\\u95f4\\u6709\\u4ec0\\u4e48\\u8054\\u7cfb\\uff1f\\n52+35= 86-34= 47+33= 36+20= 23+69= 62-18= 70-26= 65-15= \\u53e3\\u7b97\\u3002\\n840-560 750-540 440-150 600-240 650+340 370+480 390+250 520+300 \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\uff081\\uff09\\u5e7f\\u5dde\\u5854\\u6bd4\\u4e2d\\u592e\\u5e7f\\u64ad\\u7535\\u89c6\\u5854\\u5927\\u7ea6\\u9ad8\\u51e0\\u767e\\u7c73\\uff1f\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u4e2d\\u592e\\u5e7f\\u64ad\\u7535\\u89c6\\u5854\\u9ad8405 \\u7c73\\u4e1c\\u65b9\\u660e\\u73e0\\u5e7f\\u64ad\\u7535\\u89c6\\u5854\\u9ad8468 \\u7c73\\u5e7f\\u5dde\\u5854\\u9ad8600 \\u7c73 650 \\u51cf340\\uff0c\\u5176\\u5b9e\\u5c31\\u662f65 \\u4e2a\\u5341\\u51cf34 \\u4e2a\\u5341\\u3002\\n\\u76f8\\u540c\\u6570\\u4f4d\\u4e0a\\u7684\\u6570\\u624d\\u80fd\\u76f8\\u52a0\\u51cf\\u3002\\n25+45= 62+13\\n180 360 450 340 340-180=160\\n340+180=520 \\u81ea\\u5df1\\u60f3\\u4e00\\u4e9b\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u6570\\uff0c\\u7167\\u6837\\u5b50\\u505a\\u505a\\u770b\\u3002\\n\\u5c0f\\u73b2\\u505a\\u4e00\\u9053\\u52a0\\u6cd5\\u9898\\uff0c\\u628a\\u4e00\\u4e2a\\u52a0\\u657026 \\u9519\\u770b\\u6210\\u4e8662\\uff0c\\u5f97\\u5230\\u7684\\u7ed3\\u679c\\u662f84\\u3002\\n\\u8fd9\\u9053\\u52a0\\u6cd5\\u9898\\u7684\\u6b63\\u786e\\u7ed3\\u679c\\u662f\\u591a\\u5c11\\uff1f\\n\\u90ae\\u5c40\\u3001\\u7535\\u5f71\\u9662\\u548c\\u8d85\\u5e02\\u5728\\u7b14\\u76f4\\u7684\\u521b\\u4e1a\\u5927\\u8def\\u7684\\u540c\\u4e00\\u4fa7\\uff0c\\u90ae\\u5c40\\u8ddd\\u8d85\\u5e02 280 \\u7c73\\uff0c\\u7535\\u5f71\\u9662\\u8ddd\\u8d85\\u5e02350 \\u7c73\\u3002\\n\\u90ae\\u5c40\\u8ddd\\u7535\\u5f71\\u9662\\u591a\\u5c11\\u7c73\\uff1f\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6211\\u4f1a\\u5229\\u7528\\u4e24\\u4f4d\\u6570\\u52a0\\u3001 \\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u65b9\\u6cd5\\u6765\\u8ba1\\u7b97\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u3001 \\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u3002\\n\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a\\u7ec3\\u4e60\\u56db\\u6709\\u51e0\\u79cd\\u53ef\\u80fd\\uff1f\\n\\u6570\\u5b66\\u4e66\\u7684\\u539a\\u5ea6\\u4e0d\\u5230 1 \\u5398\\u7c73\\uff0c\\u600e\\u4e48\\u529e\\uff1f\\n\\u91cf\\u51fa\\u7684\\u5bbd\\u662f\\u2026\\u2026\\n\\u91cf\\u51fa\\u7684\\u957f\\u662f\\u2026\\u2026\\n\\u91cf\\u6bd4\\u8f83\\u77ed\\u7684\\u7269\\u4f53\\u7684\\u957f\\u5ea6\\u6216\\u8005\\u8981\\u6c42\\u91cf\\u5f97\\u6bd4\\u8f83\\u7cbe\\u786e\\u65f6\\uff0c\\u53ef\\u4ee5\\u7528\\u6beb\\u7c73\\uff08mm\\uff09\\u4f5c\\u5355\\u4f4d\\u3002\\n\\u6beb\\u7c73\\u3001\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u4f30\\u4e00\\u4f30\\u6570\\u5b66\\u4e66\\u7684\\u957f\\u3001\\u5bbd\\u548c\\u539a\\u5404\\u662f\\u591a\\u5c11\\u5398\\u7c73\\u3002\\n\\u539a\\u5927\\u7ea6\\u662f\\u2026\\u2026\\n\\u5bbd\\u5927\\u7ea6\\u662f\\u2026\\u2026\\n\\u540c\\u5b66\\u4eec\\u4f30\\u5f97\\u51c6\\u786e\\u5417\\uff1f\\n\\u7528\\u5c3a\\u5b50\\u91cf\\u91cf\\u770b\\uff01\\n1cm \\u6d4b\\u91cf\\u6570\\u5b66\\u4e66\\u7684\\u957f\\u5927\\u7ea6\\u662f\\u2026\\u2026\\n1 \\u5398\\u7c73\\u91cc\\u7684\\u6bcf\\u4e00\\u4e2a\\u5c0f\\u683c\\u7684\\u957f\\u5ea6\\u662f1 \\u6beb\\u7c73\\u3002\\n\\u6570\\u4e00\\u6570\\uff0c1\\u5398\\u7c73\\u91cc\\u6709\\u591a\\u5c11\\u6beb\\u7c73\\u3002\\n1 \\u5398\\u7c73=10 \\u6beb\\u7c73\\u5148\\u7528\\u624b\\u52bf\\u8868\\u793a\\u51fa1 \\u6beb\\u7c73\\u7684\\u957f\\u5ea6\\uff0c\\u518d\\u8bf4\\u4e00\\u8bf4\\u54ea\\u4e9b\\u7269\\u54c1\\u7684\\u957f\\u5ea6\\u5927\\u7ea6\\u662f1 \\u6beb\\u7c73\\u3002\\n\\u8bf4\\u4e00\\u8bf4\\uff0c\\u751f\\u6d3b\\u4e2d\\u6d4b\\u91cf\\u54ea\\u4e9b\\u7269\\u54c1\\u4e00\\u822c\\u7528\\u6beb\\u7c73\\u4f5c\\u5355\\u4f4d\\u3002\\n\\u586b\\u4e00\\u586b\\u3002\\n\\u91cf\\u4e00\\u91cf\\u3002\\n____ \\u5398\\u7c73____ \\u6beb\\u7c73 ____ \\u5398\\u7c73____ \\u6beb\\u7c73 ____ \\u6beb\\u7c73 ____ \\u6beb\\u7c73 ____ \\u6beb\\u7c73\\n\\u8eab\\u4efd\\u8bc1\\u5927\\u7ea6\\u539a1 \\u6beb\\u7c73\\u3002\\n\\u91cf\\u7269\\u4f53\\u7684\\u957f\\u5ea6\\u6709\\u65f6\\u4e5f\\u7528\\u5206\\u7c73\\uff08dm\\uff09\\u4f5c\\u5355\\u4f4d\\u3002\\n\\u5728\\u76f4\\u5c3a\\u4e0a\\uff0c\\u6307\\u51fa10 \\u5398\\u7c73\\u7684\\u957f\\u5ea6\\u3002\\n10 \\u5398\\u7c73\\u662f1 \\u5206\\u7c73\\u3002\\n1 \\u5206\\u7c73=10 \\u5398\\u7c73\\u60f3\\u4e00\\u60f3\\uff1a1\\n\\u7c73\\u7b49\\u4e8e\\u591a\\u5c11\\u5206\\u7c73\\uff1f\\n1 \\u7c73=10 \\u5206\\u7c73 3 \\u5398\\u7c73=\\uff08 \\uff09\\u6beb\\u7c73 70 \\u5398\\u7c73=\\uff08 \\uff09\\u5206\\u7c73\\u60f3\\uff1a1 \\u5398\\u7c73\\u662f10 \\u6beb\\u7c73\\uff0c 3 \\u5398\\u7c73\\u662f\\uff08 \\uff09\\u4e2a10 \\u6beb\\u7c73\\u3002\\n\\u60f3\\uff1a10 \\u5398\\u7c73\\u662f1 \\u5206\\u7c73\\uff0c 70 \\u5398\\u7c73\\u91cc\\u9762\\u6709\\uff08 \\uff09\\u4e2a10 \\u5398\\u7c73\\u3002\\n8 \\u5206\\u7c73=\\uff08 \\uff09\\u5398\\u7c73 5 \\u7c73=\\uff08 \\uff09\\u5206\\u7c73 60 \\u6beb\\u7c73=\\uff08 \\uff09\\u5398\\u7c73\\u7528\\u624b\\u52bf\\u8868\\u793a\\u51fa1 \\u5206\\u7c73\\u7684\\u957f\\u5ea6\\u3002\\n3 \\u5398\\u7c73 1 \\u5206\\u7c73 70 \\u5398\\u7c73\\n\\u5148\\u5224\\u65ad\\u4e0b\\u9762\\u54ea\\u4e2a\\u56fe\\u5f62\\u662f\\u6b63\\u65b9\\u5f62\\uff0c\\u518d\\u91cf\\u4e00\\u91cf\\uff0c\\u770b\\u4f60\\u5224\\u65ad\\u5f97\\u662f\\u5426\\u6b63\\u786e\\u3002\\n\\u8981\\u6d4b\\u91cf\\u7684\\u91cf\\u4f30\\u8ba1\\u6d4b\\u91cf\\u7c89\\u7b14\\u7684\\u957f\\u5398\\u7c73\\u5398\\u7c73\\u6beb\\u7c73\\u6587\\u5177\\u76d2\\u7684\\u5bbd\\u5398\\u7c73\\u5398\\u7c73\\u6beb\\u7c73\\u7ec3\\u4e60\\u4e94\\u91cf\\u51fa\\u6bcf\\u6761\\u8fb9\\u7684\\u957f\\u5ea6\\uff08\\u4ee5\\u6beb\\u7c73\\u4f5c\\u5355\\u4f4d\\uff09\\u3002\\n\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u3002\\n90 \\u5398\\u7c73=\\uff08 \\uff09\\u5206\\u7c73 100 \\u6beb\\u7c73=\\uff08 \\uff09\\u5206\\u7c73 2 \\u7c73=\\uff08 \\uff09\\u5398\\u7c73 6 \\u5206\\u7c73=\\uff08 \\uff09\\u5398\\u7c73\\u5148\\u4f30\\u8ba1\\uff0c\\u518d\\u6d4b\\u91cf\\u3002\\n\\u9ad81\\uff08 \\uff09 \\u7c977\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u957f16\\uff08 \\uff09\\u6709\\u4e00\\u4e9b\\u5927\\u5c0f\\u76f8\\u540c\\u7684\\u94c1\\u73af\\u8fde\\u5728\\u4e00\\u8d77\\uff0c\\u62c9\\u7d27\\u540e\\u5982\\u4e0b\\u56fe\\u3002\\n\\u8fd93 \\u4e2a\\u94c1\\u73af\\u8fde\\u5728\\u4e00\\u8d77\\u6709\\u591a\\u957f\\uff1f\\n\\u6309\\u8981\\u6c42\\u753b\\u7ebf\\u6bb5\\u3002\\n\\uff081\\uff09\\u753b\\u4e00\\u6761\\u957f5 \\u5398\\u7c738 \\u6beb\\u7c73\\u7684\\u7ebf\\u6bb5\\u3002\\n\\uff082\\uff09\\u753b\\u4e00\\u6761\\u957f1 \\u5206\\u7c73\\u7684\\u7ebf\\u6bb5\\u3002\\n\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u5355\\u4f4d\\u6216\\u6570\\u3002\\n5 \\u5206\\u7c73 5 \\u6beb\\u7c73 8 \\u6beb\\u7c73 2 \\u5398\\u7c73 6 \\u5398\\u7c73 60 \\u6beb\\u7c73 1 \\u7c73 7 \\u5206\\u7c73 9 \\u6beb\\u7c73 3 \\u5206\\u7c73 4 \\u5206\\u7c73 4 \\u7c73\\u5728 \\u91cc\\u586b\\u4e0a\\u201c>\\u201d\\u201c<\\u201d\\u6216\\u201c=\\u201d\\u3002\\n\\u628a\\u4e00\\u6839\\u957f2 \\u7c73\\u7684\\u6728\\u6599\\uff0c\\u952f\\u6210\\u540c\\u6837\\u957f\\u76844 \\u6839\\u505a\\u51f3\\u5b50\\u817f\\u3002\\n\\u8fd9\\u4e2a\\u51f3\\u5b50\\u7684\\u9ad8\\u5927\\u7ea6\\u662f\\u591a\\u5c11\\uff1f\\n\\u4e00\\u6839\\u957f4 \\u5206\\u7c73\\u7684\\u7ef3\\u5b50\\uff0c\\u5bf9\\u6298\\u540e\\u518d\\u5bf9\\u6298\\uff0c\\u6bcf\\u6bb5\\u7ef3\\u5b50\\u6709\\u591a\\u957f\\uff1f\\n\\u8eab\\u957f6\\uff08 \\uff09 4 \\u5398\\u7c73 5 \\u6beb\\u7c73\\u4e00\\u6b65\\u957f5\\uff08 \\uff09 \\u539a\\uff08 \\uff09\\u6beb\\u7c73\\n\\u8fd0\\u52a8\\u573a\\u7684\\u8dd1\\u9053\\uff0c\\u901a\\u5e381 \\u5708\\u662f400 \\u7c73\\uff0c2 \\u5708\\u534a\\u662f1000 \\u7c73\\u3002\\n1000 \\u7c73\\u7528\\u8f83\\u5927\\u7684\\u5355\\u4f4d\\u8868\\u793a\\u662f1 \\u5343\\u7c73\\u3002\\n\\u8ba1\\u91cf\\u6bd4\\u8f83\\u957f\\u7684\\u8def\\u7a0b\\uff0c\\u901a\\u5e38\\u7528\\u5343\\u7c73\\uff08km\\uff09\\u4f5c\\u5355\\u4f4d\\u3002\\n1 \\u5343\\u7c73=1000 \\u7c73\\u5230\\u64cd\\u573a\\u4e0a\\u91cf\\u51fa100\\u7c73\\u7684\\u8ddd\\u79bb\\uff0c\\u8d70\\u4e00\\u8d70\\uff0c\\u770b\\u770b\\u6709\\u591a\\u8fdc\\u3002\\n\\u51e0\\u4e2a\\u8fd9\\u6837\\u7684\\u957f\\u5ea6\\u662f 1\\u5343\\u7c73\\uff1f\\n\\u548c\\u8001\\u5e08\\u4e00\\u8d77\\u5230\\u6821\\u5916\\u8d701 \\u5343\\u7c73\\u7684\\u8def\\u7a0b\\uff0c\\u4f53\\u9a8c1 \\u5343\\u7c73\\u6709\\u591a\\u957f\\u3002\\n\\u201c\\u5343\\u7c73\\u201d\\u4e5f\\u53eb\\u201c\\u516c\\u91cc\\u201d\\u3002\\n\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6 10 \\u4e2a100 \\u7c73\\u5c31\\u662f1 \\u5343\\u7c73\\u3002\\n5000 \\u7c73=\\uff08 \\uff09\\u5343\\u7c73\\u60f3\\uff1a1 \\u5343\\u7c73\\u662f1000 \\u7c73\\uff0c3 \\u5343\\u7c73\\u662f\\uff08 \\uff09\\u4e2a1000 \\u7c73\\u3002\\n\\u60f3\\uff1a1000 \\u7c73\\u662f1 \\u5343\\u7c73\\uff0c5000 \\u7c73\\u91cc\\u9762\\u6709\\uff08 \\uff09\\u4e2a1000 \\u7c73\\u3002\\n\\u4f60\\u662f\\u600e\\u6837\\u4f30\\u8ba1\\u7684\\uff1f\\n3 \\u5343\\u7c73=\\uff08 \\uff09\\u7c73 2000 \\u7c73 \\uff08 \\uff09\\u7c73 1 \\u5343\\u7c73 \\uff08 \\uff09\\u5343\\u7c73 \\uff08 \\uff09\\u5343\\u7c73\\u4f30\\u4e00\\u4f30\\u4ece\\u4f60\\u5bb6\\u5230\\u5b66\\u6821\\u5927\\u7ea6\\u6709\\u591a\\u8fdc\\u3002\\n\\u6211\\u57503\\u7ad9\\u516c\\u5171\\u6c7d\\u8f66\\uff0c \\u6bcf\\u7ad9\\u7ea6500 \\u7c73\\uff0c\\u5927\\u7ea61500\\u7c73\\u3002\\n100\\u7c73\\u6211\\u5927\\u7ea6\\u8981\\u8d70200\\u6b65\\uff0c \\u4ece\\u5bb6\\u5230\\u5b66\\u6821\\u6211\\u8d70\\u4e86600 \\u6b65\\uff0c \\u5927\\u7ea6300 \\u7c73\\u3002\\n\\u8d70100 \\u7c73\\u6211\\u5927\\u7ea6\\u8981\\u75282 \\u5206\\u949f\\uff0c\\u4ece\\u5bb6\\u5230\\u5b66\\u6821\\u6211\\u5927\\u7ea6\\u8981\\u8d7010 \\u5206\\u949f\\uff0c\\u7ea6500 \\u7c73\\u3002\\n\\uff08 \\uff09\\u7c73\\u4f30\\u8ba1\\u6559\\u5ba4\\u7684\\u957f\\u3001\\u5bbd\\u5404\\u662f\\u591a\\u5c11\\u3002\\n\\u4f30\\u8ba1\\u4e00\\u4e0b\\uff0c\\u4ece\\u4f60\\u5bb6\\u5230\\u9644\\u8fd1\\u7684\\u5546\\u5e97\\u5927\\u7ea6\\u6709\\u591a\\u8fdc\\u3002\\n\\uff081\\uff09\\u9a6c\\u62c9\\u677e\\u957f\\u8dd1\\u6bd4\\u8d5b\\u5168\\u7a0b\\u7ea642\\uff08 \\uff09\\u3002\\n\\uff082\\uff09\\u8bed\\u6587\\u4e66\\u539a\\u7ea66\\uff08 \\uff09\\u3002\\n\\uff083\\uff09\\u8fc7\\u8857\\u5929\\u6865\\u957f\\u7ea630\\uff08 \\uff09\\u3002\\n15 \\u79d2 15 \\u5206 1 \\u5c0f\\u65f6\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u3002\\n\\uff081\\uff09\\u4e00\\u6839\\u9ec4\\u74dc\\u957f20\\uff08 \\uff09\\u3002\\n\\uff082\\uff09\\u5c0f\\u4e3d\\u7acb\\u5b9a\\u8df3\\u8fdc\\u8df3\\u4e8615\\uff08 \\uff09\\u3002\\n8 \\u5343\\u7c73=\\uff08 \\uff09\\u7c73 700 \\u7c73+300 \\u7c73=\\uff08 \\uff09\\u5343\\u7c73 6000 \\u7c73=\\uff08 \\uff09\\u5343\\u7c73 3 \\u5343\\u7c73-1 \\u5343\\u7c73=\\uff08 \\uff09\\u7c73\\u7ec3\\u4e60\\u516d\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u3002\\n\\u7528\\u4e0b\\u9762\\u7684\\u51fa\\u884c\\u65b9\\u5f0f\\u884c1\\u5343\\u7c73\\u9700\\u8981\\u591a\\u957f\\u65f6\\u95f4\\uff1f\\n\\u5708\\u51fa\\u5408\\u9002\\u7684\\u7b54\\u6848\\u3002\\n\\u4e00\\u4e2a\\u6e38\\u6cf3\\u6c60\\u957f50 \\u7c73\\uff0c\\u5982\\u679c\\u6e381 \\u5343\\u7c73\\uff0c \\u8981\\u6e38\\u591a\\u5c11\\u4e2a\\u6765\\u56de\\uff1f\\n\\u9009\\u4e00\\u6bb5\\u8ddd\\u79bb\\uff0c\\u4f30\\u8ba1\\u4e00\\u4e0b\\u5b83\\u6709\\u591a\\u957f\\u3002\\n1 \\u79d2 1 \\u5c0f\\u65f6 1 \\u5206 4 \\u79d2 1 \\u5c0f\\u65f6 4 \\u5206 \\u5f80\\u8fd4\\u4e00\\u6b21\\u5c31\\u662f\\u4e00\\u4e2a\\u6765\\u56de\\u3002\\n\\u8dd1\\u9053\\u4e00\\u5708\\u957f400 \\u7c73\\u3002\\n\\u5c0f\\u660e\\u8dd1\\u4e865 \\u5708\\uff0c\\u4ed6\\u4e00\\u5171\\u8dd1\\u4e86\\u51e0\\u5343\\u7c73\\uff1f\\n\\u4e86\\u89e3\\u4e0b\\u9762\\u8fd9\\u4e9b\\u4ea4\\u901a\\u6807\\u5fd7\\u7684\\u542b\\u4e49\\u3002\\n25 km \\u4e0b\\u4e00\\u51fa\\u53e3 300 m\\n\\uff081\\uff09\\u4e00\\u672c\\u5c0f\\u5b66\\u751f\\u5b57\\u5178\\u539a40 \\u6beb\\u7c73\\u3002\\n\\uff082\\uff09\\u4e00\\u6761\\u6bdb\\u5dfe\\u957f7 \\u5398\\u7c73\\u3002\\n\\uff083\\uff09\\u5c0f\\u7ea2\\u5bb6\\u8ddd\\u5976\\u5976\\u5bb650 \\u5343\\u7c73\\uff0c\\u5979\\u6700\\u597d\\u6b65\\u884c\\u53bb\\u3002\\n\\uff08 \\uff09 \\u4e0b\\u9762\\u7684\\u8bf4\\u6cd5\\u6b63\\u786e\\u5417\\uff1f\\n\\u6b63\\u786e\\u7684\\u753b\\u201c \\u201d\\uff0c\\u9519\\u8bef\\u7684\\u753b\\u201c\\u00d7 \\u201d\\u3002\\n\\u4ece\\u5c0f\\u519b\\u5bb6\\u5230\\u5c11\\u5e74\\u5bab\\u600e\\u4e48\\u8d70\\u6700\\u8fd1\\uff1f\\n\\u8981\\u8d70\\u591a\\u5c11\\u7c73\\uff1f\\n\\u628a\\u6700\\u8fd1\\u7684\\u8def\\u7ebf\\u63cf\\u51fa\\u6765\\u3002\\n300 \\u5398\\u7c73=\\uff08 \\uff09\\u7c73 90 \\u6beb\\u7c73=\\uff08 \\uff09\\u5398\\u7c73 7 \\u5206\\u7c73=\\uff08 \\uff09\\u5398\\u7c73 4 \\u5343\\u7c73=\\uff08 \\uff09\\u7c73 50 \\u5206\\u7c73=\\uff08 \\uff09\\u7c73 20 \\u5398\\u7c73=\\uff08 \\uff09\\u6beb\\u7c73\\u8d85\\u5e02\\u793e\\u533a\\u533b\\u9662 450 \\u7c73 300 \\u7c73\\u5c11\\u5e74\\u5bab 250 \\u7c73 250 \\u7c73\\u5c0f\\u519b\\u5bb6 300 \\u7c73\\u8857\\u5fc3\\u82b1\\u56ed 460 \\u7c73\\u5bbe\\u9986 150 \\u7c73\\u751f\\u6d3b\\u4e2d\\u7684\\u6570\\u5b66\\u738b\\u8001\\u5e08\\u6bcf\\u5929\\u4ece\\u5bb6\\u6b65\\u884c20 \\u5206\\u949f\\u5230\\u5b66\\u6821\\uff0c\\u4ed6\\u6bcf\\u5206\\u949f\\u5927\\u7ea6\\u8d70100 \\u7c73\\u3002\\n\\u738b\\u8001\\u5e08\\u7684\\u5bb6\\u8ddd\\u5b66\\u6821\\u5927\\u7ea6\\u6709\\u591a\\u8fdc\\uff1f\\n\\u25cf \\u624b\\u6307\\u7532\\u7ea610 \\u5929\\u957f1 \\u6beb\\u7c73\\u3002\\n\\u25cf \\u65b0\\u751f\\u513f\\u51fa\\u751f\\u65f6\\u8eab\\u957f\\u7ea650 \\u5398\\u7c73\\u3002\\n\\u25cf \\u66b4\\u96e8\\u7ea2\\u8272\\u9884\\u8b66\\u4fe1\\u53f7\\uff1a3 \\u5c0f\\u65f6\\u5185\\u964d\\u96e8\\u91cf\\u5c06\\u8fbe100 \\u6beb\\u7c73\\u4ee5\\u4e0a\\uff0c \\u6216\\u8005\\u5df2\\u8fbe100 \\u6beb\\u7c73\\u4ee5\\u4e0a\\u4e14\\u964d\\u96e8\\u53ef\\u80fd\\u6301\\u7eed\\u3002\\n\\u25cf \\u6211\\u56fd\\u65f6\\u901f600 \\u5343\\u7c73\\u7684\\u9ad8\\u901f\\u78c1\\u6d6e\\u8bd5\\u9a8c\\u6837\\u8f66\\u6210\\u529f\\u8bd5\\u8dd1\\u3002\\n\\u660e\\u5929\\u8981\\u53bb\\u690d\\u7269\\u56ed\\u770b\\u82b1\\u5c55\\u3002\\n\\u5468\\u672b\\u8868\\u59d0\\u8981\\u5e26\\u6211\\u4eec\\u53bb\\u6c99\\u6e56\\u73a9\\u3002\\n\\u690d\\u7269\\u56ed\\u79bb\\u6211\\u4eec\\u8fd9\\u91cc\\u67093\\u5343\\u7c73\\u3002\\n\\u6c99\\u6e56\\u79bb\\u6211\\u4eec\\u8fd9\\u91cc\\u670930 \\u5343\\u7c73\\u3002\\n\\u5988\\u5988\\u5e26\\u5c0f\\u4eae\\u548c\\u59b9\\u59b9\\u5750\\u957f\\u9014\\u6c7d\\u8f66\\u53bb\\u770b\\u671b\\u7237\\u7237\\u5976\\u5976\\uff0c\\u9014\\u4e2d\\u6c7d\\u8f66\\u8981\\u8d70308\\u5343\\u7c73\\u3002\\n\\u4ed6\\u4eec\\u4e0a\\u53488\\u65f6\\u51fa\\u53d1\\uff0c\\u6c7d\\u8f66\\u5e73\\u5747\\u6bcf\\u5c0f\\u65f6\\u884c80\\u5343\\u7c73\\uff0c \\u4e2d\\u534812\\u65f6\\u80fd\\u5230\\u8fbe\\u5417\\uff1f\\n\\u4e0b\\u9762\\u7684\\u5c0f\\u670b\\u53cb\\u9009\\u62e9\\u4ec0\\u4e48\\u51fa\\u884c\\u65b9\\u5f0f\\u6bd4\\u8f83\\u5408\\u9002\\uff1f\\n\\u4e86\\u89e3\\u4e00\\u4e0b\\uff0c\\u5927\\u6982\\u9700\\u8981\\u591a\\u957f\\u65f6\\u95f4\\u624d\\u80fd\\u5230\\u8fbe\\u3002\\n\\u5230\\u9ec4\\u5c71\\u5927\\u7ea6\\u6709 1200 \\u5343\\u7c73\\u3002\\n\\u201c\\u5341\\u4e00\\u201d\\u5047\\u671f\\u5230\\u9ec4\\u5c71\\u53bb\\u5427\\uff01\\n\\u8ba1\\u91cf\\u8f83\\u91cd\\u7684\\u6216\\u5927\\u5b97\\u7269\\u54c1\\u7684\\u8d28\\u91cf\\uff0c\\u901a\\u5e38\\u7528\\u5428\\uff08t\\uff09\\u4f5c\\u5355\\u4f4d\\u3002\\n\\u6bcf\\u888b\\u7cae\\u98df\\u91cd100 \\u5343\\u514b\\uff0c10\\u888b\\u91cd\\u591a\\u5c11\\u5343\\u514b\\uff1f\\n\\u8fd9\\u540d\\u540c\\u5b66\\u7684\\u4f53\\u91cd\\u662f25 \\u5343\\u514b\\uff0c10 \\u540d\\u8fd9\\u6837\\u91cd\\u7684\\u540c\\u5b66\\u4e00\\u5171\\u91cd\\u591a\\u5c11\\u5343\\u514b\\uff1f\\n40 \\u540d\\u8fd9\\u6837\\u91cd\\u7684\\u540c\\u5b66\\u5462\\uff1f\\n\\u5428\\u7684\\u8ba4\\u8bc6 40 \\u540d\\u8fd9\\u6837\\u91cd\\u7684\\u540c\\u5b66\\u4e00\\u5171\\u91cd1 \\u5428\\uff01\\n1 \\u5428=1000 \\u5343\\u514b 1 1 \\u4e00\\u5934\\u975e\\u6d32\\u8c61\\u91cd6000 \\u5343\\u514b\\uff0c\\u4e5f\\u5c31\\u662f\\uff08 \\uff09\\u5428\\u3002\\n2 1 \\u4e00\\u8f86\\u5361\\u8f66\\u8f7d\\u8d28\\u91cf5 \\u5428\\uff0c\\u4e5f\\u5c31\\u662f\\uff08 \\uff09\\u5343\\u514b\\u3002\\n\\u60f3\\uff1a1 \\u5428\\u662f1000 \\u5343\\u514b\\uff0c4 \\u5428\\u662f\\uff08 \\uff09 \\u4e2a 1000 \\u5343\\u514b\\u3002\\n\\u60f3\\uff1a1000 \\u5343\\u514b\\u662f1 \\u5428\\uff0c3000 \\u5343\\u514b\\u91cc\\u9762\\u6709\\uff08 \\uff09\\u4e2a1000 \\u5343\\u514b\\u3002\\n4 \\u5428=\\uff08 \\uff09\\u5343\\u514b 3000 \\u5343\\u514b=\\uff08 \\uff09\\u5428\\n\\u8bf4\\u4e00\\u8bf4\\u65e5\\u5e38\\u751f\\u6d3b\\u4e2d\\u4ec0\\u4e48\\u60c5\\u51b5\\u4e0b\\u7528\\u5428\\u4f5c\\u5355\\u4f4d\\u3002\\n\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u9002\\u5f53\\u7684\\u6570\\uff0c\\u4f7f\\u6bcf\\u79cd\\u4e1c\\u897f\\u7684\\u603b\\u91cd\\u6070\\u597d\\u662f1 \\u5428\\u3002\\n500 \\u5343\\u514b \\uff08 \\uff09\\u5934 \\uff08 \\uff09\\u6876 100 \\u5343\\u514b 1 \\u5428 \\uff08 \\uff09\\u888b 50 \\u5343\\u514b\\u6c34\\u6ce5\\u6cb9 250 \\u5343\\u514b \\uff08 \\uff09\\u53ea\\u864e\\u9cb8\\u7684\\u4f53\\u91cd\\u7528\\u5428\\u4f5c\\u5355\\u4f4d\\uff0c\\u53ef\\u8fbe8 \\u5428\\u3002\\n\\u8f7d\\u8d28\\u91cf8 \\u5428\\u8f7d\\u8d28\\u91cf6\\u5428\\u5c0f\\u4e3d\\u4e70\\u53f3\\u9762\\u7684\\u6587\\u5177\\u7528\\u4e8624 \\u5143\\uff0c \\u6709\\u51e0\\u79cd\\u53ef\\u80fd\\u7684\\u8d2d\\u4e70\\u65b9\\u6cd5\\uff1f\\n\\u4e0b\\u9762\\u4e24\\u8f86\\u8f66\\u53ef\\u4ee5\\u7528\\u6765\\u8fd0\\u7164\\u3002\\n\\u5982\\u679c\\u6bcf\\u6b21\\u8fd0\\u7164\\u7684\\u8f66\\u90fd\\u88c5\\u6ee1\\uff0c\\u600e\\u6837\\u5b89\\u6392\\u80fd\\u6070\\u597d\\u8fd0\\u5b8c36 \\u5428\\u7164\\uff1f\\n\\u7b54\\uff1a\\u65b9\\u6848\\u2461\\u548c\\u2464\\u90fd\\u53ef\\u4ee5\\u6070\\u597d\\u628a\\u7164\\u8fd0\\u5b8c\\u3002\\n\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\n\\u68c0\\u9a8c\\u4e00\\u4e0b\\uff0c\\u770b\\u2461\\u3001\\u2464\\u4e24\\u79cd\\u65b9\\u6848\\u662f\\u4e0d\\u662f\\u6070\\u597d\\u8fd0\\u5b8c36 \\u5428\\u7164\\u3002\\n\\u600e\\u6837\\u5b89\\u6392\\u80fd\\u6070\\u597d\\u628a36 \\u5428\\u7164\\u8fd0\\u5b8c\\uff1f\\n\\u65b9\\u6848\\u8fd0\\u7164\\u5428\\u6570 \\u2460 \\u2461 \\u2462 \\u2463 \\u2464 4 \\u6b21 1 \\u6b21 3 \\u6b21 2 \\u6b21 2 \\u6b21 4 \\u6b21 1 \\u6b21 0 \\u6b21 5 \\u6b21 6 \\u6b21 38 \\u5428 38 \\u5428 40 \\u5428 36 \\u5428 36 \\u5428 8 \\u5428 6\\u5428\\u53ef\\u4ee5\\u7528\\u5217\\u8868\\u7684\\u65b9\\u6cd5\\uff0c\\u628a\\u4e0d\\u540c\\u7684\\u65b9\\u6848\\u90fd\\u5217\\u51fa\\u6765\\u3002\\n4 \\u5143 3 \\u5143 \\u8fde\\u4e00\\u8fde\\u3002\\n30 \\u5428 80 \\u5343\\u514b 10 \\u5343\\u514b 4 \\u5428\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u5355\\u4f4d\\u3002\\n\\uff081\\uff09\\u4e00\\u4e2a\\u82f9\\u679c\\u7ea6\\u91cd220\\uff08 \\uff09\\u3002\\n\\uff082\\uff09\\u4e00\\u5934\\u7280\\u725b\\u7ea6\\u91cd3\\uff08 \\uff09\\u3002\\n\\uff083\\uff09\\u4e00\\u8f86\\u51fa\\u79df\\u8f66\\u6bcf\\u5929\\u5927\\u7ea6\\u884c\\u9a76300\\uff08 \\uff09\\u3002\\n7 \\u5428=\\uff08 \\uff09\\u5343\\u514b 9000 \\u5343\\u514b=\\uff08 \\uff09\\u5428 1600 \\u5343\\u514b-600 \\u5343\\u514b=\\uff08 \\uff09\\u5428 1 \\u5428-400 \\u5343\\u514b=\\uff08 \\uff09\\u5343\\u514b\\u7528\\u4e24\\u8f86\\u8f7d\\u8d28\\u91cf2 \\u5428\\u7684\\u8d27\\u8f66\\u8fd0\\u4e0b\\u9762\\u8fd9\\u4e9b\\u8d27\\u7269\\uff0c\\u600e\\u6837\\u88c5\\u8f66\\u80fd\\u4e00\\u6b21\\u8fd0\\u8d70\\uff1f\\n\\uff081\\uff09\\u4e86\\u89e3\\u4e00\\u4e0b\\uff0c\\u4f60\\u5bb6\\u6700\\u8fd16\\u4e2a\\u6708\\u6bcf\\u6708\\u7528\\u591a\\u5c11\\u5428\\u6c34\\u3002\\n\\uff082\\uff09\\u6bcf\\u4e2a\\u6708\\u5c11\\u75281 \\u5428\\u6c34\\uff0c\\u4f60\\u8ba4\\u4e3a\\u80fd\\u505a\\u5230\\u5417\\uff1f\\n\\u548c\\u7238\\u7238\\u5988\\u5988\\u5546\\u91cf\\u4e00\\u4e0b\\uff0c\\u53ef\\u4ee5\\u91c7\\u7528\\u54ea\\u4e9b\\u8282\\u6c34\\u65b9\\u6cd5\\u3002\\n\\u8d27\\u7269 1 \\u53f7 2 \\u53f7 3 \\u53f7 4 \\u53f7 5 \\u53f7\\u8d28\\u91cf/ \\u5343\\u514b 1000 28 \\u4eba\\u53bb\\u5212\\u8239\\u3002\\n\\uff081\\uff09 \\u5982\\u679c\\u6bcf\\u6761\\u8239\\u90fd\\u5750\\u6ee1\\uff0c\\u53ef\\u4ee5\\u600e\\u6837\\u79df\\u8239\\uff1f\\n\\uff082\\uff09\\u5982\\u679c\\u79df\\u4e00\\u6761\\u5927\\u823950 \\u5143\\uff0c\\u79df\\u4e00\\u6761\\u5c0f\\u8239 40 \\u5143\\uff0c \\u54ea\\u79cd\\u79df\\u8239\\u65b9\\u6848\\u6700\\u7701\\u94b1\\uff1f\\n\\u4e0b\\u9762\\u7684\\u8bf4\\u6cd5\\u6b63\\u786e\\u5417\\uff1f\\n\\u6b63\\u786e\\u7684\\u753b\\u201c \\u201d\\uff0c\\u9519\\u8bef\\u7684\\u753b\\u201c\\u00d7\\u201d\\u3002\\n\\uff081\\uff09\\u4e00\\u4e2a\\u4e66\\u5305\\u91cd5\\u5428\\u3002\\n\\uff082\\uff09\\u4e00\\u53f0\\u51b0\\u7bb1\\u9ad815\\u5206\\u7c73\\u3002\\n\\uff083\\uff09\\u5c0f\\u519b\\u91cd30\\u514b\\u3002\\n\\uff08 \\uff09 240 \\u5343\\u514b 500 \\u5343\\u514b 340 \\u5343\\u514b 160\\u5343\\u514b\\u54ea\\u51e0\\u4e2a\\u53ef\\u4ee5\\u4e00\\u8d77\\u8fc7\\u6865\\uff1f\\n\\u8fd9\\u91cc\\u6709\\u724c\\u5b50\\u3002\\n\\u5c0f\\u8239\\u9650\\u57504 \\u4eba\\u5927\\u8239\\u9650\\u57506 \\u4eba\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848 40 \\u540d\\u4f53\\u91cd25\\u5343\\u514b\\u7684\\u540c\\u5b66\\u4e00\\u5171\\u91cd1 \\u5428\\u3002\\n\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a \\u4e39\\u9876\\u9e64\\uff08hF\\uff09 \\u8725\\uff08xU\\uff09\\u8734\\uff08yK\\uff09 \\u9e8b\\uff08mI\\uff09\\u9e7f\\u72d0\\u72f8\\u54fa\\u4e73\\u7c7b\\u52a8\\u7269\\u7684\\u4e3b\\u8981\\u7279\\u5f81\\u662f\\u80ce\\u751f\\u3001\\u54fa\\u4e73\\uff0c\\u4f53\\u6e29\\u6052\\u5b9a\\uff0c\\u4e00\\u822c\\u8eab\\u4f53\\u8868\\u9762\\u957f\\u6709\\u4f53\\u6bdb\\u3002\\n\\u5982\\u72d0\\u72f8\\u3001\\u9e8b\\u9e7f\\u90fd\\u5c5e\\u4e8e\\u54fa\\u4e73\\u7c7b\\u52a8\\u7269\\u3002\\n\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09 1.\\u2005\\u52a0\\u6cd5\\u6e7f\\u5730\\u5b55\\u80b2\\u4e86\\u4e30\\u5bcc\\u591a\\u6837\\u7684\\u91ce\\u751f\\u52a8\\u7269\\u3002\\n\\u4e2d\\u56fd\\u6e7f\\u5730\\u4e09\\u79cd\\u52a8\\u7269\\u7c7b\\u7fa4\\u7684\\u79cd\\u6570\\u7c7b \\u7fa4\\u79cd \\u6570\\u722c\\u884c\\u7c7b\\u54fa\\uff08bL\\uff09\\u4e73\\u7c7b\\u9e1f \\u7c7b\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c \\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\u3002\\n\\u6211\\u56fd\\u6e7f\\u5730\\u6709\\u9e1f\\u7c7b\\u548c\\u722c\\u884c\\u7c7b\\u52a8\\u7269\\u5171\\u591a\\u5c11\\u79cd\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff1a\\u7ad6\\u5f0f\\u5e94\\u8be5\\u600e\\u6837\\u5199\\uff1f\\n271+122= 2 7 1 1 2\\n2 + \\u60f3\\u4e00\\u60f3\\uff1a271+903\\uff0c\\u600e\\u6837\\u8ba1\\u7b97\\uff1f\\n2 7 1 9 0 3 7 4 + \\u5c0f\\u7ec4\\u8ba8\\u8bba\\uff1a\\u8ba1\\u7b97\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u8981\\u6ce8\\u610f\\u4ec0\\u4e48\\uff1f\\n\\u6211\\u56fd\\u6e7f\\u5730\\u6709\\u9e1f\\u7c7b\\u548c\\u54fa\\u4e73\\u7c7b\\u52a8\\u7269\\u5171\\u591a\\u5c11\\u79cd\\uff1f\\n\\u4ece\\u54ea\\u4e00\\u4f4d\\u52a0\\u8d77\\uff1f\\n\\u767e\\u4f4d\\u4e0a\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c \\u600e\\u4e48\\u529e\\uff1f\\n271+31= 2 7 1 3\\n1 + \\u5341\\u4f4d\\u4e0a3+7=10\\uff0c \\u600e\\u6837\\u5199\\uff1f\\n\\u54ea\\u4e00\\u4f4d\\u4e0a\\u7684\\u6570\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c \\u5c31\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002\\n\\u67d0\\u6e7f\\u5730\\u6709\\u91ce\\u751f\\u690d\\u7269445 \\u79cd\\uff0c\\u91ce\\u751f\\u52a8\\u7269298 \\u79cd\\u3002\\n\\u8be5\\u6e7f\\u5730\\u7684\\u91ce\\u751f\\u690d\\u7269\\u548c\\u91ce\\u751f\\u52a8\\u7269\\u5171\\u6709\\u591a\\u5c11\\u79cd\\uff1f\\n\\u4f60\\u662f\\u600e\\u6837\\u9a8c\\u7b97\\u7684\\uff1f\\n+ + 445+298= \\u53ef\\u4ee5\\u4ea4\\u6362445\\u3001298 \\u7684\\u4f4d\\u7f6e\\uff0c\\u518d\\u7b97\\u4e00\\u904d\\u3002\\n\\u505a\\u7ec3\\u4e60\\u65f6\\u8981\\u517b\\u6210\\u9a8c\\u7b97\\u7684\\u597d\\u4e60\\u60ef\\u54df\\uff01\\n\\u4ed6\\u7b97\\u5f97\\u5bf9\\u4e0d\\u5bf9\\u5462\\uff1f\\n\\u4f60\\u80fd\\u9a8c\\u7b97\\u4e00\\u4e0b\\u5417\\uff1f\\n\\u6211\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n919+80 545+54 476+121 93+802 281+64 365+825 719+252 65+93 + + + + \\u5148\\u60f3\\u4e00\\u60f3\\u662f\\u5426\\u6709\\u8fdb\\u4f4d\\uff0c\\u518d\\u8ba1\\u7b97\\u5e76\\u9a8c\\u7b97\\u3002\\n+ + + + 659+306 483+321 806+574 68+527 238+91 353+726 \\u5148\\u4f30\\u4e00\\u4f30\\uff0c\\u518d\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\u8fde\\u4e00\\u8fde\\u3002\\n638+93 697+235 475+126 532+407 169+450 986+114 + + 1011 + \\u4e0b\\u9762\\u7684\\u8ba1\\u7b97\\u6b63\\u786e\\u5417\\uff1f\\n\\u628a\\u9519\\u8bef\\u7684\\u6539\\u6b63\\u8fc7\\u6765\\u3002\\n\\u4e0b\\u9762\\u54ea\\u4e24\\u4e2a\\u6570\\u76f8\\u52a0\\u5f971000 \\uff1f\\n\\u8fde\\u4e00\\u8fde\\u3002\\n\\uff081\\uff09\\u4e70\\u4e00\\u4e2a\\u53f0\\u706f\\u548c\\u4e00\\u4e2a\\u4e66\\u5305\\u5171\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff082\\uff09\\u4f60\\u60f3\\u4e70\\u4ec0\\u4e48\\uff1f\\n\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff083\\uff09\\u548c\\u540c\\u684c\\u4e92\\u76f8\\u63d0\\u4e00\\u4e2a\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u3002\\n\\u661f\\u671f\\u5929\\u4e0a\\u5348\\uff0c\\u5c0f\\u73b2\\u8981\\u53bb\\u4e70\\u4e66\\u3001\\u4e70\\u98df\\u54c1\\uff0c\\u7136\\u540e\\u56de\\u5bb6\\u3002\\n\\u5c0f\\u73b2\\u53ef\\u4ee5\\u600e\\u6837\\u8d70\\uff1f\\n\\u8d70\\u54ea\\u6761\\u8def\\u6700\\u8fd1\\uff1f\\n\\u53ea\\u7528\\u6570\\u5b578 \\u7ec4\\u6210\\u4e94\\u4e2a\\u6570\\uff0c\\u586b\\u5165\\u4e0b\\u9762\\u7684\\u65b9\\u6846\\u91cc\\uff0c\\u4f7f\\u7b49\\u5f0f\\u6210\\u7acb\\u3002\\n\\u5546\\u54c1\\u540d\\u79f0\\u53f0\\u706f\\u7fbd\\u6bdb\\u7403\\u62cd\\u4e66\\u5305\\u8033\\u673a\\u4ef7\\u683c/ \\u5143 =1000 + + + + \\u8fde\\u4e00\\u8fde\\u3002\\n\\u4e66\\u5e97 440 \\u7c73 75 \\u7c73\\u90ae\\u5c40 329 \\u7c73\\u8d85\\u5e02 218 \\u7c73 510 \\u7c73 125 \\u7c73\\u5c0f\\u73b2\\u5bb6 410 \\u7c73\\u8857\\u5fc3\\u82b1\\u56ed\\u5149\\u660e\\u5c0f\\u5b66\\u5404\\u5e74\\u7ea7\\u6350\\u8d60\\u56fe\\u4e66\\u60c5\\u51b5\\u7edf\\u8ba1\\u8868 2.\\u2005\\u51cf\\u6cd5\\u5e74\\u7ea7\\u4e00\\u4e8c\\u4e09\\u56db\\u4e94\\u516d\\u56fe\\u4e66\\u672c\\u6570 217-98= \\u4e00\\u5e74\\u7ea7\\u6bd4\\u56db\\u5e74\\u7ea7\\u5c11\\u6350\\u591a\\u5c11\\u672c\\u56fe\\u4e66\\uff1f\\n9 8 2 1 7 \\u5c0f\\u7ec4\\u8ba8\\u8bba\\uff1a\\u8ba1\\u7b97\\u4e07\\u4ee5\\u5185\\u7684\\u51cf\\u6cd5\\u8981\\u6ce8\\u610f\\u4ec0\\u4e48\\uff1f\\n\\u5341\\u4f4d\\u600e\\u6837\\u7b97\\uff1f\\n\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c \\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\u3002\\n\\u54ea\\u4e00\\u4f4d\\u4e0a\\u7684\\u6570\\u4e0d\\u591f\\u51cf\\uff0c\\u8981\\u4ece\\u524d\\u4e00\\u4f4d\\u90001\\u2026\\u2026\\n\\u4e94\\u5e74\\u7ea7\\u6bd4\\u4e8c\\u5e74\\u7ea7\\u591a\\u6350\\u591a\\u5c11\\u672c\\u56fe\\u4e66\\uff1f\\n276-124= 2 7 6 1 2 4\\n\\u600e\\u6837\\u5217\\u7ad6\\u5f0f\\uff1f\\n\\u4ece\\u54ea\\u4e00\\u4f4d\\u51cf\\u8d77\\uff1f\\n\\u5728\\u201c\\u5fc3\\u8fde\\u5fc3\\u201d\\u8bfb\\u4e66\\u6d3b\\u52a8\\u4e2d\\uff0c\\u5149\\u660e\\u5c0f\\u5b66\\u5404\\u5e74\\u7ea7\\u4e3a\\u5e0c\\u671b\\u5c0f\\u5b66\\u6350\\u8d60\\u4e86\\u4e00\\u4e9b\\u56fe\\u4e66\\u3002\\n\\u516d\\u5e74\\u7ea7\\u6bd4\\u4e09\\u5e74\\u7ea7\\u591a\\u6350\\u591a\\u5c11\\u672c\\u56fe\\u4e66\\uff1f\\n\\u600e\\u6837\\u9a8c\\u7b97\\u5462\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff0c\\u62e8\\u4e00\\u62e8\\uff0c\\u518d\\u8ba1\\u7b97\\u3002\\n500-268 420-56 306-197 1000-520 \\u767e\\u4f4d\\u5341\\u4f4d\\u4e2a\\u4f4d\\u767e\\u4f4d\\u5341\\u4f4d\\u4e2a\\u4f4d\\u767e\\u4f4d\\u5343\\u4f4d\\u5341\\u4f4d\\u4e2a\\u4f4d + \\u767e\\u4f4d\\u5341\\u4f4d\\u4e2a\\u4f4d\\n\\u4e5f\\u53ef\\u4ee5\\u7528\\u52a0\\u6cd5\\u9a8c\\u7b97\\u3002\\n\\u53ef\\u4ee5\\u7528\\u88ab\\u51cf\\u6570\\u51cf\\u53bb\\u5dee\\uff0c \\u770b\\u662f\\u4e0d\\u662f\\u7b49\\u4e8e\\u51cf\\u6570\\u3002\\n3 0 1 1 4 5 301-145= \\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u5341\\u4f4d\\u4e0a\\u662f0\\uff0c\\u8be5\\u600e\\u4e48\\u90001 \\u5462\\uff1f\\n\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n844-21 353-123 406-102 278-75 354-66 480-85 133-74 261-52 \\u95ee\\u9898\\u662f\\u4ec0\\u4e48\\uff1f\\n\\u9700\\u8981\\u5229\\u7528\\u54ea\\u4e9b\\u4fe1\\u606f\\uff1f\\n\\u8bf7\\u4f60\\u5728\\u751f\\u6d3b\\u4e2d\\u53d1\\u73b0\\u5e76\\u63d0\\u51fa\\u4e00\\u4e9b\\u6570\\u5b66\\u95ee\\u9898\\uff0c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8ba1\\u7b97\\u7b56\\u7565\\u5e76\\u89e3\\u51b3\\u5b83\\u4eec\\u3002\\n\\u7b54\\uff1a \\u3002\\n170+230+560 =400+560 =960\\uff08\\u5143\\uff09 166+225+558=949\\uff08\\u5143\\uff09 + \\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u6536\\u94f6\\u5458\\u6536\\u94b1\\u8981\\u51c6\\u786e\\uff0c \\u8981\\u7cbe\\u786e\\u8ba1\\u7b97\\u3002\\n\\u5927\\u7ea6\\u9700\\u8981\\u51c6\\u5907\\u591a\\u5c11\\u94b1\\uff0c \\u4e0d\\u7528\\u7cbe\\u786e\\u8ba1\\u7b97\\uff0c\\u53d6\\u5b83\\u4eec\\u7684\\u8fd1\\u4f3c\\u6570\\u7b97\\u4e00\\u7b97\\u5c31\\u884c\\u3002\\n\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u65f6\\uff0c\\u8981\\u8ba4\\u771f\\u5206\\u6790\\u5177\\u4f53\\u60c5\\u51b5\\uff0c\\u518d\\u7075\\u6d3b\\u9009\\u62e9\\u89e3\\u51b3\\u7684\\u7b56\\u7565\\u3002\\n\\u4e70\\u8fd9\\u4e09\\u79cd\\u5546\\u54c1\\u4e00\\u5171\\u591a\\u5c11\\u94b1\\uff1f\\n\\u9500\\u552e\\u6e05\\u5355\\u5439\\u98ce\\u673a\\u7a7a\\u8c03\\u6247\\u5546\\u54c1\\u540d\\u79f0\\u62a4\\u773c\\u706f\\u4ef7\\u683c/ \\u5143\\u5988\\u5988\\u5927\\u7ea6\\u9700\\u8981\\u51c6\\u5907\\u591a\\u5c11\\u94b1\\u5462\\uff1f\\n643-57 \\u5dee\\u51cf\\u6570\\u88ab\\u51cf\\u6570\\u7ec3\\u4e60\\u4e5d\\u5148\\u8bf4\\u8bf4\\u5341\\u4f4d\\u3001\\u767e\\u4f4d\\u5404\\u600e\\u6837\\u51cf\\uff0c\\u518d\\u8ba1\\u7b97\\u3002\\n\\u79d1\\u6280\\u56ed\\u5185\\u4e0a\\u5348\\u6709\\u6e38\\u5ba2892 \\u4eba\\uff0c\\u4e2d\\u5348\\u6709265 \\u4eba\\u79bb\\u5f00\\uff0c\\u4e0b\\u5348\\u53c8\\u6765\\u4e86 403 \\u4f4d\\u6e38\\u5ba2\\u3002\\n\\u8fd9\\u65f6\\u56ed\\u5185\\u6709\\u591a\\u5c11\\u4f4d\\u6e38\\u5ba2\\uff1f\\n\\u5168\\u5929\\u6765\\u4e86\\u591a\\u5c11\\u4f4d\\u6e38\\u5ba2\\uff1f\\n\\u8fde\\u4e00\\u8fde\\u3002\\n\\u52a0\\u6570\\u52a0\\u6570\\u548c\\u5dee\\u51cf\\u6570\\u88ab\\u51cf\\u6570 610-456 705-245 305-187 900-325 594-129 \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u5e76\\u9a8c\\u7b97\\u3002\\n500-437 602-375 1000-599 508-229 \\u628a\\u8868\\u683c\\u8865\\u5145\\u5b8c\\u6574\\u3002\\n980-76 256+475 806-327 538+94 \\u9009\\u62e9\\u5408\\u9002\\u7684\\u65b9\\u6cd5\\u8ba1\\u7b97\\u3002\\n\\u6bcf\\u5f20\\u5361\\u7247\\u4e0a\\u7684\\u4e24\\u4e2a\\u6570\\u7684\\u548c\\u662f\\u591a\\u5c11\\uff1f\\n\\u5dee\\u662f\\u591a\\u5c11\\uff1f\\n\\u590f\\u5b63\\uff0c\\u8981\\u7528\\u7f51\\u5728\\u6e56\\u91cc\\u56f4\\u51fa\\u4e00\\u5757\\u6c34\\u57df\\u4f5c\\u4e3a\\u5782\\u9493\\u533a\\uff0c\\u5982\\u53f3\\u56fe\\u3002\\n\\u9700\\u8981\\u51c6\\u5907\\u591a\\u957f\\u7684\\u7f51\\uff1f\\n194 \\u7c73 165 \\u7c73 248 \\u7c73\\u628a\\u5f97\\u6570\\u76f8\\u7b49\\u7684\\u7b97\\u5f0f\\u8fde\\u8d77\\u6765\\u3002\\n737-520 208-129 900-461 352-135 528-89 405-228 259-180 556-379 \\u6c34\\u679c\\u90e8\\u9500\\u552e\\u60c5\\u51b5\\u7edf\\u8ba1\\u8868\\u82f9\\u679c\\u68a8\\u9999\\u8549\\u6a58\\u5b50\\u6c34\\u679c\\u79cd\\u7c7b\\u539f\\u6709\\uff0f\\u5343\\u514b\\u5356\\u51fa\\uff0f\\u5343\\u514b\\u8fd8\\u5269\\uff0f\\u5343\\u514b\\n\\uff081\\uff09 \\u8981\\u7528\\u6570\\u5b57\\u5361\\u7247\\u6446\\u51fa\\u4e24\\u4e2a\\u4e09\\u4f4d\\u6570\\uff0c\\u767e\\u4f4d\\u4e0a\\u7684\\u6570\\u5df2\\u7ecf\\u6446\\u597d\\u4e86\\u3002\\n\\u5982\\u679c\\u7ee7\\u7eed\\u6446\\u4e0b\\u53bb\\uff0c\\u6446\\u51fa\\u7684\\u4e24\\u4e2a\\u4e09\\u4f4d\\u6570\\u7684\\u548c\\u63a5\\u8fd1\\u591a\\u5c11\\uff1f\\n\\u5dee\\u5462\\uff1f\\n\\u4f60\\u662f\\u600e\\u6837\\u60f3\\u7684\\uff1f\\n\\uff082\\uff09\\u540c\\u684c\\u4e24\\u4eba\\u50cf\\u8fd9\\u6837\\u53ea\\u6446\\u6700\\u9ad8\\u4f4d\\uff0c\\u8bf4\\u4e00\\u8bf4\\u548c\\u63a5\\u8fd1\\u591a\\u5c11\\uff0c\\u5dee\\u63a5\\u8fd1\\u591a\\u5c11\\u3002\\n\\u8fd0\\u51e0\\u6b21\\u53ef\\u4ee5\\u628a\\u8d27\\u7269\\u5168\\u90e8\\u8fd0\\u5b8c\\uff1f\\n\\u5199\\u51fa\\u4f60\\u7684\\u65b9\\u6848\\uff08\\u4e00\\u79cd\\u5373\\u53ef\\uff09\\u3002\\n\\u4e2a\\u4f4d\\u5341\\u4f4d\\u767e\\u4f4d\\u4e2a\\u4f4d\\u5341\\u4f4d\\u767e\\u4f4d\\u5728 \\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u6570\\u3002\\n+ 4 2 4 7 156+199= 537-398= 156+200-1= 537-400+2= \\u89c2\\u5bdf\\u4e0b\\u9762\\u4e24\\u7ec4\\u7b97\\u5f0f\\uff0c\\u4f60\\u6709\\u4ec0\\u4e48\\u53d1\\u73b0\\uff1f\\n\\u9650\\u91cd450 \\u5343\\u514b 360 \\u5343\\u514b 280 \\u5343\\u514b 213 \\u5343\\u514b 165 \\u5343\\u514b 156 \\u5343\\u514b 294\\u5343\\u514b 93 \\u5343\\u514b 68 \\u5343\\u514b 394 \\u5343\\u514b 175 \\u5343\\u514b + 413+587 229+85 671+322 160+594\\n\\uff081\\uff09\\u54ea\\u4e9b\\u7b97\\u5f0f\\u4e2d\\u7684\\u4e2a\\u4f4d\\u76f8\\u52a0\\u4e0d\\u9700\\u8981\\u8fdb\\u4f4d\\uff1f\\n\\u54ea\\u4e9b\\u7b97\\u5f0f\\u4e2d\\u4e2a\\u4f4d\\u3001\\u5341\\u4f4d\\u90fd\\u8981\\u8fdb\\u4f4d\\uff1f\\n\\uff082\\uff09\\u8ba1\\u7b97\\u65f6\\u8981\\u6ce8\\u610f\\u54ea\\u4e9b\\u95ee\\u9898\\uff1f\\n\\u4eca\\u5929\\u51c6\\u5907600 \\u5f20\\u5feb\\u9012\\u5355\\u591f\\u5417\\uff1f\\n\\u5982\\u679c\\u4e0d\\u591f\\uff0c\\u8fd8\\u5dee\\u591a\\u5c11\\u5f20\\u5feb\\u9012\\u5355\\uff1f\\n\\uff081\\uff09\\u54ea\\u4e9b\\u7b97\\u5f0f\\u4e2d\\u7684\\u5341\\u4f4d\\u76f8\\u51cf\\u4e0d\\u9700\\u8981\\u9000\\u4f4d\\uff1f\\n\\u54ea\\u4e9b\\u7b97\\u5f0f\\u4e2d\\u4e2a\\u4f4d\\u3001\\u5341\\u4f4d\\u76f8\\u51cf\\u90fd\\u8981\\u9000\\u4f4d\\uff1f\\n\\uff082\\uff09\\u8ba1\\u7b97\\u65f6\\u8981\\u6ce8\\u610f\\u54ea\\u4e9b\\u95ee\\u9898\\uff1f\\n\\uff081\\uff09\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\uff082\\uff09\\u5708\\u51fa\\u5f97\\u6570\\u5927\\u4e8e200 \\u7684\\u7b97\\u5f0f\\u3002\\n159+97 969-789 104+89 300-101 \\u6211\\u7684\\u7f51\\u5e97\\u4e0a\\u5348\\u63a5\\u4e86279 \\u4e2a\\u8ba2\\u5355\\uff0c \\u4e0b\\u5348\\u63a5\\u4e86395 \\u4e2a\\u8ba2\\u5355\\u3002\\n\\u4ece\\u4ee5\\u4e0a\\u7684\\u52a0\\u51cf\\u6cd5\\u7b97\\u5f0f\\u4e2d\\u5404\\u9009\\u4e00\\u9898\\u8fdb\\u884c\\u9a8c\\u7b97\\uff0c\\u5e76\\u8bf4\\u8bf4\\u4f60\\u662f\\u600e\\u6837\\u505a\\u7684\\u3002\\n1000 1152 + \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u5e76\\u9a8c\\u7b97\\u3002\\n+ + + +\\u7ec3\\u4e60\\u5341\\u517b\\u9e21\\u573a\\u8981\\u628a900 \\u4e2a\\u9e21\\u86cb\\u5b75\\u6210\\u5c0f\\u9e21\\u3002\\n\\u4e0a\\u5348\\u5b75\\u51fa\\u4e86337 \\u53ea\\u5c0f\\u9e21\\uff0c \\u4e0b\\u5348\\u6bd4\\u4e0a\\u5348\\u591a\\u5b75\\u51fa118 \\u53ea\\u3002\\n\\uff081\\uff09\\u4e0b\\u5348\\u5b75\\u51fa\\u4e86\\u591a\\u5c11\\u53ea\\u5c0f\\u9e21\\uff1f\\n\\uff082\\uff09 \\u8fd9\\u4e00\\u5929\\u5171\\u5b75\\u51fa\\u4e86\\u591a\\u5c11\\u53ea\\u5c0f\\u9e21\\uff1f\\n\\uff083\\uff09 \\u8fd8\\u5269\\u4e0b\\u591a\\u5c11\\u4e2a\\u9e21\\u86cb\\u6ca1\\u6709\\u5b75\\u51fa\\u5c0f\\u9e21\\uff1f\\n\\u4e0b\\u9762\\u7684\\u8ba1\\u7b97\\u6b63\\u786e\\u5417\\uff1f\\n\\u628a\\u9519\\u8bef\\u7684\\u6539\\u6b63\\u8fc7\\u6765\\u3002\\n\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\uff081\\uff09\\u7528500\\u5143\\u53ef\\u4ee5\\u4e70\\u54ea\\u4e9b\\u5546\\u54c1\\uff1f\\n\\uff082\\uff09\\u9009\\u4e2d\\u4f60\\u8981\\u4e70\\u7684\\u5546\\u54c1\\uff0c\\u7b97\\u4e00\\u7b97\\u8981\\u4ed8\\u591a\\u5c11\\u94b1\\u3002\\n\\u4e0a\\u5c42\\u4f4d\\u7f6e\\u672c\\u6570\\u4e2d\\u5c42\\u4e0b\\u5c42\\u6709\\u4e00\\u4e2a\\u4e09\\u5c42\\u4e66\\u67b6\\uff0c\\u6bcf\\u5c42\\u653e\\u4e66\\u60c5\\u51b5\\u89c1\\u53f3\\u8868\\u3002\\n\\u63d0\\u51fa\\u4e00\\u4e2a\\u6570\\u5b66\\u95ee\\u9898\\uff0c\\u5e76\\u9009\\u62e9\\u5408\\u9002\\u7684\\u65b9\\u6cd5\\u89e3\\u51b3\\u5b83\\u3002\\n\\u5728\\u53f3\\u9762\\u540c\\u6837\\u7684\\u56fe\\u5f62\\u4e2d\\uff0c\\u586b\\u4e0a\\u76f8\\u540c\\u7684\\u6570\\u5b57\\uff0c\\u4f7f\\u7b97\\u5f0f\\u6210\\u7acb\\u3002\\n+ 85 \\u5143 245 \\u5143 328 \\u5143 120 \\u5143 208 \\u5143 152 \\u5143 110 \\u5143 98 \\u5143 259 \\u5143 496 \\u5143 \\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6211\\u53d1\\u73b0\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u51cf\\u6cd5\\u548c\\u767e\\u4ee5\\u5185\\u7684\\u52a0\\u51cf\\u6cd5\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u662f\\u4e00\\u81f4\\u7684\\u3002\\n\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a 2 \\u6839 3 \\u4e2a2 \\u6839\\u6211\\u4eec\\u8bf4\\u7684\\u6839\\u6570\\u662f\\u76843 \\u500d\\u3002\\n\\u5708\\u4e00\\u5708\\uff0c \\u6709\\uff08 \\uff09\\u4e2a2 \\u6839\\uff0c \\u7684\\u6839\\u6570\\u662f\\u7684\\uff08 \\uff09\\u500d\\u3002\\n\\u500d\\u7684\\u8ba4\\u8bc6\\n\\u7684\\u4e2a\\u6570\\u662f \\u7684\\uff08 \\uff09\\u500d\\uff0c \\u7684\\u4e2a\\u6570\\u662f \\u7684\\uff08 \\uff09\\u500d\\u3002\\n\\u7b2c\\u4e00\\u884c\\u6446\\uff1a \\u7b2c\\u4e8c\\u884c\\u6446\\uff1a \\u7b2c\\u4e00\\u884c\\u76844 \\u500d\\u7b2c\\u4e8c\\u884c\\u6446\\uff08 \\uff09\\u4e2a5 \\u6839\\uff0c\\u4e00\\u5171\\u6709\\uff08 \\uff09\\u6839\\u3002\\n\\u6559\\u5ba4\\u91cc\\u626b\\u5730\\u7684\\u67094 \\u4eba\\uff0c\\u64e6\\u684c\\u6905\\u7684\\u670912 \\u4eba\\u3002\\n\\u64e6\\u684c\\u6905\\u7684\\u4eba\\u6570\\u662f\\u626b\\u5730\\u7684\\u51e0\\u500d\\uff1f\\n\\u77e5\\u9053\\u4e86\\u2026\\u2026\\n\\u8981\\u89e3\\u51b3\\u7684\\u95ee\\u9898\\u662f\\u2026\\u2026\\n\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u64e6\\u684c\\u6905\\u7684\\uff1a \\u626b\\u5730\\u7684\\uff1a 12\\u00f7 4=3 \\u7b54\\uff1a\\u64e6\\u684c\\u6905\\u7684\\u4eba\\u6570\\u662f\\u626b\\u5730\\u76843 \\u500d\\u3002\\n\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u626b\\u5730\\u7684\\u67094 \\u4eba\\uff0c4 \\u76843 \\u500d\\u662f12\\uff0c \\u6b63\\u597d\\u662f\\u64e6\\u684c\\u6905\\u7684\\u4eba\\u6570\\uff0c\\u89e3\\u7b54\\u6b63\\u786e\\u3002\\n\\u5218\\u5976\\u5976\\u5bb6\\u517b\\u4e865 \\u53ea\\u9ed1\\u5c71\\u7f8a\\uff0c25 \\u53ea\\u767d\\u5c71\\u7f8a\\u3002\\n\\u767d\\u5c71\\u7f8a\\u7684\\u53ea\\u6570\\u662f\\u9ed1\\u5c71\\u7f8a\\u7684\\u51e0\\u500d\\uff1f\\n\\u6211\\u753b\\u4e86\\u4e00\\u5f20\\u793a\\u610f\\u56fe\\uff0c\\u80fd\\u6e05\\u695a\\u5730\\u770b\\u51fa\\u64e6\\u684c\\u6905\\u7684\\u4eba\\u6570\\u662f\\u626b\\u5730\\u76843 \\u500d\\u3002\\n\\u6c42\\u64e6\\u684c\\u6905\\u7684\\u4eba\\u6570\\u662f\\u626b\\u5730\\u7684\\u51e0\\u500d\\uff0c\\u5c31\\u662f\\u6c4212 \\u91cc\\u9762\\u6709\\u51e0\\u4e2a4\\uff0c\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\u3002\\n\\u8df3\\u68cb\\u7684\\u4ef7\\u94b1\\u662f8 \\u5143\\uff0c\\u8c61\\u68cb\\u7684\\u4ef7\\u94b1\\u662f\\u8df3\\u68cb\\u76844 \\u500d\\u3002\\n\\u8c61\\u68cb\\u7684\\u4ef7\\u94b1\\u662f\\u591a\\u5c11\\u5143\\uff1f\\n32\\u00f7 8=4 \\u7b54\\uff1a\\u8c61\\u68cb\\u7684\\u4ef7\\u94b1\\u662f32 \\u5143\\u3002\\n\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u8c61\\u68cb\\u7684\\u4ef7\\u94b1\\u662f\\u8df3\\u68cb\\u76844 \\u500d\\u3002\\n\\u53ef\\u4ee5\\u753b\\u56fe\\u5e2e\\u52a9\\u7406\\u89e3\\u3002\\n\\u60f3\\uff1a\\u8981\\u6c42\\u8c61\\u68cb\\u7684\\u4ef7\\u94b1\\uff0c\\u5c31\\u662f\\u6c42\\uff08 \\uff09\\u4e2a\\uff08 \\uff09\\u662f\\u591a\\u5c11\\u3002\\n\\uff08\\u5143\\uff09 8\\u00d74=32 \\u8df3\\u68cb\\uff1a 8 \\u5143 \\uff1f\\n\\u5143 \\u8c61\\u68cb\\uff1a \\u662f\\u8df3\\u68cb\\u76844 \\u500d\\u77e5\\u9053\\u4e86\\u2026\\u2026\\n\\u8981\\u89e3\\u51b3\\u7684\\u95ee\\u9898\\u662f\\u2026\\u2026\\n\\u4ece\\u5317\\u4eac\\u4e58\\u5750\\u9ad8\\u94c1\\u5230\\u6d4e\\u5357\\u5927\\u7ea6\\u9700\\u89812 \\u5c0f\\u65f6\\uff0c\\u5230\\u5e7f\\u5dde\\u7684\\u65f6\\u95f4\\u662f\\u5230\\u6d4e\\u5357\\u76844 \\u500d\\u3002\\n\\u4ece\\u5317\\u4eac\\u4e58\\u5750\\u9ad8\\u94c1\\u5230\\u5e7f\\u5dde\\u5927\\u7ea6\\u9700\\u8981\\u51e0\\u5c0f\\u65f6\\uff1f\\n\\uff081\\uff09 \\u6843\\u7684\\u4e2a\\u6570\\u662f\\u9999\\u8549\\u7684\\uff08 \\uff09\\u500d\\u3002\\n\\u82f9\\u679c\\u7684\\u4e2a\\u6570\\u662f\\u68a8\\u7684\\uff08 \\uff09\\u500d\\u3002\\n\\u957f\\u8df3\\u7ef3\\u7684\\u957f\\u5ea6\\u662f\\u77ed\\u8df3\\u7ef3\\u7684\\u51e0\\u500d\\uff1f\\n\\u957f\\u8df3\\u7ef3\\uff1a \\u77ed\\u8df3\\u7ef3\\uff1a\\n\\uff082\\uff09\\u8bf7\\u7ed9\\u7b2c\\u4e8c\\u884c\\u7684\\u6d82\\u4e0a\\u4e24\\u79cd\\u4e0d\\u540c\\u7684\\u989c\\u8272\\u3002\\n\\u518d\\u6839\\u636e\\u6d82\\u8272\\u7ed3\\u679c\\uff0c\\u63d0\\u51fa\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u3002\\n\\uff081\\uff09\\u7b2c\\u4e00\\u884c \\u7684\\u4e2a\\u6570\\u662f \\u7684\\u51e0\\u500d\\uff1f\\n\\uff081\\uff09\\u67095\\u53ea\\u8774\\u8776\\uff0c\\u873b\\u8713\\u7684\\u53ea\\u6570\\u662f\\u8774\\u8776\\u76844\\u500d\\u3002\\n\\u873b\\u8713\\u6709\\u591a\\u5c11\\u53ea\\uff1f\\n\\uff082\\uff09\\u6bcf\\u5305\\u997c\\u5e728\\u5143\\uff0c\\u6bcf\\u5757\\u5de7\\u514b\\u529b\\u7684\\u4ef7\\u94b1\\u662f\\u997c\\u5e72\\u76843\\u500d\\u3002\\n\\u6bcf\\u5757\\u5de7\\u514b\\u529b\\u591a\\u5c11\\u5143\\uff1f\\n\\uff083\\uff09 \\u67093\\u53ea\\u6bcd\\u9e21\\uff0c\\u5c0f\\u9e21\\u7684\\u53ea\\u6570\\u662f\\u6bcd\\u9e21\\u76845\\u500d\\u3002\\n\\u5c0f\\u9e21\\u6709\\u591a\\u5c11\\u53ea\\uff1f\\n\\u540c\\u5b66\\u4eec\\u4e00\\u8d77\\u8e22\\u6bfd\\u5b50\\u3002\\n\\u5c0f\\u7ea2\\u8e22\\u4e8618\\u4e2a\\uff0c\\u5c0f\\u4eae\\u8e22\\u4e863\\u4e2a\\u3002\\n\\uff081\\uff09\\u5c0f\\u7ea2\\u8e22\\u7684\\u4e2a\\u6570\\u662f\\u5c0f\\u4eae\\u7684\\u51e0\\u500d\\uff1f\\n\\uff082\\uff09\\u5c0f\\u660e\\u8e22\\u7684\\u4e2a\\u6570\\u662f\\u5c0f\\u4eae\\u76842\\u500d\\u3002\\n\\u5c0f\\u660e\\u8e22\\u4e86\\u51e0\\u4e2a\\uff1f\\n\\uff083\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\uff081\\uff09\\u674e\\u5976\\u5976\\u517b\\u4e866\\u53ea\\u9e45\\uff0c\\u517b\\u7684\\u9e2d\\u7684\\u53ea\\u6570\\u662f\\u9e45\\u76847\\u500d\\u3002\\n\\u674e\\u5976\\u5976\\u517b\\u4e86\\u591a\\u5c11\\u53ea\\u9e2d\\uff1f\\n\\uff082\\uff09\\u674e\\u5976\\u5976\\u517b\\u4e866\\u53ea\\u9e45\\uff0c42\\u53ea\\u9e2d\\u3002\\n\\u9e2d\\u7684\\u53ea\\u6570\\u662f\\u9e45\\u7684\\u51e0\\u500d\\uff1f\\n\\uff1f\\n\\uff082\\uff09 2\\u7c73 1\\u7c73 \\uff1f\\n\\u7c73 = \\uff08 \\uff09 = \\uff08 \\uff09 \\u6839\\u636e\\u56fe\\u610f\\u5217\\u7b97\\u5f0f\\u3002\\n\\uff081\\uff09\\u5c0f\\u9e7f\\u7684\\u53ea\\u6570\\u662f\\u5c0f\\u7334\\u7684\\u51e0\\u500d\\uff1f\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n= 24 \\u53ea 18 \\u53ea 8 \\u53ea 6 \\u53ea\\u5c0f\\u4e3d\\u4eca\\u5e746\\u5c81\\uff0c\\u7238\\u7238\\u7684\\u5e74\\u9f84\\u662f\\u5979\\u76846\\u500d\\u3002\\n\\uff081\\uff09\\u7238\\u7238\\u4eca\\u5e74\\u591a\\u5c11\\u5c81\\uff1f\\n\\uff082\\uff09\\u53bb\\u5e74\\u7238\\u7238\\u7684\\u5e74\\u9f84\\u662f\\u5c0f\\u4e3d\\u7684\\u51e0\\u500d\\uff1f\\n\\u67098\\u9897\\u9ec4\\u73e0\\u5b50\\uff0c\\u7ea2\\u73e0\\u5b50\\u7684\\u6570\\u91cf\\u6bd4\\u9ec4\\u73e0\\u5b50\\u76846\\u500d\\u591a6\\u9897\\u3002\\n\\uff081\\uff09\\u7ea2\\u73e0\\u5b50\\u6709\\u591a\\u5c11\\u9897\\uff1f\\n\\uff082\\uff09 \\u7ea2\\u73e0\\u5b50\\u7684\\u6570\\u91cf\\u4e0d\\u53d8\\uff0c\\u8981\\u4f7f\\u7ea2\\u73e0\\u5b50\\u7684\\u6570\\u91cf\\u662f\\u9ec4\\u73e0\\u5b50\\u76846\\u500d\\uff0c \\u9700\\u8981\\u589e\\u52a0\\u51e0\\u9897\\u9ec4\\u73e0\\u5b50\\uff1f\\n\\u718a\\u5988\\u5988\\u539f\\u6765\\u6709\\u591a\\u5c11\\u6839\\u7389\\u7c73\\uff1f\\n\\u6211\\u67095 \\u6839\\u7389\\u7c73\\u3002\\n\\u628a\\u6211\\u7684\\u7389\\u7c73\\u7ed9\\u4f603 \\u6839\\u540e\\uff0c\\u6211\\u7684\\u7389\\u7c73\\u6839\\u6570\\u662f\\u4f60\\u76842 \\u500d\\u3002\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a \\u6211\\u77e5\\u9053\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u8868\\u793a\\u4ec0\\u4e48\\u610f\\u601d\\u3002\\n\\u4e00\\u79cd\\u7ec6\\u83cc\\uff0c\\u6bcf\\u8fc71 \\u5206 \\u949f\\uff0c\\u5c31\\u7531\\u539f\\u6765\\u76841 \\u4e2a\\u53d8\\u62102\\u4e2a\\u3002\\n\\u7ecf\\u8fc73\\u5206\\u949f\\uff0c \\u8fd9\\u79cd\\u7ec6\\u83cc\\u7684\\u6570\\u91cf\\u662f\\u539f\\u6765\\u7684\\u51e0\\u500d\\uff1f\\n1 \\u5206\\u949f 1 \\u5206\\u949f 1 \\u5206\\u949f\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570 1.\\u2005\\u53e3\\u7b97\\u4e58\\u6cd5\\u4f60\\u80fd\\u63d0\\u51fa\\u7528\\u4e58\\u6cd5\\u89e3\\u51b3\\u7684\\u6570\\u5b66\\u95ee\\u9898\\u5417\\uff1f\\n\\u9879\\u76ee\\u540d\\u79f0\\u4ef7\\u683c\\u65cb\\u8f6c\\u6728\\u9a6c 8 \\u5143 \\u6fc0\\u6d41\\u52c7\\u8fdb 10 \\u5143 \\u78b0\\u78b0\\u8f66 12 \\u5143 \\u8fc7\\u5c71\\u8f66 20 \\u5143 \\u53e3\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u8bf4\\u8bf4\\u4f60\\u662f\\u600e\\u6837\\u60f3\\u7684\\u3002\\n20\\u00d7 7= 200\\u00d7 7= 700\\u00d7 2= \\u5750\\u8fc7\\u5c71\\u8f66\\u6bcf\\u4eba20 \\u5143\\uff0c3\\n\\u4eba\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff1a200\\u00d7 3= 20\\u00d7 3= 21\\u00d7 4= 23\\u00d7 2= 32\\u00d7 3= \\u5750\\u78b0\\u78b0\\u8f66\\u6bcf\\u4eba12 \\u5143\\uff0c3\\n\\u4eba\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff1a12\\u00d7 4= 10\\u00d7 3=30\\n2 \\u00d7 3=6\\n30+6=36\\n\\u6211\\u662f\\u8fd9\\u6837\\u7b97\\u7684\\u3002\\n\\u4e00\\u8f86\\u513f\\u7ae5\\u4e09\\u8f6e\\u8f66\\u7684\\u4ef7\\u94b1\\u662f90 \\u5143\\u3002\\n\\u5e7c\\u513f\\u56ed\\u4e70\\u4e864 \\u8f86\\uff0c\\u4e00\\u5171\\u7528\\u4e86\\u591a\\u5c11\\u94b1\\uff1f\\n\\u53e3\\u7b97\\u3002\\n13\\u00d7 2= 34\\u00d7 2= 33\\u00d7 2= 21\\u00d7 2= 12\\u00d7 2= 42\\u00d7 2= 22\\u00d7 3= 23\\u00d7 3= 21\\u00d7 3= 31\\u00d7 3= 43\\u00d7 2= 22\\u00d7 2=\\n\\uff081\\uff09 4\\u7b52\\u7fbd\\u6bdb\\u7403\\u4e00\\u5171\\u591a\\u5c11\\u53ea\\uff1f\\n\\uff082\\uff09\\u4e00\\u53ea\\u7fbd\\u6bdb\\u74033\\u5143\\uff0c\\u4e00\\u7b52\\u591a\\u5c11\\u94b1\\uff1f\\n12 \\u53ea \\u00d7 4 2000 \\u7528\\u4e00\\u4f4d\\u6570\\u4e58\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u7684\\u6570\\uff0c\\u600e\\u6837\\u8ba1\\u7b97\\u7b80\\u4fbf\\uff1f\\n\\u00d7 9 \\u679c\\u852c\\u5e97\\u8fd0\\u67656\\u7b50\\u897f\\u7ea2\\u67ff\\u3001 5\\u7b50\\u9ec4\\u74dc\\u3002\\n\\uff081\\uff09\\u4e00\\u5171\\u8fd0\\u6765\\u591a\\u5c11\\u5343\\u514b\\u897f\\u7ea2\\u67ff\\uff1f\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u897f\\u7ea2\\u67ff\\u6bcf\\u7b5020\\u5343\\u514b\\uff0c \\u9ec4\\u74dc\\u6bcf\\u7b5030 \\u5343\\u514b\\u3002\\n\\u4e00\\u74f6\\u77ff\\u6cc9\\u6c342 \\u5143\\uff0c\\u4e7024\\u74f6\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\u96e8\\u71d5\\u6bcf\\u5c0f\\u65f6\\u98de\\u884c\\u7684\\u8ddd\\u79bb\\u662f\\u91ce\\u5154\\u6bcf\\u5c0f\\u65f6\\u5954\\u8dd1\\u8ddd\\u79bb\\u76844 \\u500d\\u3002\\n\\u6bcf\\u5c0f\\u65f6\\u8dd140 \\u5343\\u7c73\\u6bcf\\u5c0f\\u65f6\\u98de\\uff08 \\uff09\\u5343\\u7c73\\u4e58\\u6570\\u4e58\\u6570\\u79ef\\u6821\\u56ed\\u91cc\\u5171\\u683d\\u4e8621 \\u68f5\\u69d0\\u6811\\uff0c\\u683d\\u7684\\u6768\\u6811\\u6bd4\\u69d0\\u6811\\u76842 \\u500d\\u591a5 \\u68f5\\u3002\\n\\u683d\\u4e86\\u591a\\u5c11\\u68f5\\u6768\\u6811\\uff1f\\n\\u5c0f\\u519b\\u6bcf\\u4e2a\\u6708\\u651220 \\u5143\\u96f6\\u82b1\\u94b1\\uff0c\\u8bf7\\u586b\\u5199\\u4e0b\\u8868\\u3002\\n1 \\u4e2a\\u6708 2 \\u4e2a\\u6708 3 \\u4e2a\\u6708 4 \\u4e2a\\u6708 5 \\u4e2a\\u6708 6 \\u4e2a\\u6708 20 \\u5143 \\u6574\\u5341\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u4e14\\u79ef\\u662f240 \\u7684\\u4e58\\u6cd5\\u7b97\\u5f0f\\uff0c\\u4f60\\u80fd\\u5199\\u51fa\\u591a\\u5c11\\u4e2a\\uff1f\\n\\u6c42\\u79ef\\u662f240 \\u7684\\u7b97\\u5f0f\\uff0c\\u53ef\\u4ee5\\u5148\\u60f3\\u54ea\\u4e24\\u4e2a\\u6570\\u7684\\u79ef\\u662f24\\u3002\\n\\u56db\\u516d\\u4e8c\\u5341\\u56db 7\\u00d7 8+6 20\\u00d7 3+98 2000\\u00d7 4+1980 4\\u00d7 6+6 70\\u00d7 9-120 \\uff08406-385\\uff09\\u00d7 3 \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u652f\\u5f69\\u7b14\\uff1f\\n\\u4f60\\u80fd\\u8bf4\\u8bf4\\u4e58\\u7684\\u987a\\u5e8f\\u5417\\uff1f\\n2.\\u7b14\\u7b97\\u4e58\\u6cd5\\u8fd8\\u53ef\\u4ee5\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u6211\\u8fd9\\u6837\\u7b97\\u3002\\n\\u6211\\u7528\\u53e3\\u7b97\\u3002\\n\\u4e00\\u5957\\u8fde\\u73af\\u753b16\\u672c\\uff0c \\u738b\\u8001\\u5e08\\u4e00\\u5171\\u4e70\\u4e86\\u591a\\u5c11\\u672c\\u8fde\\u73af\\u753b\\uff1f\\n16\\u00d7 3= 2\\n7 \\u00d7 5 1 \\u00d7 4 2 1 \\u00d7 5 1 2 \\u00d7 \\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u6211\\u4e703\\u5957\\u3002\\n1 8 1 6 \\u00d7 3 0 4 8 6 \\u00d7 3 \\u5341\\u4f4d\\u4e0a\\u76844\\u662f\\u600e\\u6837\\u5f97\\u6765\\u7684\\uff1f\\n\\u00d7 4 8 1 6 \\u00d7 9\\u7bb1\\u996e\\u6599\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u74f6\\uff1f\\n\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u5c0f\\u7ec4\\u8ba8\\u8bba\\uff1a\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u4e58\\u6cd5\\u600e\\u6837\\u8ba1\\u7b97\\uff1f\\n2 4 \\u00d7 20\\u00d7 9=180\\n30\\u00d7 9=270 \\u6bd420 \\u5927\\u6bd430 \\u5c0f\\n24\\u00d7 9 \\u7684\\u5f97\\u6570\\u5728180 \\u548c270 \\u4e4b\\u95f4\\u3002\\n10 \\u7bb1\\u662f240 \\u74f6\\uff0c9 \\u7bb1\\u4e00\\u5b9a\\u6bd4240 \\u74f6\\u5c11\\u3002\\n\\u54ea\\u4e00\\u4f4d\\u4e0a\\u4e58\\u5f97\\u7684\\u79ef\\u6ee1\\u51e0\\u5341\\uff0c\\u5c31\\u2026\\u2026\\n\\u4ece\\u4e2a\\u4f4d\\u8d77\\uff0c\\u7528\\u4e00\\u4f4d\\u6570\\u4f9d\\u6b21\\u4e58\\u591a\\u4f4d\\u6570\\u7684\\u6bcf\\u4e00\\u4f4d\\u3002\\n\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\uff081\\uff09\\u4e702\\u8f86\\u5c0f\\u6c7d\\u8f66\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff082\\uff09\\u5c0f\\u7ea2\\u4e702 \\u4e2a\\u5c0f\\u718a\\u4ed850 \\u5143\\uff0c\\u5e94\\u627e\\u56de\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff083\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n12\\u00d7 8 13\\u00d7 7 61\\u00d7 6 321\\u00d7 4 14\\u00d7 5 18\\u00d7 3 71\\u00d7 4 911 \\u00d7 6 \\u4e00\\u680b\\u697c\\u623f\\u5171\\u67096 \\u4e2a\\u5355\\u5143\\uff0c\\u6bcf\\u5355\\u5143\\u4f4f18 \\u6237\\u3002\\n\\u4e00\\u5171\\u53ef\\u4f4f\\u591a\\u5c11\\u6237\\uff1f\\n\\u5148\\u4f30\\u4e00\\u4f30\\uff0c\\u518d\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n36\\u00d7 7 48\\u00d7 6 59\\u00d7 8 72\\u00d7 4 27\\u00d7 9 313\\u00d7 5 499\\u00d7 3 824\\u00d7 5 \\u52a8\\u7269\\u56ed\\u6709\\u4e00\\u53ea\\u4e1c\\u5317\\u864e\\u91cd 213 \\u5343\\u514b\\uff0c\\u4e00\\u5934\\u91ce\\u725b\\u7684\\u4f53\\u91cd\\u662f\\u4e1c\\u5317\\u864e\\u76843 \\u500d\\u3002\\n\\u8fd9\\u5934\\u91ce\\u725b\\u6709\\u591a\\u91cd\\uff1f\\n14 \\u5143 23 \\u514332 \\u5143 \\u00d7 9 \\u00d7 6 \\u5c0f\\u73b2\\u4e0a\\u521d\\u4e2d\\u4e86\\uff0c\\u6bcf\\u5929\\u9a91\\u81ea\\u884c\\u8f66\\u4e0a\\u5b66\\u3002\\n\\u5979\\u6bcf\\u5206\\u949f\\u9a91\\u884c185 \\u7c73\\uff0c \\u4ece\\u5bb6\\u5230\\u5b66\\u6821\\u8981\\u9a91\\u884c7 \\u5206\\u949f\\u3002\\n\\u5c0f\\u73b2\\u5bb6\\u5230\\u5b66\\u6821\\u6709\\u591a\\u5c11\\u7c73\\uff1f\\n\\u00d7 \\u00d7 \\u00d7 \\u00d7 \\u4e0b\\u9762\\u7684\\u8ba1\\u7b97\\u6b63\\u786e\\u5417\\uff1f\\n\\u628a\\u9519\\u8bef\\u7684\\u6539\\u6b63\\u8fc7\\u6765\\u3002\\n\\u4e00\\u53ea\\u8eab\\u957f5\\u5398\\u7c73\\u7684\\u86b1\\uff08zhS\\uff09\\u8722\\uff08mDng\\uff09 \\u4e00\\u6b21\\u8df3\\u8dc3\\u7684\\u8ddd\\u79bb\\u662f\\u5b83\\u8eab\\u957f\\u768425\\u500d\\u3002\\n\\u8fd9\\u53ea\\u86b1\\u8722\\u4e00\\u6b21\\u80fd\\u8df3\\u591a\\u8fdc\\uff1f\\n\\u4f60\\u4e00\\u6b21\\u8df3\\u8fdc\\u7684\\u8ddd\\u79bb\\u80fd\\u8d85\\u8fc7\\u8fd9\\u53ea\\u86b1\\u8722\\u5417\\uff1f\\n\\u6bcf\\u540d\\u5b66\\u751f\\u53d16 \\u4e2a\\u7ec3\\u4e60\\u672c\\u3002\\n\\uff081\\uff09\\u73ed\\u670932 \\u540d\\u5b66\\u751f\\uff0c\\u4e00\\u5171\\u8981\\u53d1\\u591a\\u5c11\\u4e2a\\u7ec3\\u4e60\\u672c\\uff1f\\n\\uff081\\uff09\\u4e707 \\u53f0\\u98ce\\u6247\\uff0c\\u4e00\\u5171\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n24 \\u5143 36 \\u5143 65 \\u5143 78 \\u5143 12 \\u5143 \\u7535\\u5f71\\u9662\\u6709278 \\u4e2a\\u5ea7\\u4f4d\\uff0c\\u6bcf\\u5929\\u653e\\u66204 \\u573a\\u7535\\u5f71\\u3002\\n\\u6bcf\\u5929\\u6700\\u591a\\u80fd\\u6709\\u591a\\u5c11\\u4eba\\u770b\\u7535\\u5f71\\uff1f\\n\\u6839\\u636e\\u53d1\\u73b0\\u7684\\u89c4\\u5f8b\\uff0c\\u4f60\\u80fd\\u4e0d\\u8ba1\\u7b97\\u5c31\\u8bf4\\u51fa\\u6700\\u4e0b\\u9762\\u4e24\\u9053\\u7b97\\u5f0f\\u7684\\u79ef\\u5417\\uff1f\\n99\\u00d7 1=99\\n99\\u00d7 2=198\\n99\\u00d7 3=297\\n99\\u00d7 4=396\\n99\\u00d7 8= 99\\u00d7 9= \\u89c2\\u5bdf\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u4f60\\u80fd\\u53d1\\u73b0\\u4ec0\\u4e48\\u89c4\\u5f8b\\uff1f\\n\\u6839\\u636e\\u4e0b\\u9762\\u7684\\u7ebf\\u6bb5\\u56fe\\uff0c\\u4f60\\u80fd\\u60f3\\u5230\\u4ec0\\u4e48\\u5b9e\\u9645\\u95ee\\u9898\\uff1f\\n\\u8bf4\\u4e00\\u8bf4\\uff0c\\u518d\\u5217\\u5f0f\\u89e3\\u7b54\\u3002\\n\\uff1f\\n\\uff081\\uff09 \\uff1f\\n\\uff082\\uff09\\u7532\\uff1a \\u4e59\\uff1a 400 \\u540d\\u5b66\\u751f\\u4e587 \\u8f86\\u6c7d\\u8f66\\u53bb\\u90ca\\u6e38\\u3002\\n\\u524d6 \\u8f86\\u8f66\\u5404\\u575057 \\u540d\\u5b66\\u751f\\uff0c\\u7b2c 7\\u8f86\\u8f66\\u8981\\u5750\\u591a\\u5c11\\u540d\\u5b66\\u751f\\uff1f\\n\\u5b66\\u6821\\u7684\\u4e50\\u961f\\u6709\\u5973\\u751f18 \\u4eba\\uff0c\\u7537\\u751f17 \\u4eba\\u3002\\n\\u5408\\u5531\\u961f\\u7684\\u4eba\\u6570\\u662f\\u4e50\\u961f\\u76843 \\u500d\\uff0c\\u5408\\u5531\\u961f\\u6709\\u591a\\u5c11\\u4eba\\uff1f\\n4=4\\n4=0\\n7=0\\n0=0\\n0=0\\n0+0+0+0+0+0+0=0 \\uff08\\u4e2a\\uff09 \\uff08\\u4e2a\\uff09 0\\u00d7 7=0 \\uff08\\u4e2a\\uff09 7\\u00d7 0=0 \\u60f3\\u4e00\\u60f3\\uff1a 0\\u00d7 3= 9\\u00d7 0= 0\\u00d7 0= 0 \\u548c\\u4efb\\u4f55\\u6570\\u76f8\\u4e58\\u90fd\\u5f970\\u3002\\n\\u5728 \\u91cc\\u586b\\u4e0a\\u9002\\u5f53\\u7684\\u8fd0\\u7b97\\u7b26\\u53f7\\u3002\\n\\u53e3\\u7b97\\u3002\\n7\\u4e2a\\u76d8\\u5b50\\u91cc\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u4e2a\\u6843\\u5b50\\uff1f\\n\\u5c0f\\u7ea2\\u7528\\u52a0\\u6cd5\\u7b97\\uff1a \\u5c0f\\u660e\\u7528\\u4e58\\u6cd5\\u7b97\\uff1a \\u8fd0\\u52a8\\u573a\\u7684\\u770b\\u53f0\\u5206\\u4e3a8 \\u4e2a\\u533a\\uff0c\\u6bcf\\u4e2a\\u533a\\u6709604 \\u4e2a\\u5ea7\\u4f4d\\u3002\\n\\u8fd0\\u52a8\\u573a\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u4e2a\\u5ea7\\u4f4d\\uff1f\\n\\u628a\\u4e58\\u5f97\\u7684\\u79ef\\u586b\\u5728\\u4e0b\\u9762\\u7684\\u7a7a\\u683c\\u91cc\\u3002\\n604\\u00d7 8= \\u8fd8\\u53ef\\u4ee5\\u8fd9\\u6837\\u5199\\uff1a 2 8 0 8 4\\n420\\u00d7 6 370\\u00d7 5 130\\u00d7 9 260\\u00d7 7\\u5b66\\u6821\\u56fe\\u4e66\\u5ba4\\u4e70\\u4e863 \\u5957\\u79d1\\u666e\\u4e1b\\u4e66\\uff0c\\u6bcf\\u5957280 \\u5143\\u3002\\n\\u4e00\\u5171\\u82b1\\u4e86\\u591a\\u5c11\\u94b1\\uff1f\\n600\\u00d7 8=4800\\uff0c\\u5e94\\u8be5\\u6bd44800 \\u4e2a\\u591a\\u4e00\\u4e9b\\u3002\\n\\u4f60\\u559c\\u6b22\\u54ea\\u4e00\\u79cd\\u5199\\u6cd5\\uff1f\\n6 0 4 \\u00d7 \\u5341\\u4f4d\\u4e0a\\u5199\\u51e0\\uff1f\\n\\u4f60\\u80fd\\u5f88\\u5feb\\u8bf4\\u51fa\\u4e0b\\u9762\\u4e24\\u4e2a\\u7b97\\u5f0f\\u54ea\\u4e2a\\u5f97\\u6570\\u5927\\u5417\\uff1f\\n1+2+3+4+5+6+7+8+9+0 1\\u00d7 2\\u00d7 3\\u00d7 4\\u00d7 5\\u00d7 6\\u00d7 7\\u00d7 8\\u00d7 9\\u00d7 0 708\\u00d7 3 607\\u00d7 5 309\\u00d7 4 502\\u00d7 3 109\\u00d7 7 406\\u00d7 6 \\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u6bcf\\u4e2a\\u65b9\\u9635\\u6709108 \\u540d\\u5b66\\u751f\\uff0c3\\u4e2a\\u65b9\\u9635\\u5171\\u6709\\u591a\\u5c11\\u540d\\u5b66\\u751f\\uff1f\\n505 \\u5343\\u514b \\uff08 \\uff09\\u5343\\u514b\\u6211\\u7684\\u4f53\\u91cd\\u662f\\u4f60\\u76848\\u500d\\u3002\\n\\u4e00\\u6761\\u8695\\u5410\\u7684\\u4e1d\\u5927\\u7ea6\\u957f1500 \\u7c73\\u3002\\n6\\u6761\\u8695\\u5171\\u5410\\u4e1d\\u7ea6\\u591a\\u5c11\\u7c73\\uff1f\\n\\u00d7 4 \\u00d7 3 \\u5218\\u53d4\\u53d4\\u6bcf\\u5c0f\\u65f6\\u68c0\\u6d4b230 \\u4e2a\\u96f6\\u4ef6\\uff0c\\u4ed6\\u6bcf\\u5929\\u5de5\\u4f5c8 \\u5c0f\\u65f6\\uff0c\\u4e00\\u5929\\u5171\\u68c0\\u6d4b\\u591a\\u5c11\\u4e2a\\u96f6\\u4ef6\\uff1f\\n\\u5728\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u6570\\u3002\\n981+982+983+984+985+986+987 =984\\u00d7 = \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u4f60\\u6709\\u4ec0\\u4e48\\u53d1\\u73b0\\uff1f\\n210\\u00d7 3= 340\\u00d7 2= 40\\u00d7 7= 21\\u00d7 3= 34\\u00d7 2= 4\\u00d7 7= 400\\u00d7 7= 2100\\u00d7 3= 3400\\u00d7 2= 8032 \\u00d7 \\u00d7 \\u00d7 \\u4e0b\\u9762\\u7684\\u8ba1\\u7b97\\u6b63\\u786e\\u5417\\uff1f\\n\\u628a\\u9519\\u8bef\\u7684\\u6539\\u6b63\\u8fc7\\u6765\\u3002\\n640\\u00d7 2 450\\u00d7 6 380\\u00d7 5 460\\u00d7 7 \\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002\\n\\u690d\\u7269\\u56ed\\u95e8\\u7968\\u6bcf\\u4eba8 \\u5143\\u3002\\n\\uff081\\uff09\\u73ed\\u670929\\u4eba\\u53bb\\u53c2\\u89c2\\uff0c \\u5e26250\\u5143\\u4e70\\u95e8\\u7968\\u591f\\u5417\\uff1f\\n\\u9648\\u4f2f\\u4f2f\\u5bb6\\u4e00\\u5171\\u6458\\u4e86180 \\u5343\\u514b\\u82f9\\u679c\\u3002\\n\\u4e00\\u4e2a\\u7bb1\\u5b50\\u6700\\u591a\\u80fd\\u88c56 \\u5343\\u514b\\uff0c 32 \\u4e2a\\u7bb1\\u5b50\\u80fd\\u88c5\\u4e0b\\u8fd9\\u4e9b\\u82f9\\u679c\\u5417\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff1a\\u5982\\u679c92 \\u4eba\\u53c2\\u89c2\\uff0c\\u5e26700\\u5143\\u4e70\\u95e8\\u7968\\u591f\\u5417\\uff1f\\n800 \\u5143\\u5462\\uff1f\\n\\u77e5\\u9053\\u4e86\\u2026\\u2026\\n\\u8981\\u89e3\\u51b3\\u7684\\u95ee\\u9898\\u662f\\u2026\\u2026\\n\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3 29\\u00d7 8 240\\uff08\\u5143\\uff09 \\u63a5\\u8fd130 \\u7ea6\\u7b49\\u53f7 \\u2248 \\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u7b54\\uff1a\\u5e26250\\u5143\\u4e70\\u95e8\\u7968\\u591f\\u4e86\\u3002\\n\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\n\\u6211\\u76f4\\u63a5\\u7b9729\\u00d7 8\\u3002\\n30\\u4eba\\u4e70\\u95e8\\u7968\\u9700\\u8981240 \\u5143\\uff0c\\u6240\\u4ee5 29\\u4eba\\u4e70\\u95e8\\u7968250 \\u5143\\u80af\\u5b9a\\u591f\\u4e86\\u3002\\n\\u53ef\\u4ee5\\u4f30\\u4e00\\u4f30\\u3002\\n29<30\\uff0c 30\\u00d7 8=240\\uff0c29\\u00d7 8<240\\u2026\\u2026\\n8\\u5143/\\u4eba\\u95e8\\u7968\\u5988\\u5988\\u4e703 \\u4e2a\\u7897\\u7528\\u4e8618 \\u5143\\u3002\\n\\u5982\\u679c\\u4e708 \\u4e2a\\u540c\\u6837\\u7684\\u7897\\uff0c\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\u7b54\\uff1a\\u9700\\u898148 \\u5143\\u3002\\n\\u60f3\\u4e00\\u60f3\\uff1a18\\u5143\\u53ef\\u4ee5\\u4e703 \\u4e2a\\u7897\\uff0c30\\u5143\\u53ef\\u4ee5\\u4e70\\u51e0\\u4e2a\\u540c\\u6837\\u7684\\u7897\\uff1f\\n\\u5c0f\\u7ea2\\u8bfb\\u4e00\\u672c\\u6545\\u4e8b\\u4e66\\uff0c3\\u5929\\u8bfb\\u4e8624\\u9875\\u3002\\n\\uff081\\uff09\\u7167\\u8fd9\\u79cd\\u901f\\u5ea6\\uff0c7\\u5929\\u53ef\\u4ee5\\u8bfb\\u591a\\u5c11\\u9875\\uff1f\\n\\uff082\\uff09\\u7167\\u8fd9\\u79cd\\u901f\\u5ea6\\uff0c\\u5168\\u4e6664\\u9875\\uff0c\\u51e0\\u5929\\u53ef\\u4ee5\\u8bfb\\u5b8c\\uff1f\\n18 \\u5143 \\uff1f\\n\\u5143\\u6c42\\u4e708\\u4e2a\\u540c\\u6837\\u7684\\u7897\\u7528\\u591a\\u5c11\\u94b1\\uff0c\\u8981\\u5148\\u7b97\\u4ec0\\u4e48\\uff1f\\n\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d 18\\u00f7 3=6\\n6\\u00d7 8=48 \\uff08\\u5143\\uff09 \\uff08\\u5143\\uff09 18\\u00f7 3\\u00d7 8 \\uff08\\u5143\\uff09 =6\\u00d7 8 =48\\n\\u6211\\u5217\\u7684\\u662f\\u7efc\\u5408\\u7b97\\u5f0f\\u3002\\n\\u6211\\u753b\\u56fe\\u6765\\u8868\\u793a\\u3002\\n\\u5148\\u7b971\\u4e2a\\u7897\\u591a\\u5c11\\u94b1\\uff0c \\u518d\\u7b978\\u4e2a\\u7897\\u591a\\u5c11\\u94b1\\u3002\\n8 \\u4e2a\\u789748 \\u5143\\uff0c48\\u00f7 8=6\\uff0c\\u4e00\\u4e2a\\u78976 \\u5143\\uff0c3 \\u4e2a\\u789718 \\u5143\\u3002\\n\\u5bf9\\u4e86\\uff01\\n6 \\u5143\\u4e00\\u4e2a\\u7684\\u7897\\uff0c\\u5988\\u5988\\u4e70\\u4e866 \\u4e2a\\u3002\\n\\u7528\\u8fd9\\u4e9b\\u94b1\\u4e709 \\u5143\\u4e00\\u4e2a\\u7684\\u7897\\uff0c \\u53ef\\u4ee5\\u4e70\\u51e0\\u4e2a\\uff1f\\n\\u7b54\\uff1a\\u53ef\\u4ee5\\u4e704 \\u4e2a\\u3002\\n\\u5c0f\\u4eae\\u8bfb\\u4e00\\u672c\\u4e66\\uff0c\\u6bcf\\u5929\\u8bfb6\\u9875\\uff0c4\\u5929\\u53ef\\u4ee5\\u8bfb\\u5b8c\\u3002\\n\\uff081\\uff09\\u5982\\u679c\\u6bcf\\u5929\\u8bfb8\\u9875\\uff0c\\u51e0\\u5929\\u53ef\\u4ee5\\u8bfb\\u5b8c\\uff1f\\n\\uff082\\uff09\\u5982\\u679c\\u4ed63\\u5929\\u8bfb\\u5b8c\\u8fd9\\u672c\\u4e66\\uff0c\\u5e73\\u5747\\u6bcf\\u5929\\u8bfb\\u51e0\\u9875\\uff1f\\n\\u4f60\\u662f\\u600e\\u6837\\u89e3\\u7b54\\u7684\\uff1f\\n6 \\u4e2a \\uff1f\\n\\u4e2a 6 \\u5143 9 \\u5143 \\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d 6\\u00d7 6\\u00f7 9 \\uff08\\u4e2a\\uff09 =36\\u00f7 9 =4\\n6\\u00d7 6=36\\uff08\\u5143\\uff09 36\\u00f7 9=4\\uff08\\u4e2a\\uff09 \\u6211\\u753b\\u7ebf\\u6bb5\\u56fe\\u6765\\u8868\\u793a\\u3002\\n\\u6211\\u5217\\u7684\\u662f\\u7efc\\u5408\\u7b97\\u5f0f\\u3002\\n\\u53ef\\u4ee5\\u5148\\u7b97\\u51fa\\u603b\\u94b1\\u6570\\uff0c \\u518d\\u7b97\\u2026\\u2026\\n4 \\u4e2a9 \\u5143\\u7684\\u7897\\u548c6 \\u4e2a6 \\u5143 \\u7684\\u7897\\u603b\\u94b1\\u6570\\u4e00\\u6837\\u3002\\n\\u5bf9\\u4e86\\uff01\\n\\u5148\\u4f30\\u4e00\\u4f30\\uff0c\\u518d\\u8ba1\\u7b97\\u3002\\n76\\u00d7 9 432\\u00d7 2 246\\u00d7 4 106\\u00d7 5 305\\u00d7 8 490\\u00d7 4 503\\u00d7 7 123\\u00d7 3 129\\u00d7 3 \\u5f20\\u5927\\u7237\\u5bb6\\u7684\\u7a3b\\u8c37\\u5927\\u7ea6\\u6709\\u591a\\u5c11\\u5343\\u514b\\uff1f\\n59 kg 63 kg 62 kg 60 kg 57 kg 58 kg 62 kg 58 kg \\u4e00\\u7bc7\\u6587\\u7ae0500 \\u5b57\\uff0c\\u4e01\\u53d4\\u53d4\\u5e73\\u5747\\u6bcf\\u5206\\u949f\\u5f55\\u516578 \\u4e2a\\u5b57\\uff0c6 \\u5206\\u949f\\u80fd\\u5f55\\u5b8c\\u5417\\uff1f\\n\\uff081\\uff09\\u4e704 \\u4e2a\\u8db3\\u7403\\uff0c\\u9700\\u8981\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff082\\uff09\\u4e708 \\u4e2a\\u7bee\\u7403\\uff0c500 \\u5143\\u591f\\u5417\\uff1f\\n\\uff083\\uff09\\u4e705 \\u4e2a\\u6392\\u7403\\uff0c\\u4ed8\\u4e86200 \\u5143\\uff0c\\u5e94\\u627e\\u56de\\u591a\\u5c11\\u94b1\\uff1f\\n\\u5b9e\\u9a8c\\u5c0f\\u5b66417 \\u540d\\u5e08\\u751f\\u4e58\\u8f66\\u53bb\\u53c2\\u89c2\\u535a\\u7269\\u9986\\u3002\\n\\u6bcf\\u8f86\\u8f66\\u9650\\u4e5849 \\u4eba\\uff0c 8 \\u8f86\\u8f66\\u591f\\u5417\\uff1f\\n\\u9650\\u4e58\\u4eba\\u6570\\u91cc\\u5305\\u62ec\\u53f8\\u673a\\u3002\\n34 \\u5143 46 \\u5143 58 \\u5143 8\\u7bb1\\u871c\\u8702\\u53ef\\u4ee5\\u917f48 \\u5343\\u514b\\u8702\\u871c\\u3002\\n\\u7167\\u8fd9\\u6837\\u8ba1\\u7b97\\uff0c24\\u7bb1\\u871c\\u8702\\u53ef\\u4ee5\\u917f\\u591a\\u5c11\\u5343\\u514b\\u8702\\u871c\\uff1f\\n\\u8c46\\u8150\\u574a\\u75285 \\u5343\\u514b\\u9ec4\\u8c46\\u505a\\u51fa20 \\u5343\\u514b\\u8c46\\u8150\\u3002\\n\\u7167\\u8fd9\\u6837\\u8ba1\\u7b97\\uff0c\\u752875\\u5343\\u514b\\u9ec4\\u8c46\\u53ef\\u4ee5\\u505a\\u51fa\\u591a\\u5c11\\u5343\\u514b\\u8c46\\u8150\\uff1f\\n\\u5148\\u4f30\\u4e00\\u4f30\\uff0c\\u518d\\u8ba1\\u7b97\\u3002\\n189\\u00d7 6 404\\u00d7 8 82\\u00d7 3 309\\u00d7 6 514\\u00d7 4 890\\u00d7 7 720\\u00d7 5 665\\u00d7 9 \\u5c0f\\u4e3d\\u7528\\u5c0f\\u68d2\\u6446\\u4e868 \\u4e2a\\u4e09\\u89d2\\u5f62\\u3002\\n\\u5982\\u679c\\u7528\\u8fd9\\u4e9b\\u5c0f\\u68d2\\u6446\\u6b63\\u65b9\\u5f62\\uff0c\\u53ef\\u4ee5\\u6446\\u591a\\u5c11\\u4e2a\\uff1f\\n\\uff08\\u56fe\\u5f62\\u7684\\u8fb9\\u4e0d\\u80fd\\u91cd\\u5408\\u3002\\uff09\\u4e702 \\u4e2a\\u6587\\u5177\\u76d2\\u8981\\u752818 \\u5143\\u3002\\n\\u7167\\u8fd9\\u6837\\u7684\\u4ef7\\u683c\\uff0c\\u586b\\u5199\\u4e0b\\u8868\\u3002\\n\\u4e2a\\u6570\\u603b\\u4ef7/ \\u5143 \\u628a\\u7535\\u710a\\u8f66\\u95f4\\u7684\\u5de5\\u4eba\\u5e08\\u5085\\u5206\\u6210 6 \\u7ec4\\uff0c\\u6bcf\\u7ec46 \\u4eba\\u3002\\n\\u5982\\u679c\\u6bcf\\u7ec4 9 \\u4eba\\uff0c\\u53ef\\u4ee5\\u5206\\u6210\\u51e0\\u7ec4\\uff1f\\n\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u8bf4\\u4e00\\u8bf4\\u4e58\\u7684\\u987a\\u5e8f\\u3002\\n\\u9009\\u62e9\\u5408\\u9002\\u7684\\u65b9\\u6cd5\\u89e3\\u51b3\\u4e0b\\u9762\\u7684\\u95ee\\u9898\\u3002\\n\\uff081\\uff09\\u5b66\\u6821\\u65b0\\u4e70\\u6765200\\u5957\\u8bfe\\u684c\\u6905\\uff0c\\u6bcf\\u5957\\u8bfe\\u684c\\u6905\\u57502\\u4e2a\\u5b66\\u751f\\uff0c\\u4e00\\u5171\\u53ef\\u4ee5\\u5750\\u591a\\u5c11\\u4e2a\\u5b66\\u751f\\uff1f\\n\\uff082\\uff09\\u9633\\u5149\\u5c0f\\u5b66\\u6bcf\\u4e2a\\u5e74\\u7ea7\\u90fd\\u6709136\\u4e2a\\u5b66\\u751f\\uff0c\\u5168\\u68216\\u4e2a\\u5e74\\u7ea7\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u4e2a\\u5b66\\u751f\\uff1f\\n\\uff083\\uff09\\u5c0f\\u519b\\u5bb6\\u8ddd\\u5b66\\u6821400\\u7c73\\uff0c\\u4ed6\\u6bcf\\u5206\\u949f\\u8d7065\\u7c73\\u3002\\n\\u4ece\\u5bb6\\u5230\\u5b66\\u68217\\u5206\\u949f\\u80fd\\u8d70\\u5230\\u5417\\uff1f\\n7 9 \\u00d7 4 2 6 \\u00d7 2 0 5 \\u00d7 3 8 0 \\u00d7 \\u7b2c\\u4e00\\u4e2a\\u95ee\\u9898\\u8ba1\\u7b97200\\u00d7 2\\uff0c\\u53ef\\u4ee5\\u53e3\\u7b97\\u51fa\\u6765\\u3002\\n\\u7b2c\\u4e8c\\u4e2a\\u95ee\\u9898\\u8ba1\\u7b976 \\u4e2a\\u5e74\\u7ea7\\u7684\\u5b66\\u751f\\u6570\\u662f136\\u00d7 6\\uff0c\\u7528\\u7b14\\u7b97\\u4e0d\\u5bb9\\u6613\\u51fa\\u9519\\u3002\\n\\u7b2c\\u4e09\\u4e2a\\u95ee\\u9898\\u53ef\\u4ee5\\u7528\\u4f30\\u7b97\\u3002\\n65\\u00d7 7 \\u7684\\u7ed3\\u679c\\u80af\\u5b9a\\u6bd4400 \\u5927\\uff0c\\u6240\\u4ee5\\u80fd\\u8d70\\u5230\\u3002\\n1\\u00d7 9+2=11\\n12\\u00d7 9+3=111\\n123\\u00d7 9+4=1111 \\u00d7 9+ =11111 =111111 =1111111 =11111111 \\u00d7 9+ \\u00d7 9+ \\u00d7 9+ \\u00d7 9+ =111111111 \\u4f60\\u80fd\\u53d1\\u73b0\\u4ec0\\u4e48\\u89c4\\u5f8b\\uff1f\\n\\u5728\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u6570\\u3002\\n\\u53e3\\u7b97\\u3002\\n60\\u00d7 5= 700\\u00d7 6= 24\\u00d7 2= 32\\u00d7 3= 56\\u00f7 7= 34+8= 92-6= 3000\\u00d7 3= 6 \\u5206=\\uff08 \\uff09\\u79d2 9 \\u5343\\u7c73-4 \\u5343\\u7c73=\\uff08 \\uff09\\u7c73 3 \\u65f615 \\u5206=\\uff08 \\uff09\\u5206 2 \\u5428-5 \\u5343\\u514b=\\uff08 \\uff09\\u5343\\u514b\\u628a3 \\u672c\\u76f8\\u540c\\u7684\\u4e66\\u645e\\u8d77\\u6765\\uff0c\\u9ad8\\u5ea6\\u662f18 \\u6beb\\u7c73\\u3002\\n\\u5982\\u679c\\u628a30 \\u672c\\u8fd9\\u6837\\u7684\\u4e66\\u645e\\u8d77\\u6765\\uff0c\\u9ad8\\u5ea6\\u662f\\u591a\\u5c11\\uff1f\\n\\u5148\\u60f3\\u4e00\\u60f3\\u7b2c\\u4e00\\u884c\\u7684\\u6570\\u600e\\u6837\\u8ba1\\u7b97\\u624d\\u80fd\\u5f97\\u5230\\u7b2c\\u4e8c\\u884c\\u7684\\u6570\\uff0c\\u518d\\u628a\\u8868\\u586b\\u5b8c\\u6574\\u3002\\n\\u4e00\\u6240\\u5e0c\\u671b\\u5c0f\\u5b66\\u6536\\u5230\\u4e00\\u6279\\u6350\\u8d60\\u7684\\u7535\\u8111\\u3002\\n\\u5982\\u679c\\u6bcf\\u73ed\\u52063 \\u53f0\\uff0c\\u6b63\\u597d\\u53ef\\u4ee5\\u5206\\u7ed915 \\u4e2a\\u73ed\\u3002\\n\\u5982\\u679c\\u6bcf\\u73ed\\u52065 \\u53f0\\uff0c\\u53ef\\u4ee5\\u5206\\u7ed9\\u51e0\\u4e2a\\u73ed\\uff1f\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6709\\u65f6\\u5019\\u4f30\\u7b97\\u4e5f\\u80fd\\u89e3\\u51b3\\u95ee\\u9898\\u3002\\n\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a 96\\u00d7 4 905\\u00d7 9 108\\u00d7 6 670\\u00d7 7 127\\u00d7 8 604\\u00d7 5 405\\u00d7 0 234\\u00d7 9 \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\u6570\\u5b57\\u7f16\\u7801\\u4f60\\u77e5\\u9053\\u90ae\\u653f\\u7f16\\u7801\\u548c\\u516c\\u6c11\\u8eab\\u4efd\\u53f7\\u7801\\u4e2d\\u7684\\u6570\\u5b57\\u6216\\u5b57\\u6bcd\\u8868\\u793a\\u7684\\u542b\\u4e49\\u5417\\uff1f\\n\\u90ae\\u653f\\u7f16\\u7801\\u7531\\u516d\\u4f4d\\u6570\\u5b57\\u7ec4\\u6210\\uff1a \\u524d\\u4e24\\u4f4d\\u8868\\u793a\\u7701\\uff08\\u81ea\\u6cbb\\u533a\\u3001\\u76f4\\u8f96\\u5e02\\uff09\\u7b2c\\u4e09\\u4f4d\\u8868\\u793a\\u90ae\\u533a\\u7b2c\\u56db\\u4f4d\\u8868\\u793a\\u53bf\\uff08\\u5e02\\uff09\\u6700\\u540e\\u4e24\\u4f4d\\u8868\\u793a\\u6295\\u9012\\u5c40\\uff08\\u6240\\uff09\\u3002\\n\\u6e56\\u5317\\u7701\\u8346\\u95e8\\u90ae\\u533a\\u6c99\\u6d0b\\u53bf\\u90ae\\u5c40\\u4e94\\u91cc\\u9547\\u652f\\u5c40\\u6295\\u9012\\u5c40\\u751f\\u6d3b\\u4e2d\\u8fd8\\u6709\\u54ea\\u4e9b\\u6570\\u5b57\\u7f16\\u7801\\uff1f\\n\\u4f60\\u77e5\\u9053\\u8fd9\\u4e9b\\u7f16\\u7801\\u5305\\u542b\\u7684\\u4fe1\\u606f\\u5417\\uff1f\\n\\u6211\\u53d1\\u73b0\\u516c\\u6c11\\u8eab\\u4efd\\u53f7\\u7801\\u4e2d 20140221 \\u662f\\u6211\\u7684\\u51fa\\u751f\\u65e5\\u671f\\u3002\\n\\u90ae\\u5c40\\u7684\\u53d4\\u53d4\\u963f\\u59e8\\u544a\\u8bc9\\u4e86\\u6211\\u4e00\\u4e9b\\u5173\\u4e8e\\u90ae\\u653f\\u7f16\\u7801\\u7684\\u4fe1\\u606f\\u3002\\n\\u8bd5\\u8bd5\\u770b\\uff0c\\u7ed9\\u5b66\\u6821\\u7684\\u6bcf\\u540d\\u5b66\\u751f\\u7f16\\u4e00\\u4e2a\\u5b66\\u53f7\\u3002\\n\\u59d3\\u540d\\u5e74\\u7ea7\\u73ed\\u7ea7\\u6027\\u522b\\u5165\\u5b66\\u5e74\\u4efd\\u73ed\\u7ea7\\u6392\\u5e8f\\u5b66\\u53f7\\u738b\\u5955\\u98de\\u4e09\\u7537 2020 202001011 \\u4e01\\u5c0f\\u742a\\u56db\\u5973 2019 201903282 \\u5c0f\\u5b66 \\u5b66\\u53f7\\u767b\\u8bb0\\u8868\\u5e74\\u7ea7\\u6bcf\\u5e74\\u90fd\\u8981\\u53d8\\uff0c\\u4f46\\u5165\\u5b66\\u5e74\\u4efd\\u662f\\u4e0d\\u53d8\\u7684\\u3002\\n\\u8981\\u5305\\u542b\\u5e74\\u7ea7\\u548c\\u73ed\\u7ea7\\uff0c \\u8fd8\\u8981\\u5305\\u542b\\u6027\\u522b\\u2026\\u2026\\n\\u8981\\u7ed9\\u5168\\u73ed\\u540c\\u5b66\\u6392\\u4e00\\u4e0b\\u5e8f\\u53f7\\u3002\\n\\u53ef\\u4ee5\\u75281 \\u8868\\u793a\\u7537\\u751f\\uff0c2 \\u8868\\u793a\\u5973\\u751f\\u3002\\n\\u5b66\\u53f7\\u4e2d\\u8981\\u5305\\u542b\\u54ea\\u4e9b\\u4fe1\\u606f\\u5462\\uff1f\\n\\u8fd9\\u4e48\\u591a\\u4fe1\\u606f\\uff0c \\u600e\\u4e48\\u6392\\u5e8f\\u5462\\uff1f\\n\\u8bf4\\u8bf4\\u8eab\\u8fb9\\u54ea\\u4e9b\\u7269\\u4f53\\u7684\\u8868\\u9762\\u662f\\u56db\\u8fb9\\u5f62\\u3002\\n\\u5728\\u4e0b\\u9762\\u7684\\u70b9\\u5b50\\u56fe\\u4e0a\\u753b\\u51e0\\u4e2a\\u4e0d\\u540c\\u7684\\u56db\\u8fb9\\u5f62\\u3002\\n\\u56db\\u8fb9\\u5f62\\u6709\\u4ec0\\u4e48\\u7279\\u70b9\\uff1f\\n\\u628a\\u4f60\\u8ba4\\u4e3a\\u662f\\u56db\\u8fb9\\u5f62\\u7684\\u56fe\\u5f62\\u5708\\u51fa\\u6765\\u3002\\n\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\n\\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u3002\\n\\u67094\\u4e2a\\u89d2\\u3002\\n\\u5728\\u4e0b\\u9762\\u7684\\u65b9\\u683c\\u7eb8\\u4e0a\\u753b\\u51fa\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\u548c\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\u3002\\n\\u6309\\u7167\\u53f3\\u9762\\u7684\\u6837\\u5b50\\uff0c\\u7528\\u4e00\\u5f20\\u957f\\u65b9\\u5f62\\u7eb8\\u526a\\u51fa\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\u3002\\n\\u8bf4\\u4e00\\u8bf4\\u4e3a\\u4ec0\\u4e48\\u8fd9\\u6837\\u526a\\u3002\\n\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6709\\u4ec0\\u4e48\\u7279\\u70b9\\uff1f\\n\\u6b63\\u65b9\\u5f62\\u76844\\u6761\\u8fb9\\u90fd\\u76f8\\u7b49\\u3002\\n\\u957f\\u65b9\\u5f62\\u7684\\u5bf9\\u8fb9\\u76f8\\u7b49\\u3002\\n\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u90fd\\u67094\\u4e2a\\u76f4\\u89d2\\u3002\\n\\u8fb9\\u957f\\u957f\\u65b9\\u5f62\\u5bbd\\u6b63\\u65b9\\u5f62\\u4e0b\\u9762\\u7684\\u56fe\\u5f62\\u54ea\\u4e9b\\u662f\\u957f\\u65b9\\u5f62\\uff1f\\n\\u54ea\\u4e9b\\u662f\\u6b63\\u65b9\\u5f62\\uff1f\\n\\u54ea\\u4e9b\\u662f\\u5e73\\u884c\\u56db\\u8fb9\\u5f62\\uff1f\\n\\u628a\\u5e8f\\u53f7\\u586b\\u51fa\\u6765\\u3002\\n\\u4fe1\\u5c01\\u91cc\\u88c5\\u7684\\u662f\\u4e2a\\u56db\\u8fb9\\u5f62\\uff0c\\u731c\\u4e00\\u731c\\u53ef\\u80fd\\u662f\\u4ec0\\u4e48\\u5f62\\u72b6\\u3002\\n\\u586b\\u4e00\\u586b\\u3002\\n5 \\u5398\\u7c73 4 \\u5398\\u7c73 6 \\u5398\\u7c73 \\uff08 \\uff09\\n\\uff081\\uff09 \\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u76f4\\u7684\\u8fb9\\u3002\\n\\uff082\\uff09 \\u56db\\u8fb9\\u5f62\\u67094\\u4e2a\\u76f4\\u89d2\\u3002\\n\\uff083\\uff09 \\u56db\\u8fb9\\u5f62\\u7684\\u5bf9\\u8fb9\\u76f8\\u7b49\\u3002\\n\\uff08 \\uff09 \\u4e0b\\u9762\\u7684\\u8bf4\\u6cd5\\u6b63\\u786e\\u5417\\uff1f\\n\\u6b63\\u786e\\u7684\\u753b\\u201c \\u201d\\uff0c\\u9519\\u8bef\\u7684\\u753b\\u201c\\u00d7\\u201d\\u3002\\n\\u2460 \\u2461 \\u2462 \\u2463 \\u2464 \\u2465 \\u2466 \\u2467 \\u957f\\u65b9\\u5f62\\uff1a \\u6b63\\u65b9\\u5f62\\uff1a \\u5e73\\u884c\\u56db\\u8fb9\\u5f62\\uff1a \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09\\u7ec3\\u4e60\\u5341\\u4e03\\n\\uff081\\uff09 \\u5728\\u56fe\\u4e2d\\u753b\\u51fa\\u4e00\\u4e2a\\u6700\\u5927\\u7684\\u6b63\\u65b9\\u5f62\\uff0c\\u8fd9\\u4e2a\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u662f\\uff08 \\uff09\\u5398\\u7c73\\u3002\\n\\uff082\\uff09 \\u5269\\u4e0b\\u7684\\u56fe\\u5f62\\u662f\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\uff0c\\u957f\\u662f\\uff08 \\uff09 \\u5398\\u7c73\\uff0c\\u5bbd\\u662f\\uff08 \\uff09\\u5398\\u7c73\\u3002\\n\\uff083\\uff09 \\u5728\\u5269\\u4e0b\\u7684\\u56fe\\u5f62\\u91cc\\u518d\\u753b\\u51fa\\u4e00\\u4e2a\\u6700\\u5927\\u7684\\u6b63\\u65b9\\u5f62\\uff0c\\u8fd9\\u4e2a\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u662f \\uff08 \\uff09\\u5398\\u7c73\\u3002\\n\\u7528\\u4e24\\u526f\\u540c\\u6837\\u7684\\u4e09\\u89d2\\u5c3a\\uff0c\\u5206\\u522b\\u62fc\\u6210\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\u548c\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\u3002\\n\\u5728\\u4e0b\\u9762\\u7684\\u65b9\\u683c\\u7eb8\\u4e0a\\u6309\\u8981\\u6c42\\u753b\\u56fe\\u5f62\\u3002\\n\\uff081\\uff09 \\u957f3\\u5398\\u7c73\\u3001\\u5bbd2\\u5398\\u7c73\\u7684\\u957f\\u65b9\\u5f62\\u3002\\n\\uff082\\uff09 \\u8fb9\\u957f\\u4e3a4\\u5398\\u7c73\\u7684\\u6b63\\u65b9\\u5f62\\u3002\\n\\u4e0b\\u56fe\\u662f\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\u3002\\n1 \\u5398\\u7c73 1 \\u5398\\u7c73 6 \\u5398\\u7c73 8 \\u5398\\u7c73\\u8bd5\\u4e00\\u8bd5\\uff0c\\u628a\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\u6298\\u6210\\u76f8\\u540c\\u7684\\u4e24\\u90e8\\u5206\\u3002\\n\\u8fd8\\u6709\\u5176\\u4ed6\\u6298\\u6cd5\\u5417\\uff1f\\n\\u5c01\\u95ed\\u56fe\\u5f62\\u4e00\\u5468\\u7684\\u957f\\u5ea6\\uff0c\\u662f\\u5b83\\u7684\\u5468\\u957f\\u3002\\n\\u4f60\\u6709\\u529e\\u6cd5\\u77e5\\u9053\\u4e0a\\u9762\\u8fd9\\u4e9b\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u5417\\uff1f\\n\\u5148\\u91cf\\u4e00\\u91cf\\uff0c\\u518d\\u7b97\\u51fa\\u4e0b\\u9762\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u5404\\u662f\\u591a\\u5c11\\u3002\\n\\u6211\\u7528\\u5c3a\\u5b50\\u91cf\\u2026\\u2026\\n\\u6211\\u7528\\u2026\\u2026\\n\\u5468\\u957f\\u4e0b\\u9762\\u5404\\u56fe\\u4e2d\\uff0c\\u54ea\\u4e9b\\u662f\\u5c01\\u95ed\\u56fe\\u5f62\\uff1f\\n\\u63cf\\u51fa\\u5c01\\u95ed\\u56fe\\u5f62\\u7684\\u8fb9\\u7ebf\\u3002\\n\\u53f3\\u56fe\\u662f\\u4e00\\u4e2a\\u516c\\u56ed\\u7684\\u793a\\u610f\\u56fe\\u3002\\n\\u738b\\u5976\\u5976\\u7ed5\\u7740\\u516c\\u56ed\\u8d70\\u4e00\\u5708\\u5927\\u7ea6\\u662f\\u591a\\u5c11\\u7c73\\uff1f\\n\\u4e0b\\u9762\\u6bcf\\u7ec4\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u4e00\\u6837\\u5417\\uff1f\\n\\u4f60\\u662f\\u600e\\u6837\\u60f3\\u7684\\uff1f\\n\\uff082\\uff09 \\u91cf\\u4e00\\u91cf\\uff0c\\u586b\\u4e00\\u586b\\u3002\\n20 \\u7c73 180 \\u7c73 80 \\u7c73 150 \\u7c73 100 \\u7c73\\u59d3\\u540d\\u5934\\u56f4\\u80f8\\u56f4\\u8170\\u56f4\\u5398\\u7c73\\u5398\\u7c73\\u5398\\u7c73\\u7ec3\\u4e60\\u5341\\u516b5 \\u5398\\u7c73 6 \\u5398\\u7c73 4 \\u5398\\u7c73\\u957f\\u65b9\\u5f62\\u7684\\u5468\\u957f\\uff1a 6+4+6+4=20\\uff08\\u5398\\u7c73\\uff09 \\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f\\uff1a 5+5+5+5=20\\uff08\\u5398\\u7c73\\uff09 \\u957f\\u65b9\\u5f62\\u7684\\u5468\\u957f\\uff1a \\uff086+4\\uff09\\u00d7 2=20\\uff08\\u5398\\u7c73\\uff09 \\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f\\uff1a 5\\u00d7 4=20\\uff08\\u5398\\u7c73\\uff09\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\u82b1\\u575b\\u7684\\u957f\\u662f5\\u7c73\\uff0c\\u5bbd\\u662f3\\u7c73\\u3002\\n\\u8fd9\\u4e2a\\u82b1\\u575b\\u7684\\u5468\\u957f\\u662f\\u591a\\u5c11\\u7c73\\uff1f\\n\\u4e00\\u5757\\u6b63\\u65b9\\u5f62\\u684c\\u5e03\\uff08\\u5982\\u53f3\\u56fe\\uff09\\uff0c\\u8981\\u5728\\u5b83\\u7684\\u56db\\u5468\\u7f1d\\u4e0a\\u82b1\\u8fb9\\uff0c\\u82b1\\u8fb9\\u7684\\u957f\\u662f\\u591a\\u5c11\\u5206\\u7c73\\uff1f\\n\\u957f\\u65b9\\u5f62\\u7684\\u5468\\u957f= \\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f= 20 \\u5206\\u7c73\\u8ba1\\u7b97\\u4e0b\\u9762\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f\\u3002\\n\\u4f60\\u559c\\u6b22\\u54ea\\u79cd\\u65b9\\u6cd5\\uff1f\\n\\u6211\\u8fd9\\u6837\\u7b97\\u3002\\n\\u6211\\u8fd9\\u6837\\u7b97\\u3002\\n\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u8981\\u89e3\\u51b3\\u7684\\u95ee\\u9898\\u662f\\u4ec0\\u4e48\\uff1f\\n\\u600e\\u6837\\u62fc\\u4f7f\\u5468\\u957f\\u6700\\u77ed\\uff1f\\n\\u3002\\n\\u5c0f\\u4eae\\u62fc\\u51fa\\u7684\\u56fe\\u5f62\\u5468\\u957f\\u6700\\u77ed\\u3002\\n\\u5982\\u679c\\u752836\\u5f20\\u6b63\\u65b9\\u5f62\\u7eb8\\u62fc\\u5462\\uff1f\\n\\u4f60\\u6709\\u4ec0\\u4e48\\u53d1\\u73b0\\uff1f\\n\\u752816\\u5f20\\u8fb9\\u957f\\u662f1\\u5206\\u7c73\\u7684\\u6b63\\u65b9\\u5f62\\u7eb8\\u62fc\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u3002\\n\\u600e\\u6837\\u62fc\\u624d\\u80fd\\u4f7f\\u62fc\\u6210\\u7684\\u56fe\\u5f62\\u5468\\u957f\\u6700\\u77ed\\uff1f\\n\\u752816\\u5f20\\u6b63\\u65b9\\u5f62\\u7eb8\\u62fc\\u56fe\\u5f62\\uff0c\\u6709\\u4e0d\\u540c\\u7684\\u62fc\\u6cd5\\u3002\\n\\u6211\\u8fd9\\u6837\\u62fc\\uff0c\\u5468\\u957f\\u662f\\u5206\\u7c73\\u3002\\n\\u53ea\\u6709\\u8fd9\\u4e09\\u79cd\\u62fc\\u6cd5\\u5417\\uff1f\\n\\u5c0f\\u660e\\u6211\\u8fd9\\u6837\\u62fc\\uff0c\\u5468\\u957f\\u662f\\u5206\\u7c73\\u3002\\n\\u5c0f\\u4e3d\\u8fd9\\u6837\\u62fc\\u5462\\uff1f\\n\\u5148\\u91cf\\u4e00\\u91cf\\uff0c\\u518d\\u8ba1\\u7b97\\u5468\\u957f\\u3002\\n\\u7bee\\u7403\\u573a\\u957f28\\u7c73\\uff0c\\u5bbd15\\u7c73\\u3002\\n\\u7bee\\u7403\\u573a\\u7684\\u5468\\u957f\\u662f\\u591a\\u5c11\\u7c73\\uff1f\\n\\u628a18 \\u5e45\\u7ed8\\u753b\\u4f5c\\u54c1\\u8d34\\u5728\\u4e00\\u8d77\\uff0c\\u505a\\u4e00\\u4e2a\\u201c\\u7ed8\\u753b\\u56ed\\u5730\\u201d\\u3002\\n\\u8981\\u5728\\u201c\\u7ed8\\u753b\\u56ed\\u5730\\u201d\\u7684\\u56db\\u5468\\u8d34\\u4e0a\\u82b1\\u8fb9\\u3002\\n\\u7528\\u4e00\\u683936 \\u5398\\u7c73\\u957f\\u7684\\u94c1\\u4e1d\\u6070\\u597d\\u56f4\\u6210\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\uff0c\\u8fd9\\u4e2a\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n\\u600e\\u6837\\u8bbe\\u8ba1\\u201c\\u7ed8\\u753b\\u56ed\\u5730\\u201d\\uff0c\\u624d\\u80fd\\u4f7f\\u8d34\\u7684\\u82b1\\u8fb9\\u6700\\u5c11\\uff1f\\n\\u6bcf\\u5e45\\u4f5c\\u54c1\\u90fd\\u662f\\u6b63\\u65b9\\u5f62\\u3002\\n\\u8fb9\\u957f\\u90fd\\u662f2\\u5206\\u7c73\\u3002\\n\\u5c0f\\u73b2\\u5bb6\\u5b66\\u6821\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\u7684\\u5bbd\\u662f4 \\u5398\\u7c73\\uff0c\\u957f\\u662f\\u5bbd\\u76843 \\u500d\\u3002\\n\\u8fd9\\u4e2a\\u957f\\u65b9\\u5f62\\u7684\\u957f\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n\\u5468\\u957f\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n\\u4e00\\u5757\\u957f\\u65b9\\u5f62\\u83dc\\u5730\\uff0c\\u957f6 \\u7c73\\uff0c \\u5bbd3 \\u7c73\\u3002\\n\\u56db\\u5468\\u56f4\\u4e0a\\u7bf1\\u7b06\\uff0c \\u7bf1\\u7b06\\u8981\\u591a\\u5c11\\u7c73\\uff1f\\n\\u5982\\u679c\\u4e00\\u9762\\u9760\\u5899\\uff0c\\u7bf1\\u7b06\\u81f3\\u5c11\\u8981\\u591a\\u5c11\\u7c73\\uff1f\\n\\u4e0b\\u56fe\\u7684\\u957f\\u65b9\\u5f62\\u7eb8\\u7247\\u88ab\\u5206\\u6210\\u4e86\\u4e24\\u4e2a\\u90e8\\u5206\\uff0c\\u54ea\\u4e2a\\u90e8\\u5206\\u7684\\u5468\\u957f\\u957f\\uff1f\\n\\u4e0b\\u56fe\\u4e2d\\u5927\\u6b63\\u65b9\\u5f62\\u7eb8\\u7247\\u7684\\u5468\\u957f\\u662f 24 \\u5398\\u7c73\\uff0c\\u5c0f\\u6b63\\u65b9\\u5f62\\u7eb8\\u7247\\u7684\\u5468\\u957f\\u662f12 \\u5398\\u7c73\\u3002\\n\\u8fd9\\u4e24\\u4e2a\\u6b63\\u65b9\\u5f62\\u7eb8\\u7247\\u62fc\\u6210\\u7684\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n\\u53f3\\u56fe\\u662f\\u4ece\\u5c0f\\u73b2\\u5bb6\\u5230\\u5b66\\u6821\\u7684\\u8def\\u7ebf\\u793a\\u610f\\u56fe\\uff0c\\u4ece\\u5c0f\\u73b2\\u5bb6\\u5230\\u5b66\\u6821\\u6709\\u51e0\\u6761\\u8def\\u53ef\\u4ee5\\u8d70\\uff1f\\n\\u54ea\\u6761\\u8def\\u8fd1\\uff1f\\n\\u54ea\\u6761\\u8def\\u8fdc\\uff1f\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a \\u6211\\u4f1a\\u8ba1\\u7b97\\u4e00\\u4e2a\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u4e86\\u3002\\n\\u2461 \\u2460 \\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6 1.\\u2005\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u8fd9\\u4e2a\\u6708\\u997c\\u6211\\u4eec\\u4e00\\u4eba\\u4e00\\u534a\\u3002\\n\\u628a\\u4e00\\u4e2a\\u5706\\u5e73\\u5747\\u5206\\u62103\\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u5b83\\u7684\\uff08 \\uff09\\u5206\\u4e4b\\uff08 \\uff09\\uff0c\\u5199\\u4f5c \\u3002\\n\\u628a\\u4e00\\u5f20\\u957f\\u65b9\\u5f62\\u7eb8\\u5e73\\u5747\\u5206 \\u62105 \\u4efd\\u3002\\n\\u6307\\u51fa\\u5b83\\u7684\\u4e94\\u5206\\u4e4b\\u4e00\\uff0c \\u5e76\\u6d82\\u4e0a\\u989c\\u8272\\u3002\\n\\u50cf \\u3001 \\u3001 \\u3001 \\u8fd9\\u6837\\u7684\\u6570\\uff0c\\u90fd\\u662f\\u5206\\u6570\\u3002\\n\\u5206\\u5b50\\u5206\\u6570\\u7ebf\\u5206\\u6bcd\\u8bfb\\u4f5c\\uff1a\\u4e09\\u5206\\u4e4b\\u4e00\\u628a\\u4e00\\u4e2a\\u6708\\u997c\\u5e73\\u5747\\u5206\\u6210 4 \\u4efd\\uff0c\\u6bcf\\u4efd\\u662f\\u5b83\\u7684\\uff08 \\uff09 \\u5206\\u4e4b\\u4e00\\uff0c\\u5199\\u4f5c \\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u628a\\u4e00\\u4e2a\\u6708\\u997c\\u5e73\\u5747\\u5206\\u62102\\u4efd\\uff0c \\u6bcf\\u4efd\\u662f\\u8fd9\\u4e2a\\u6708\\u997c\\u7684\\u4e00\\u534a\\uff0c\\u4e5f\\u5c31\\u662f\\u5b83\\u7684\\u4e8c\\u5206\\u4e4b\\u4e00\\uff0c\\u5199\\u4f5c \\u3002\\n\\u51e0\\u5206\\u4e4b\\u4e00\\u6bd4\\u4e00\\u6bd4\\u3002\\n\\u770b\\u56fe\\u5199\\u51fa\\u5206\\u6570\\uff0c\\u5e76\\u6bd4\\u8f83\\u6bcf\\u7ec4\\u5206\\u6570\\u7684\\u5927\\u5c0f\\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u62ff\\u4e00\\u5f20\\u6b63\\u65b9\\u5f62\\u7eb8\\u6298\\u4e00\\u6298\\uff0c\\u8868\\u793a\\u51fa\\u5b83\\u7684 \\u3002\\n\\u6211\\u8fd9\\u6837\\u6298\\uff01\\n\\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f\\n\\u628a\\u5404\\u56fe\\u4e2d\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u7528\\u5206\\u6570\\u8868\\u793a\\u51fa\\u6765\\u3002\\n\\u628a\\u4e00\\u5f20\\u6b63\\u65b9\\u5f62\\u7eb8\\u6298\\u6210\\u540c\\u6837\\u5927\\u76844 \\u4efd\\uff0c\\u518d\\u628a\\u5176\\u4e2d\\u7684\\u4e00\\u4efd\\u6216\\u51e0\\u4efd\\u6d82\\u4e0a\\u989c\\u8272\\u3002\\n\\u628a1 \\u5206\\u7c73\\u957f\\u7684\\u5f69\\u6761\\u5e73\\u5747\\u5206\\u621010 \\u4efd\\u3002\\n\\u628a\\u5404\\u56fe\\u4e2d\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u7528\\u5206\\u6570\\u8868\\u793a\\u51fa\\u6765\\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\u60f3\\uff1a\\u6bcf\\u4efd\\u662f\\u5b83\\u7684 \\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u50cf \\u3001 \\u3001 \\u3001 \\u8fd9\\u6837\\u7684\\u6570\\uff0c\\u4e5f\\u90fd\\u662f\\u5206\\u6570\\u3002\\n3 \\u4efd\\u662f\\u5b83\\u7684 \\u3002\\n\\u6bcf\\u4efd\\u662f\\u5b83\\u7684 \\uff0c\\u8fd9\\u6837\\u76842\\u4efd\\u662f2\\u4e2a \\uff0c\\u5c31\\u662f\\u5b83\\u7684 \\u3002\\n\\u51e0\\u5206\\u4e4b\\u51e0\\u770b\\u56fe\\u5199\\u51fa\\u5206\\u6570\\u3002\\n\\u6d82\\u4e00\\u6d82\\uff0c\\u6bd4\\u4e00\\u6bd4\\u3002\\n\\u628a\\u5404\\u56fe\\u4e2d\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u7528\\u5206\\u6570\\u8868\\u793a\\u51fa\\u6765\\uff0c\\u518d\\u6bd4\\u8f83\\u6bcf\\u7ec4\\u5206\\u6570\\u7684\\u5927\\u5c0f\\u3002\\n\\u770b\\u56fe\\u5199\\u51fa\\u5206\\u6570\\uff0c\\u518d\\u6bd4\\u8f83\\u6bcf\\u7ec4\\u5206\\u6570\\u7684\\u5927\\u5c0f\\u3002\\n\\u662f\\u4e00\\u4e2a\\u56fe\\u5f62\\u7684 \\u3002\\n\\u8fd9\\u4e2a\\u56fe\\u5f62\\u53ef\\u80fd\\u662f\\u4ec0\\u4e48\\u5f62\\u72b6\\uff1f\\n\\u8bf7\\u4f60\\u5728\\u65b9\\u683c\\u7eb8\\u4e0a\\u753b\\u51fa\\u6765\\u3002\\n\\u4e0b\\u9762\\u662f\\u4e09\\n\\uff081\\uff09\\u73ed\\u9ed1\\u677f\\u62a5\\u7684\\u5e03\\u5c40\\u3002\\n\\u201c\\u4f5c\\u54c1\\u5c55\\u793a\\u201d\\u5927\\u7ea6\\u5360\\u9ed1\\u677f\\u62a5\\u7684\\u51e0\\u5206\\u4e4b\\u4e00\\uff1f\\n\\u201c\\u79d1\\u5b66\\u4e16\\u754c\\u201d\\u5462\\uff1f\\n\\u54ea\\u4e00\\u90e8\\u5206\\u5927\\uff1f\\n\\u6d82\\u4e00\\u6d82\\u3002\\n\\u4e0b\\u9762\\u7684\\u5206\\u6570\\u80fd\\u8868\\u793a\\u5404\\u56fe\\u4e2d\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u5417\\uff1f\\n\\u80fd\\u8868\\u793a\\u7684\\u753b\\u201c \\u201d\\uff0c \\u4e0d\\u80fd\\u8868\\u793a\\u7684\\u753b\\u201c\\u00d7\\u201d\\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09\\u7ec3\\u4e60\\u4e8c\\u5341\\u4f5c\\u54c1\\u5c55\\u793a\\u79d1\\u5b66\\u4e16\\u754c\\u5386\\u53f2\\u6545\\u4e8b\\u540d\\u4eba\\u540d\\u8a00\\u7528\\u5206\\u6570\\u8868\\u793a\\u4e0b\\u9762\\u5404\\u56fe\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u548c\\u6ca1\\u6709\\u6d82\\u8272\\u7684\\u90e8\\u5206\\u3002\\n\\u6bd4\\u4e00\\u6bd4\\u3002\\n\\u6d82\\u8272\\u90e8\\u5206\\u662f\\u6574\\u4e2a\\u56fe\\u5f62\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\u6d82\\u8272\\u90e8\\u5206\\uff1a \\u6ca1\\u6709\\u6d82\\u8272\\u7684\\u90e8\\u5206\\uff1a > > \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u6211\\u5403 \\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\u6211\\u5403 \\u3002\\n\\u6211\\u5403 \\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u5269\\u4e0b \\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\u4e00\\u4e2a\\u897f\\u74dc\\uff0c\\u54e5\\u54e5\\u5403\\u4e86 \\uff0c\\u5f1f\\u5f1f\\u5403\\u4e86 \\u3002\\n\\u5144\\u5f1f\\u4fe9\\u4e00\\u5171\\u5403\\u4e86\\u8fd9\\u4e2a\\u897f\\u74dc\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\uff08 \\uff09\\u4e2a \\uff08 \\uff09\\u4e2a \\uff08 \\uff09\\u4e2a\\u60f3\\uff1a5 \\u4e2a \\u51cf\\u53bb2 \\u4e2a \\uff0c\\u5269\\u4e0b3 \\u4e2a \\uff0c\\u5c31\\u662f \\u3002\\n+ = \\u60f3\\uff1a2 \\u4e2a \\u52a01 \\u4e2a \\u662f3 \\u4e2a \\uff0c\\u5c31\\u662f \\u3002\\n= \\uff08 \\uff09\\u4e2a1 \\uff08 \\uff09\\u4e2a1 \\u53bb\\u6389\\uff08 \\uff09\\u4e2a \\u3002\\n2.\\u2005\\u5206\\u6570\\u7684\\u7b80\\u5355\\u8ba1\\u7b97\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\u770b\\u56fe\\u8ba1\\u7b97\\u3002\\n1\\u53ef\\u4ee5\\u770b\\u4f5c4 \\u4e2a \\uff0c\\u5c31\\u662f \\u3002\\n+ \\uff08 \\uff09 \\uff08 \\uff09 = - \\uff08 \\uff09 \\uff08 \\uff09 = = \\uff08 \\uff09\\u4e2a1 \\uff08 \\uff09\\u4e2a1 = = + = = = + = + = = \\u4e00\\u676f\\u679c\\u6c41\\uff0c\\u559d\\u4e86 \\uff0c \\u676f\\u4e2d\\u8fd8\\u6709\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\u4e00\\u5757\\u83dc\\u5730\\u7684 \\u79cd\\u767d\\u83dc\\uff0c\\u5269\\u4e0b\\u7684\\u79cd\\u82b9\\u83dc\\u3002\\n\\u79cd\\u82b9\\u83dc\\u7684\\u5730\\u5360\\u6574\\u5757\\u83dc\\u5730\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n+ = = = + 1 = = + 2 = = + 1 = = + 3 = = \\u4e00\\u5f20\\u957f\\u65b9\\u5f62\\u7eb8\\u7684 \\u6d82\\u7ea2\\u8272\\uff0c \\u6d82\\u9ec4\\u8272\\u3002\\n\\u6ca1\\u6d82\\u8272\\u7684\\u90e8\\u5206 \\u5360\\u8fd9\\u5f20\\u7eb8\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\u4e00\\u5757\\u5de7\\u514b\\u529b\\uff0c\\u59b9\\u59b9\\u5403\\u4e86 \\uff0c \\u59d0\\u59d0\\u5403\\u4e86 \\u3002\\n\\u4e24\\u4eba\\u4e00\\u5171\\u5403\\u4e86\\u8fd9\\u5757\\u5de7\\u514b\\u529b\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\uff1f\\n\\u770b\\u56fe\\u8ba1\\u7b97\\u3002\\n\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\u4f60\\u77e5\\u9053\\u5417\\uff1f\\n\\u5206\\u6570\\u5728\\u6211\\u56fd\\u5f88\\u65e9\\u4ee5\\u524d\\u5c31\\u6709\\u4e86\\u3002\\n\\u6700\\u521d\\u5206\\u6570\\u7684\\u8868\\u793a\\u6cd5\\u8ddf\\u73b0\\u5728\\u4e0d\\u4e00\\u6837\\uff0c\\u4f8b\\u5982\\uff0c \\u8868\\u793a\\u6210 \\u3002\\n\\u540e\\u6765\\uff0c\\u5370\\u5ea6\\u51fa\\u73b0\\u4e86\\u548c\\u6211\\u56fd\\u76f8\\u4f3c\\u7684\\u5206\\u6570\\u8868\\u793a\\u6cd5\\uff0c \\u8868\\u793a\\u6210 \\u3002\\n\\u518d\\u5f80\\u540e\\uff0c\\u963f\\u62c9\\u4f2f\\u4eba\\u53d1\\u660e\\u4e86\\u5206\\u6570\\u7ebf\\uff0c \\u5206\\u6570\\u7684\\u8868\\u793a\\u6cd5\\u5c31\\u6210\\u4e3a\\u73b0\\u5728\\u8fd9\\u6837\\u4e86\\u3002\\n\\u5de5\\u4eba\\u5e08\\u5085\\u7ed9\\u4e00\\u4e2a\\u793c\\u5802\\u94fa\\u5730\\u7816\\uff0c\\u4e0a\\u5348\\u94fa\\u4e86 \\uff0c\\u4e0b\\u5348\\u94fa\\u4e86 \\u3002\\n\\u5171\\u6709\\u51e0\\u79cd\\u586b\\u6cd5\\uff1f\\n\\u62ff\\u4e00\\u5f20\\u957f\\u65b9\\u5f62\\u7684\\u7eb8\\u5bf9\\u6298\\u3001\\u518d\\u5bf9\\u6298\\u2026\\u2026\\u89c2\\u5bdf\\u5e76\\u586b\\u5199\\u4e0b\\u8868\\u3002\\n\\u4f60\\u80fd\\u53d1\\u73b0\\u4ec0\\u4e48\\u89c4\\u5f8b\\uff1f\\n= 1 \\uff08 \\uff09 \\uff08 \\uff09 + = 5 \\uff08 \\uff09 \\uff08 \\uff09 \\u4f60\\u80fd\\u63d0\\u51fa\\u4ec0\\u4e48\\u6570\\u5b66\\u95ee\\u9898\\uff1f\\n\\u5bf9\\u6298\\u6b21\\u6570\\u5e73\\u5747\\u5206\\u6210\\u7684\\u4efd\\u6570\\u6bcf\\u4efd\\u662f\\u8fd9\\u5f20\\u7eb8\\u7684\\u51e0\\u5206\\u4e4b\\u4e00 + = = =\\n\\uff081\\uff09\\u7528\\u5206\\u6570\\u8868\\u793a\\u6d82\\u8272\\u90e8\\u5206\\u3002\\n\\u670910\\u6839\\u5c0f\\u68d2\\uff0c \\u53d6\\u51fa\\u5b83\\u7684 \\u3002\\n\\uff082\\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 6\\u4e2a\\u82f9\\u679c\\u5e73\\u5747\\u5206\\u62103\\u4efd\\uff1a 1\\u4efd\\u82f9\\u679c\\u662f\\u603b\\u6570\\u76842\\u4efd\\u82f9\\u679c\\u662f\\u603b\\u6570\\u7684 \\u3002\\n\\u7528\\u5206\\u6570\\u8868\\u793a\\u5404\\u56fe\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u3002\\n\\u67099\\u4e2a \\uff0c\\u628a\\u5176\\u4e2d\\u7684 \\u6d82\\u4e0a\\u7ea2\\u8272\\uff0c \\u6d82\\u4e0a\\u84dd\\u8272\\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 3.\\u2005\\u5206\\u6570\\u7684\\u7b80\\u5355\\u5e94\\u7528\\n\\u53d6\\u51fa\\u4e86\\uff08 \\uff09\\u6839\\u3002\\n\\u9605\\u8bfb\\u4e0e\\u7406\\u89e3\\u5206\\u6790\\u4e0e\\u89e3\\u7b54\\u56de\\u987e\\u4e0e\\u53cd\\u601d\\u670912 \\u540d\\u5b66\\u751f\\uff0c\\u5176\\u4e2d \\u662f\\u5973\\u751f\\uff0c \\u662f\\u7537\\u751f\\u3002\\n\\u7537\\u5973\\u751f\\u5404\\u6709\\u591a\\u5c11\\u4eba\\uff1f\\n\\u600e\\u6837\\u6c42\\u7537\\u751f\\u7684\\u4eba\\u6570\\u5462\\uff1f\\n12\\u00f7 3=4 \\uff08\\u4eba\\uff09 12\\u00f7 3=4 \\uff08\\u4eba\\uff09 \\uff08\\u4eba\\uff09 4\\u00d7 2=8 \\u7b54\\uff1a\\u5973\\u751f\\u67094 \\u4eba\\uff0c\\u7537\\u751f\\u67098 \\u4eba\\u3002\\n\\u600e\\u6837\\u6c42\\u5973\\u751f\\u7684\\u4eba\\u6570\\u5462\\uff1f\\n\\u77e5\\u9053\\u4e86\\u4ec0\\u4e48\\u4fe1\\u606f\\uff1f\\n\\u201c\\u5176\\u4e2d \\u662f\\u5973\\u751f\\uff0c \\u662f\\u7537\\u751f\\u201d\\u662f\\u4ec0\\u4e48\\u610f\\u601d\\u5462\\uff1f\\n\\u6c42\\u5973\\u751f\\u4eba\\u6570\\u5c31\\u8981\\u628a 12 \\u5e73\\u5747\\u5206\\u62103 \\u4efd\\uff0c \\u6c42\\u51fa1\\u4efd\\u662f\\u591a\\u5c11\\u3002\\n\\u56de\\u987e\\u4e00\\u4e0b\\u89e3\\u7b54\\u7684\\u8fc7\\u7a0b\\u3002\\n\\u6c42\\u7537\\u751f\\u4eba\\u6570\\u5c31\\u8981\\u628a 12 \\u5e73\\u5747\\u5206\\u62103 \\u4efd\\uff0c \\u6c42\\u51fa2\\u4efd\\u662f\\u591a\\u5c11\\u3002\\n\\u6d82\\u8272\\u8868\\u793a\\u4e0b\\u9762\\u7684\\u5206\\u6570\\u3002\\n\\u5206\\u4e00\\u5206\\uff0c\\u7b97\\u4e00\\u7b97\\u3002\\n\\u6d82\\u8272\\u90e8\\u5206\\u5360\\u603b\\u6570\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\u8fd9\\u4e9b\\u83e0\\u841d\\u7684 \\u662f\\uff08 \\uff09\\u4e2a\\u3002\\n\\u8fd9\\u4e9b\\u8349\\u8393\\u7684 \\u662f\\uff08 \\uff09\\u4e2a\\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u628a8\\u4e2a \\u5e73\\u5747\\u5206\\u62104\\u4efd\\uff0c1\\u4efd\\u662f \\u603b\\u6570\\u7684 \\uff0c\\u6709\\uff08 \\uff09\\u4e2a2\\u4efd\\u662f \\u603b\\u6570\\u7684 \\uff0c\\u6709\\uff08 \\uff09\\u4e2a\\u3002\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09\\u7ec3\\u4e60\\u4e8c\\u5341\\u4e8c\\u4e00\\u76d8\\u9c7c\\u670915 \\u6761\\u3002\\n\\u8c01\\u5403\\u5f97\\u591a\\uff1f\\n\\u5728\\u6bcf\\u5e45\\u56fe\\u91cc\\u6d82\\u4e0a\\u989c\\u8272\\uff0c\\u5206\\u522b\\u8868\\u793a\\u51fa\\u5b83\\u7684 \\u3002\\n\\u6211\\u5403\\u4e86 \\u3002\\n\\u6211\\u5403\\u4e86 \\u3002\\n\\u4e00\\u5806\\u5c0f\\u68d2\\u670918\\u6839\\u3002\\n\\u62ff\\u51fa\\u8fd9\\u5806\\u5c0f\\u68d2\\u7684 \\uff0c\\u62ff\\u51fa\\u4e86\\uff08 \\uff09\\u6839\\u3002\\n\\u5b66\\u6821\\u9972\\u517b\\u7ec4\\u517b\\u4e8620\\u53ea\\u5154\\u5b50\\u3002\\n\\u5176\\u4e2d \\u662f\\u9ed1\\u5154\\uff0c\\u9ed1\\u5154\\u6709\\u591a\\u5c11\\u53ea\\uff1f\\n\\u56fe\\u4e66\\u89d2\\u670945\\u672c\\u56fe\\u4e66\\u3002\\n\\u5176\\u4e2d \\u662f\\u6545\\u4e8b\\u4e66\\uff0c\\u6545\\u4e8b\\u4e66\\u6709\\u591a\\u5c11\\u672c\\uff1f\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a \\u534a\\u4e2a\\u6708\\u997c\\u53ef\\u4ee5\\u8bf4\\u6210 \\u4e2a\\u6708\\u997c\\uff0c \\u771f\\u6709\\u610f\\u601d\\uff01\\n\\u53c2\\u52a0\\u8fd9\\u4e24\\u9879\\u6bd4\\u8d5b\\u7684\\u5171\\u6709\\u591a\\u5c11\\u4eba\\uff1f\\n\\u60f3\\u4e00\\u60f3\\uff1a\\u53ef\\u4ee5\\u600e\\u6837\\u5217\\u5f0f\\u89e3\\u7b54\\uff1f\\n\\u6768\\u660e \\u9648\\u4e1c \\u5218\\u7ea2 \\u674e\\u82b3 \\u738b\\u7231\\u534e \\u9a6c\\u8d85 \\u4e01\\u65ed \\u8d75\\u519b \\u5f90\\u5f3a\\u5218\\u7ea2 \\u4e8e\\u4e3d \\u5468\\u6653 \\u6768\\u660e \\u6731\\u5c0f\\u4e1c \\u674e\\u82b3 \\u9676\\u4f1f \\u5362\\u5f3a\\u8e22\\u6bfd\\u7684\\u5b66\\u751f\\u8df3\\u7ef3\\u7684\\u5b66\\u751f\\u4e24\\u9879\\u90fd\\u53c2\\u52a0\\u7684\\u5b66\\u751f\\u8df3\\u7ef3\\u7684\\u67099 \\u4eba\\uff0c \\u8e22\\u6bfd\\u7684\\u67098 \\u4eba\\u3002\\n\\u4e00\\u5171\\u670917\\u4eba\\u3002\\n\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u4e0b\\u9762\\u662f\\u4e09\\n\\uff081\\uff09\\u73ed\\u53c2\\u52a0\\u8df3\\u7ef3\\u3001\\u8e22\\u6bfd\\u6bd4\\u8d5b\\u7684\\u5b66\\u751f\\u540d\\u5355\\u3002\\n\\u53ef\\u662f\\u53c2\\u52a0\\u8fd9\\u4e24\\u9879\\u6bd4\\u8d5b\\u7684\\u6ca1\\u670917 \\u4eba\\u5440\\uff1f\\n\\u6211\\u53d1\\u73b0\\u6709\\u7684\\u4eba\\u4e24\\u9879\\u6bd4\\u8d5b\\u90fd\\u53c2\\u52a0\\u4e86\\u3002\\n\\u7528\\u56fe\\u8868\\u793a\\u66f4\\u6e05\\u695a\\u3002\\n\\u6211\\u628a\\u4e24\\u9879\\u6bd4\\u8d5b\\u90fd\\u53c2\\u52a0\\u7684\\u4eba\\u8fde\\u8d77\\u6765\\uff0c\\u5c31\\u80fd\\u6e05\\u695a\\u5730\\u770b\\u51fa\\u67093 \\u4e2a\\u91cd\\u590d\\u7684\\u3002\\n\\u8df3\\u7ef3\\u6768\\u660e\\u9648\\u4e1c\\u5218\\u7ea2\\u674e\\u82b3\\u738b\\u7231\\u534e\\u9a6c\\u8d85\\u4e01\\u65ed\\u8d75\\u519b\\u5f90\\u5f3a\\u8e22\\u6bfd\\u5218\\u7ea2\\u4e8e\\u4e3d\\u5468\\u6653\\u6768\\u660e\\u6731\\u5c0f\\u4e1c\\u674e\\u82b3\\u9676\\u4f1f\\u5362\\u5f3a\\u628a\\u4e0b\\u9762\\u52a8\\u7269\\u7684\\u5e8f\\u53f7\\u586b\\u5199\\u5728\\u5408\\u9002\\u7684\\u5708\\u91cc\\u3002\\n\\u4f1a\\u6e38\\u6cf3\\u7684\\u4f1a\\u98de\\u7684\\u8868\\u793a\\u4ec0\\u4e48\\uff1f\\n\\uff081\\uff09\\u65e2\\u8363\\u83b7\\u201c\\u8bed\\u6587\\u4e4b\\u661f\\u201d\\u53c8\\u8363\\u83b7\\u201c\\u6570\\u5b66\\u4e4b\\u661f\\u201d\\u7684\\u6709\\uff08 \\uff09\\u4eba\\u3002\\n\\uff082\\uff09\\u4e0a\\u5149\\u8363\\u699c\\u7684\\u4e00\\u5171\\u6709\\uff08 \\uff09\\u4eba\\u3002\\n\\u5b66\\u6821\\u4e3e\\u884c\\u4e52\\u4e53\\u7403\\u6bd4\\u8d5b\\u3002\\nA\\u3001B \\u4e24\\u4e2a\\u5c0f\\u7ec4\\u5404\\u670916 \\u4eba\\uff0c \\u6bcf\\u7ec4\\u4e24\\u4eba\\u4e00\\u5bf9\\u8fdb\\u884c\\u6bd4\\u8d5b\\uff0c\\u8d1f\\u8005\\u88ab\\u6dd8\\u6c70\\uff0c\\u80dc\\u8005\\u8fdb\\u5165\\u4e0b\\u4e00\\u8f6e\\uff0c\\u6700\\u540e\\u4e24\\u7ec4\\u7b2c\\u4e00\\u540d\\u8fdb\\u884c\\u51b3\\u8d5b\\u3002\\n\\u4e24\\u4e2a\\u5c0f\\u7ec4\\u4e00\\u5171\\u8981\\u8fdb\\u884c\\u591a\\u5c11\\u573a\\u6bd4\\u8d5b\\uff1f\\n\\u201c\\u8bed\\u6587\\u4e4b\\u661f\\u201d\\u83b7\\u5956\\u540d\\u5355\\u674e\\u5c0f\\u7ea2\\u738b \\u9752\\u9648 \\u529b\\u8d75 \\u9633\\u6768 \\u67f3\\u5218 \\u6d77\\u5468 \\u4e3d\\u9a6c\\u7ea2\\u8273\\u7530 \\u5b87\\u9b4f\\u4e1c\\u4e1c\\u7f57\\u6653\\u6885\\u7533 \\u660e \\u201c\\u6570\\u5b66\\u4e4b\\u661f\\u201d\\u83b7\\u5956\\u540d\\u5355\\u5415 \\u660e\\u5218 \\u6d77\\u738b \\u9752\\u5f20 \\u82b3\\u7533 \\u660e\\u5f20\\u53ef\\u6b23\\u7530 \\u5b87\\u9648\\u9759\\u857e\\u9a6c\\u7ea2\\u8273\\u5218 \\u591a\\u7f57\\u6653\\u6885\\u8d75 \\u4e1c\\n\\u5927\\u4e8e50 \\u5c0f\\u4e8e70 \\u5927\\u4e8e60 \\u5c0f\\u4e8e80 \\u6628\\u5929\\u8fdb\\u7684\\u6c34\\u679c\\u54c1\\u79cd\\u4eca\\u5929\\u8fdb\\u7684\\u6c34\\u679c\\u54c1\\u79cd\\n\\uff081\\uff09\\u5546\\u5e97\\u4e24\\u5929\\u4e00\\u5171\\u8fdb\\u4e86\\u51e0\\u79cd\\u6c34\\u679c\\uff1f\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u5728\\u4e0b\\u9762\\u7684\\u5708\\u4e2d\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u6570\\u3002\\n\\uff081\\uff09\\u4e24\\u4e2a\\u5708\\u91cc\\u90fd\\u51fa\\u73b0\\u7684\\u6570\\u6709\\u591a\\u5c11\\u4e2a\\uff1f\\n\\u8bf7\\u4f60\\u7528\\u753b\\u56fe\\u7684\\u65b9\\u6cd5\\u8868\\u793a\\u51fa\\u6765\\u3002\\n\\uff082\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u5c0f\\u660e\\u4e00\\u5bb6\\u53bb\\u91c7\\u6458\\u3002\\n\\u7237\\u7237\\u3001\\u7238\\u7238\\u3001\\u5916\\u516c\\u3001\\u8205\\u5988\\u3001\\u5c0f\\u660e\\u3001\\u53d4\\u53d46 \\u4eba\\u91c7\\u6458\\u4e86\\u897f\\u7ea2\\u67ff\\uff0c\\u5976\\u5976\\u3001\\u5988\\u5988\\u3001\\u7237\\u7237\\u3001\\u5c0f\\u660e4 \\u4eba\\u91c7\\u6458\\u4e86\\u8349\\u8393\\uff0c\\u59d1\\u59d1\\u3001\\u8205\\u8205\\u3001\\u5916\\u5a463 \\u4eba\\u91c7\\u6458\\u4e86\\u9ec4\\u74dc\\u3002\\n\\uff081\\uff09\\u91c7\\u6458\\u897f\\u7ea2\\u67ff\\u548c\\u9ec4\\u74dc\\u7684\\u5171\\u6709\\u51e0\\u4eba\\uff1f\\n\\uff082\\uff09\\u91c7\\u6458\\u897f\\u7ea2\\u67ff\\u548c\\u8349\\u8393\\u7684\\u5171\\u6709\\u51e0\\u4eba\\uff1f\\n\\u91c7\\u6458\\u897f\\u7ea2\\u67ff\\u91c7\\u6458\\u8349\\u8393\\u91c7\\u6458\\u9ec4\\u74dc\\u540c\\u5b66\\u4eec\\u5230\\u52a8\\u7269\\u56ed\\u6e38\\u73a9\\uff0c\\u53c2\\u89c2\\u718a\\u732b\\u9986\\u7684\\u670925 \\u4eba\\uff0c\\u53c2\\u89c2\\u5927\\u8c61\\u9986\\u7684\\u670930 \\u4eba\\uff0c\\u4e24\\u4e2a\\u9986\\u90fd\\u53c2\\u89c2\\u7684\\u670918 \\u4eba\\u3002\\n\\u53c2\\u89c2\\u718a\\u732b\\u9986\\u7684\\u53c2\\u89c2\\u5927\\u8c61\\u9986\\u7684\\u90fd\\u53c2\\u89c2\\u7684\\n\\uff081\\uff09\\u586b\\u5199\\u4e0b\\u56fe\\u3002\\n\\u4e09\\u4e2a\\u5c0f\\u670b\\u53cb\\u6bd4\\u8d5b\\uff0c\\u770b\\u8c01\\u5199\\u51fa\\u5e26\\u201c\\u6625\\u201d\\u5b57\\u7684\\u6210\\u8bed\\u591a\\u3002\\n\\u5c0f\\u4eae\\u5199\\u51fa\\u4e86 15\\u4e2a\\uff0c\\u5c0f\\u4e3d\\u5199\\u51fa\\u4e868\\u4e2a\\uff0c\\u5c0f\\u7ea2\\u5199\\u51fa\\u4e8610\\u4e2a\\u3002\\n\\u5c0f\\u4e3d\\u5199\\u51fa\\u76848\\u4e2a\\u6210\\u8bed\\u5c0f\\u4eae\\u90fd\\u5199\\u51fa\\u6765\\u4e86\\uff0c\\u5c0f\\u7ea2\\u5199\\u51fa\\u7684\\u6210\\u8bed\\u4e2d\\u67095\\u4e2a\\u5c0f\\u4eae\\u4e5f\\u5199\\u51fa\\u6765\\u4e86\\u3002\\n\\uff081\\uff09\\u5c0f\\u4eae\\u548c\\u5c0f\\u4e3d\\u4e00\\u5171\\u5199\\u51fa\\u4e86\\u591a\\u5c11\\u4e2a\\u6210\\u8bed\\uff1f\\n\\uff082\\uff09\\u5c0f\\u4eae\\u548c\\u5c0f\\u7ea2\\u4e00\\u5171\\u5199\\u51fa\\u4e86\\u591a\\u5c11\\u4e2a\\u6210\\u8bed\\uff1f\\n\\u672c\\u5355\\u5143\\u7ed3\\u675f\\u4e86\\uff0c \\u4f60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u7528\\u753b\\u56fe\\u7684\\u65b9\\u6cd5\\u89e3\\u51b3\\u95ee\\u9898\\u5bb9\\u6613\\u7406\\u89e3\\u3002\\n\\u6211\\u7684\\u6536\\u83b7\\u662f\\uff1a\\n\\uff082\\uff09\\u53bb\\u52a8\\u7269\\u56ed\\u7684\\u4e00\\u5171\\u6709 \\uff08 \\uff09\\u4eba\\u3002\\n\\uff083\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\u3002\\n\\u5b66\\u4e60\\u4e2d\\u6700\\u6709\\u8da3\\u7684\\u4e8b\\u60c5\\u662f\\u4ec0\\u4e48\\uff1f\\n\\u8fdb\\u4e00\\u6b65\\u8ba4\\u8bc6\\u4e86\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\uff0c \\u8fd8\\u4f1a\\u6c42\\u4e00\\u4e2a\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u4e86\\u3002\\n\\u5b66\\u4f1a\\u4e86\\u4e58\\u6570\\u662f\\u4e00\\u4f4d\\u6570\\u7684\\u4e58\\u6cd5\\u2026\\u2026\\n\\u7528\\u6570\\u6570\\u7684\\u65b9\\u6cd5\\u53ef\\u4ee5\\u4f30\\u8ba1\\u51fa30 \\u79d2\\u7684\\u65f6\\u95f4\\uff0c\\u5f88\\u6709\\u610f\\u601d\\uff01\\n1 5 9 0 \\u00d7 \\u8fd9\\u5b66\\u671f\\u5b66\\u4e60\\u6709\\u4ec0\\u4e48\\u6536\\u83b7\\uff1f\\n\\u8bf7\\u4f60\\u7528\\u81ea\\u5df1\\u7684\\u65b9\\u6cd5\\u6574\\u7406\\u4e00\\u4e0b\\u3002\\n\\u8ba4\\u8bc6\\u4e86\\u5206\\u6570\\u2026\\u2026\\n\\u8ba4\\u8bc6\\u4e86\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u2026\\u2026\\n1 \\u65f6= 60 \\u5206\\n1 \\u5206= 60 \\u79d2\\u603b\\u590d\\u4e60\\u6210\\u957f\\u5c0f\\u6863\\u6848\\u4ece\\u516c\\u6c11\\u8eab\\u4efd\\u53f7\\u7801\\u4e2d\\u53ef\\u4ee5\\u77e5\\u9053\\u4e00\\u4e2a\\u4eba\\u7684\\u751f\\u65e5\\uff0c \\u771f\\u6709\\u8da3\\uff01\\n\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u4e00\\u4e2a\\u7528\\u52a0\\u6cd5\\u6216\\u51cf\\u6cd5\\u8ba1\\u7b97\\u7684\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n1\\u5c0f\\u65f6\\u98de\\u884c\\u7ea6900\\uff08 \\uff09\\u3002\\n\\u6700\\u5927\\u8d77\\u98de\\u8d28\\u91cf\\u7ea672\\uff08 \\uff09\\u3002\\n\\u673a\\u8eab\\u5168\\u957f\\u7ea639\\uff08 \\uff09\\u3002\\n\\u5728\\u53f3\\u56fe\\u4e0a\\u753b\\u51fa\\u98de\\u673a\\u7684\\u8d77\\u98de\\u65f6\\u95f4\\u3002\\n1907+690= \\uff08\\u5343\\u7c73\\uff09 -2541= \\uff08\\u5343\\u7c73\\uff09\\n\\uff081\\uff09\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u5355\\u4f4d\\u3002\\n\\uff083\\uff09\\u4e00\\u67b6\\u98de\\u673a\\u5148\\u4ece\\u5317\\u4eac\\u98de\\u5230\\u5e7f\\u5dde\\uff0c\\u518d\\u98de\\u884c690 \\u5343\\u7c73\\u5230\\u4e09\\u4e9a\\uff0c \\u4e00\\u5171\\u98de\\u884c\\u4e86\\u591a\\u5c11\\u5343\\u7c73\\uff1f\\n\\u6bd4\\u4ece\\u5317\\u4eac\\u76f4\\u63a5\\u98de\\u5230\\u4e09\\u4e9a\\u591a\\u98de\\u591a\\u5c11\\u5343\\u7c73\\uff1f\\n\\u518d\\u8fc720 \\u5206\\u949f\\uff0c\\u98de\\u5f80\\u6210\\u90fd\\u7684\\u98de\\u673a\\u5c31\\u8981\\u8d77\\u98de\\u4e86\\u3002\\n\\u8ba1\\u7b97\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u3001\\u51cf\\u6cd5\\u8981\\u6ce8\\u610f\\u4ec0\\u4e48\\uff1f\\n\\u822a\\u7ebf\\u5317\\u4eac\\u2014\\u6210\\u90fd\\u5317\\u4eac\\u2014\\u5e7f\\u5dde\\u5317\\u4eac\\u2014\\u4e09\\u4e9a \\u5317\\u4eac\\u2014\\u4e4c\\u9c81\\u6728\\u9f50\\u98de\\u884c\\u91cc\\u7a0b/ \\u5343\\u7c73 1542 1907 2541 2464\\n\\uff084\\uff091\\u67b6\\u98de\\u673a\\u53ef\\u4ee5\\u8f7d\\u5ba2180 \\u4eba\\uff0c3\\u67b6\\u8fd9\\u6837\\u7684\\u98de\\u673a\\u53ef\\u4ee5\\u8f7d\\u5ba2\\u591a\\u5c11\\u4eba\\uff1f\\n\\u4f30\\u4e00\\u4f30\\uff0c5 \\u67b6\\u8fd9\\u6837\\u7684\\u98de\\u673a\\u5927\\u7ea6\\u53ef\\u4ee5\\u8f7d\\u5ba2\\u591a\\u5c11\\u4eba\\u3002\\n\\u7528\\u4e24\\u4e2a\\u957f\\u662f6 \\u5398\\u7c73\\u3001\\u5bbd\\u662f3\\u5398\\u7c73\\u7684\\u957f\\u65b9\\u5f62\\u53ef\\u4ee5\\u62fc\\u6210\\u4e00\\u4e2a\\u957f\\u65b9\\u5f62\\uff0c \\u4e5f\\u53ef\\u4ee5\\u62fc\\u6210\\u4e00\\u4e2a\\u6b63\\u65b9\\u5f62\\u3002\\n\\u5b83\\u4eec\\u7684\\u5468\\u957f\\u5206\\u522b\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n180\\u00d7 3= \\uff08\\u4eba\\uff09 \\uff08\\u65f6\\uff09 = \\u5728\\u201c\\u5206\\u6570\\u5899\\u201d\\u91cc\\u4f60\\u80fd\\u627e\\u5230\\u54ea\\u4e9b\\u5206\\u6570\\uff1f\\n\\u628a\\u5b83\\u4eec\\u4ece\\u5c0f\\u5230\\u5927\\u6392\\u5217\\u8d77\\u6765\\u3002\\n1 \\u91cc\\u9762\\u6709\\u51e0\\u4e2a \\u3001\\u51e0\\u4e2a \\u3001\\u51e0\\u4e2a \\u2026\\u2026\\n\\u51e0\\u4e2a \\uff1f\\n\\u54ea\\u51e0\\u4e2a\\u5206\\u6570\\u76f8\\u52a0\\u7684\\u548c\\u7b49\\u4e8e1 \\uff1f\\n\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u5176\\u4ed6\\u6570\\u5b66\\u95ee\\u9898\\u5e76\\u89e3\\u7b54\\u5417\\uff1f\\n\\uff085\\uff09\\u98de\\u673a\\u4ece\\u5317\\u4eac\\u98de\\u5f80\\u897f\\u5b89\\u5927\\u7ea6\\u75282 \\u5c0f\\u65f6\\uff0c\\u98de\\u5f80\\u4e4c\\u9c81\\u6728\\u9f50\\u7528\\u7684\\u65f6\\u95f4\\u662f\\u98de\\u5f80\\u897f\\u5b89\\u76842 \\u500d\\u3002\\n\\u5317\\u4eac\\u98de\\u5f80\\u4e4c\\u9c81\\u6728\\u9f50\\u5927\\u7ea6\\u7528\\u51e0\\u5c0f\\u65f6\\uff1f\\n\\u4e0b\\u9762\\u662f\\u7528\\u5206\\u6570\\u780c\\u6210\\u7684\\u201c\\u5206\\u6570\\u5899\\u201d\\u3002\\n\\uff084\\uff09 \\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u8981\\u6ce8\\u610f\\u4e9b\\u4ec0\\u4e48\\uff1f\\n\\u5c0f\\u660e\\u5bb6\\u8d85\\u5e02\\u5b66\\u6821\\u4e66\\u5e97 5 \\u5398\\u7c73=\\uff08 \\uff09\\u6beb\\u7c73 4 \\u5343\\u7c73=\\uff08 \\uff09\\u7c73 8000 \\u5343\\u514b=\\uff08 \\uff09\\u5428 70 \\u5398\\u7c73=\\uff08 \\uff09\\u5206\\u7c73 3 \\u5206=\\uff08 \\uff09\\u79d2 120 \\u5206=\\uff08 \\uff09\\u65f6\\u8fd9\\u90e8\\u5f71\\u7247\\u653e\\u6620\\u4e86\\u591a\\u957f\\u65f6\\u95f4\\uff1f\\n\\u5c0f\\u660e\\u5bb6\\u5230\\u5b66\\u6821\\u67092500 \\u7c73\\uff0c\\u5230\\u8d85\\u5e02\\u67096000 \\u7c73\\u3002\\n\\u4e66\\u5e97\\u5230\\u8d85\\u5e02\\u6709 4000 \\u7c73\\u3002\\n\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u5355\\u4f4d\\u3002\\n\\uff081\\uff09\\u5317\\u4eac\\u5230\\u4e0a\\u6d77\\u7684\\u9ad8\\u901f\\u94c1\\u8def\\u957f1318\\uff08 \\uff09\\u3002\\n\\uff082\\uff09\\u4e00\\u888b\\u5927\\u7c73\\u91cd5\\uff08 \\uff09\\u3002\\n\\uff083\\uff09\\u4e00\\u4e2a\\u9e2d\\u86cb\\u7ea6\\u91cd60\\uff08 \\uff09\\u3002\\n\\uff084\\uff09\\u4e00\\u90e8\\u624b\\u673a\\u5927\\u7ea6\\u539a1\\uff08 \\uff09\\u3002\\n\\uff081\\uff09 \\u5b66\\u6821\\u5230\\u8d85\\u5e02\\u7684\\u8ddd\\u79bb\\u662f\\uff08 \\uff09\\u7c73\\uff0c\\u4e66\\u5e97\\u5230\\u5b66\\u6821\\u7684\\u8ddd\\u79bb\\u662f \\uff08 \\uff09\\u7c73\\u3002\\n\\uff082\\uff09\\u5c0f\\u660e\\u5bb6\\u5230\\u4e66\\u5e97\\u7684\\u8ddd\\u79bb\\u662f\\uff08 \\uff09\\u7c73\\uff0c\\u5408\\uff08 \\uff09\\u5343\\u7c73\\u3002\\n\\u5728\\uff08 \\uff09\\u91cc\\u586b\\u4e0a\\u9002\\u5f53\\u7684\\u6570\\u3002\\n\\u592a\\u9707\\u64bc\\u5566\\uff01\\n\\u795e\\u5947\\u7684\\u5b87\\u5b99 2 05 2 50 \\u4e0b\\u5348 175+62 985-423 259+148 627+86 806-714 325+464 310-207 804-546 \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\uff0c\\u80fd\\u53e3\\u7b97\\u7684\\u7528\\u53e3\\u7b97\\u3002\\n\\u5c55\\u89c8\\u9986\\u4e00\\u5929\\u552e\\u51fa870 \\u5f20\\u95e8\\u7968\\uff0c\\u6bcf\\u5f208 \\u5143\\u3002\\n\\u4e00\\u5171\\u6536\\u5165\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff081\\uff09\\u7b14\\u888b\\u7684\\u4ef7\\u94b1\\u662f\\u4e09\\u89d2\\u5c3a\\u7684\\u51e0\\u500d\\uff1f\\n\\uff082\\uff09\\u5f69\\u7b14\\u7684\\u4ef7\\u94b1\\u662f\\u4e09\\u89d2\\u5c3a\\u76849\\u500d\\u3002\\n\\u4e00\\u76d2\\u5f69\\u7b14\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff083\\uff09\\u7b14\\u888b\\u7684\\u4ef7\\u94b1\\u662f\\u94a2\\u7b14\\u76842\\u500d\\u3002\\n\\u4e00\\u652f\\u94a2\\u7b14\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff084\\uff09\\u4f60\\u8fd8\\u80fd\\u63d0\\u51fa\\u54ea\\u4e9b\\u6570\\u5b66\\u95ee\\u9898\\uff1f\\n\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n4 \\u5143 16 \\u5143 \\uff08 \\uff09\\u5143 \\uff08 \\uff09\\u5143 \\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002\\n\\uff08\\u5355\\u4f4d\\uff1a\\u5398\\u7c73\\uff09 \\u53f3\\u56fe\\u4e2d\\u5c0f\\u6b63\\u65b9\\u5f62\\u7684\\u8fb9\\u957f\\u662f10 \\u5398\\u7c73\\uff0c \\u5927\\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f\\u662f\\u591a\\u5c11\\uff1f\\n\\u5c0f\\u519b\\u521d\\u4e2d\\u6bd5\\u4e1a\\u4e86\\uff0c\\u5047\\u671f\\u548c\\u7238\\u7238\\u5988\\u5988\\u53bb\\u65c5\\u6e38\\u3002\\n\\u56de\\u6765\\u8fd8\\u4e58\\u5750\\u540c\\u6837\\u7968\\u4ef7\\u7684\\u706b\\u8f66\\uff0c\\u8fd9\\u6b21\\u65c5\\u6e38\\u4e70\\u706b\\u8f66\\u7968\\u4e00\\u5171\\u82b1\\u4e86\\u591a\\u5c11\\u94b1\\uff1f\\n\\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\uff08 \\uff09 \\u4e00\\u5f20\\u957f\\u65b9\\u5f62\\u7eb8\\uff0c\\u957f30 \\u5398\\u7c73\\uff0c\\u5bbd21 \\u5398\\u7c73\\u3002\\n\\u4ece\\u8fd9\\u5f20\\u7eb8\\u4e0a\\u526a\\u4e0b\\u4e00\\u4e2a\\u6700\\u5927\\u7684\\u6b63\\u65b9\\u5f62\\u3002\\n\\u6b63\\u65b9\\u5f62\\u7684\\u5468\\u957f\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n\\u5269\\u4e0b\\u7684\\u56fe\\u5f62\\u7684\\u5468\\u957f\\u662f\\u591a\\u5c11\\u5398\\u7c73\\uff1f\\n\\u5206\\u9488\\u4ece\\u201c12\\u201d\\u8f6c\\u5230\\u4e0b\\u9762\\u5404\\u4e2a\\u4f4d\\u7f6e\\uff0c\\u6240\\u7ecf\\u8fc7\\u7684\\u533a\\u57df\\u5360\\u6574\\u4e2a\\u949f\\u9762\\u7684\\u51e0\\u5206\\u4e4b\\u51e0\\uff1f\\n\\u7528\\u5206\\u6570\\u8868\\u793a\\u51fa\\u6765\\u3002\\n\\u4f60\\u77e5\\u9053\\u5206\\u522b\\u7ecf\\u8fc7\\u4e86\\u591a\\u5c11\\u5206\\u949f\\u5417\\uff1f\\n\\u6bcf\\u5f20\\u706b\\u8f66\\u7968215 \\u5143\\u3002\\n\\u5988\\u5988\\u505a16 \\u4e2a\\u5c0f\\u86cb\\u7cd5\\uff0c\\u7528\\u4e864 \\u4e2a\\u9e21\\u86cb\\u3002\\n\\uff081\\uff09\\u7167\\u8fd9\\u6837\\u8ba1\\u7b97\\uff0c12\\u4e2a\\u9e21\\u86cb\\u53ef\\u4ee5\\u505a\\u591a\\u5c11\\u4e2a\\u5c0f\\u86cb\\u7cd5\\uff1f\\n\\uff082\\uff09\\u5982\\u679c\\u8981\\u505a36\\u4e2a\\u5c0f\\u86cb\\u7cd5\\uff0c\\u9700\\u8981\\u591a\\u5c11\\u4e2a\\u9e21\\u86cb\\uff1f\\n\\u4e703 \\u5f20\\u7968\\u2026\\u2026\\n\\u674e\\u53d4\\u53d4\\u9760\\u5899\\u89d2\\u7528\\u7bf1\\u7b06\\u56f4\\u4e86\\u4e00\\u5757\\u957f\\u65b9\\u5f62\\u5730\\u7528\\u6765\\u517b\\u9e21\\u3002\\n\\u8fd9\\u5757\\u5730\\u957f 8 \\u7c73\\uff0c\\u5bbd6 \\u7c73\\uff0c\\u7bf1\\u7b06\\u957f\\u591a\\u5c11\\u7c73\\uff1f\\n\\u5174\\u534e\\u6751\\u524d\\u5e74\\u53ea\\u670916 \\u6237\\u4f7f\\u7528\\u5929\\u7136\\u6c14\\uff0c\\u53bb\\u5e74\\u4f7f\\u7528\\u5929\\u7136\\u6c14\\u7684\\u6237\\u6570\\u662f\\u524d\\u5e74\\u76844 \\u500d\\uff0c\\u4eca\\u5e74\\u4f7f\\u7528\\u5929\\u7136\\u6c14\\u7684\\u7528\\u6237\\u53c8\\u6bd4\\u53bb\\u5e74\\u589e\\u52a0\\u4e8620 \\u6237\\u3002\\n\\u4eca\\u5e74\\u4f7f\\u7528\\u5929\\u7136\\u6c14\\u7684\\u4e00\\u5171\\u6709\\u591a\\u5c11\\u6237\\uff1f\\n\\u7237\\u7237\\u4eca\\u5e7464 \\u5c81\\u3002\\n\\u5c0f\\u7ea2\\u7684\\u5e74\\u9f84\\u662f\\u7237\\u7237\\u7684 \\uff0c\\u7238\\u7238\\u7684\\u5e74\\u9f84\\u662f\\u5c0f\\u7ea2\\u76844 \\u500d\\u3002\\n\\u5c0f\\u7ea2\\u548c\\u7238\\u7238\\u5404\\u662f\\u591a\\u5c11\\u5c81\\uff1f\\n\\u8d27\\u67b6\\u4e0a\\u6446\\u653e\\u7740\\u5927\\u3001\\u4e2d\\u3001 \\u5c0f\\u4e09\\u79cd\\u89c4\\u683c\\u7684\\u7259\\u818f\\u3002\\n\\u5df2\\u77e5\\u5c0f\\u76d2\\u7259\\u818f\\u6bcf\\u76d250 \\u514b\\uff0c\\u6bcf\\u5c42\\u6446\\u653e\\u7684\\u7259\\u818f\\u603b\\u8d28\\u91cf\\u76f8\\u540c\\u3002\\n\\u5927\\u76d2\\u3001\\u4e2d\\u76d2\\u7259\\u818f\\u6bcf\\u76d2\\u5404\\u591a\\u5c11\\u514b\\uff1f\\n\\u5c0f\\u660e\\u53c2\\u52a0\\u731c\\u8c1c\\u6d3b\\u52a8\\uff0c\\u5f97\\u5230\\u4e86 5 \\u5206\\u548c2 \\u5206\\u7684\\u5956\\u7968\\u54046 \\u5f20\\u3002\\n\\u4ed6\\u60f3\\u5151\\u6362\\u4e00\\u7b52\\u5f69\\u8272\\u94c5\\u7b14\\uff0c\\u6709\\u51e0\\u79cd\\u4ed8\\u5956\\u7968\\u7684\\u65b9\\u5f0f\\uff1f\\n\\u5982\\u679c\\u5151\\u6362\\u4e00\\u76d2\\u6c34\\u5f69\\u7b14\\u5462\\uff1f\\n+ + \\u5728\\u91cc\\u586b\\u4e0a\\u5408\\u9002\\u7684\\u6570\\u3002\\n30 \\u5206 20 \\u5206 \\u540c\\u5b66\\u4eec\\uff0c\\u8fd9\\u5b66\\u671f\\u8981\\u7ed3\\u675f\\u4e86\\uff0c\\u7ed9\\u81ea\\u5df1\\u7684\\u8868\\u73b0\\u753b\\u4e0a\\u5c0f\\u7ea2\\u82b1\\u5427\\uff01\\n\\u5b66\\u4e60\\u8868\\u73b0\\u559c\\u6b22\\u5b66\\u4e60\\u6570\\u5b66\\u613f\\u610f\\u53c2\\u52a0\\u6570\\u5b66\\u6d3b\\u52a8\\u4e0a\\u8bfe\\u4e13\\u5fc3\\u542c\\u8bb2\\u79ef\\u6781\\u601d\\u8003\\u8001\\u5e08\\u63d0\\u51fa\\u7684\\u95ee\\u9898\\u4e3b\\u52a8\\u4e3e\\u624b\\u53d1\\u8a00\\u53d1\\u73b0\\u5e76\\u63d0\\u51fa\\u6570\\u5b66\\u95ee\\u9898\\u6562\\u4e8e\\u628a\\u81ea\\u5df1\\u7684\\u60f3\\u6cd5\\u8bb2\\u7ed9\\u540c\\u5b66\\u542c\\u613f\\u610f\\u548c\\u540c\\u5b66\\u8ba8\\u8bba\\u5b66\\u4e60\\u4e2d\\u7684\\u95ee\\u9898\\u8ba4\\u771f\\u5b8c\\u6210\\u4f5c\\u4e1a\\u4f60\\u89c9\\u5f97\\u81ea\\u5df1\\u8fd8\\u5e94\\u8be5\\u5728\\u54ea\\u4e9b\\u65b9\\u9762\\u66f4\\u52aa\\u529b\\u4e9b\\uff1f", "source_extraction": {"mode": "ocr", "is_thin": false, "char_count": 25309, "files": [{"file": "\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf", "file_name": "\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf", "engine": "hybrid", "char_count": 25281, "used_ocr": true, "pages_total": 122, "pages_text": 119, "pages_ocr": 1, "pages_empty": 0, "ocr_available": true}]}, "knowledge_graph": {"version": 1, "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards", "source_chars": 22000, "generated_at": "2026-08-13T11:05:59.402687", "nodes": [{"id": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "kind": "course", "title": "\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66_\\u00b7_\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "chapter_id": null, "chapter_code": null, "order_index": 0, "summary": "\\u672c\\u8bfe\\u7a0b\\u4f9d\\u636e\\u6559\\u80b2\\u90e8\\u5ba1\\u5b9a2022\\u5e74\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u300a\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u300b\\u7f16\\u5199\\uff0c\\u6db5\\u76d6\\u65f6\\u3001\\u5206\\u3001\\u79d2\\uff0c\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff0c\\u6d4b\\u91cf\\uff0c\\u500d\\u7684\\u8ba4\\u8bc6\\uff0c\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\uff0c\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\uff0c\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u7b49\\u5185\\u5bb9\\uff0c\\u65e8\\u5728\\u57f9\\u517b\\u5b66\\u751f\\u7684\\u6570\\u611f\\u3001\\u91cf\\u611f\\u3001\\u8fd0\\u7b97\\u80fd\\u529b\\u3001\\u51e0\\u4f55\\u76f4\\u89c2\\u548c\\u903b\\u8f91\\u63a8\\u7406\\u80fd\\u529b\\u3002", "study_suggestion": "\\u4ece\\u4e2d\\u5fc3\\u8bfe\\u7a0b\\u8282\\u70b9\\u5c55\\u5f00\\u5230\\u5404\\u7ae0\\uff0c\\u518d\\u8fdb\\u5165\\u5177\\u4f53\\u77e5\\u8bc6\\u70b9\\u5b66\\u4e60\\u3002", "textbook_excerpt": "# \\u6587\\u4ef6\\uff1a\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf \\u6559\\u80b2\\u90e8\\u5ba1\\u5b9a 2022 \\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u6c11\\u6559\\u80b2\\u51fa\\u7248\\u793e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66 \\u00b7\\u5317 \\u4eac\\u00b7 \\u4eba\\u6c11\\u6559\\u80b2\\u51fa\\u7248\\u793e \\u8bfe\\u7a0b\\u6559\\u6750\\u7814\\u7a76\\u6240\\u5c0f\\u5b66\\u6570\\u5b66\\u6559\\u6750\\u7f16\\u59d4\\u4f1a\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66 \\u6570\\u5b66 \\u4e09\\u5e74\\u7ea7 \\u4e0a\\u518c\\u4eba\\u6c11\\u6559\\u80b2\\u51fa\\u7248\\u793e \\u8bfe\\u7a0b\\u6559\\u6750\\u7814\\u7a76\\u6240\\u5c0f\\u5b66\\u6570\\u5b66\\u6559\\u6750\\u7f16\\u59d4\\u4f1a\\u51fa \\u7248 \\uff08\\u5317\\u4eac\\u5e02\\u6d77\\u6dc0\\u533a\\u4e2d\\u5173\\u6751\\u5357\\u5927\\u885717 \\u53f7\\u96621 \\u53f7\\u697c \\u90ae\\u7f16\\uff1a100081\\uff09\\u7f51 \\u5740 http://www.pep.com.cn \\u91cd \\u5370 \\u00d7\\u00d7\\u00d7 \\u51fa\\u7248\\u793e\\u53d1 \\u884c \\u00d7\\u00d7\\u00d7 \\u65b0\\u534e\\u4e66\\u5e97\\u5370 \\u5237 \\u00d7\\u00d7\\u00d7 \\u5370\\u5237\\u5382\\u7248 \\u6b21 2022 \\u5e748 \\u6708\\u7b2c2 \\u7248\\u5370 \\u6b21 \\u5e74 \\u6708\\u7b2c \\u6b21\\u5370\\u5237\\u5f00 \\u672c 787 \\u6beb\\u7c73\\u00d71092 \\u6beb\\u7c73 1/16 \\u5370 \\u5f20 7.5 \\u5b57 \\u6570 150 \\u5343\\u5b57\\u5370 \\u6570 \\u518c\\u4e66 \\u53f7 ISBN 978-7-107-36924-7 \\u5b9a \\u4ef7 \\u5143 \\u7248\\u6743\\u6240\\u6709\\u00b7\\u672a\\u7ecf\\u8bb8\\u53ef\\u4e0d\\u5f97\\u91c7\\u7528\\u4efb\\u4f55\\u65b9\\u5f0f\\u64c5\\u81ea\\u590d\\u5236\\u6216\\u4f7f\\u7528\\u672c\\u4ea7\\u54c1\\u4efb\\u4f55\\u90e8\\u5206\\u00b7\\u8fdd\\u8005\\u5fc5\\u7a76\\u5982\\u53d1\\u73b0\\u5370\\u3001\\u88c5\\u8d28\\u91cf\\u95ee\\u9898\\uff0c\\u5f71\\u54cd\\u9605\\u8bfb\\uff0c\\u8bf7\\u4e0e\\u672c\\u793e\\u8054\\u7cfb\\u3002 \\u7535\\u8bdd\\uff1a400-81\\u2026", "key_points": [], "grounded_on_textbook": true}, {"id": "chapter-ch1-be1aac29", "kind": "chapter", "title": "\\u65f6\\u3001\\u5206\\u3001\\u79d2", "chapter_id": "be1aac29-6805-4916-878c-3670837bf554", "chapter_code": "ch1", "order_index": 1, "summary": "\\u672c\\u5355\\u5143\\u8ba4\\u8bc6\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u201c\\u79d2\\u201d\\uff0c\\u638c\\u63e1\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\u5173\\u7cfb\\uff081\\u5206=60\\u79d2\\uff09\\uff0c\\u5b66\\u4f1a\\u8fdb\\u884c\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u7b80\\u5355\\u6362\\u7b97\\uff0c\\u5e76\\u80fd\\u8ba1\\u7b97\\u7b80\\u5355\\u7684\\u7ecf\\u8fc7\\u65f6\\u95f4\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u79d2\\u7684\\u8ba4\\u8bc6\\u3001\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\uff081\\u5206=60\\u79d2\\uff09\\u3001\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\u3001\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002 \\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002 \\u60f3\\u4e00\\u60f3\\uff1a3 \\u5206=\\uff08 \\uff09\\u79d2\\u2026", "key_points": ["\\u79d2\\u7684\\u8ba4\\u8bc6", "\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\uff081\\u5206=60\\u79d2\\uff09", "\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97", "\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97"], "grounded_on_textbook": true}, {"id": "concept-ch1-\\u79d2\\u7684\\u8ba4\\u8bc6-0", "kind": "concept", "title": "\\u79d2\\u7684\\u8ba4\\u8bc6", "chapter_id": "be1aac29-6805-4916-878c-3670837bf554", "chapter_code": "ch1", "order_index": 101, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u201d\\u5355\\u5143\\u3002\\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\uff0c\\u7528\\u4e8e\\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\u3002", "study_suggestion": "\\u2460\\u89c2\\u5bdf\\u949f\\u8868\\uff0c\\u6307\\u51fa\\u79d2\\u9488\\u5e76\\u6570\\u4e00\\u6570\\u5b83\\u8d701\\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u3002\\u2461\\u4f53\\u9a8c1\\u79d2\\uff1a\\u542c\\u949f\\u8868\\u6ef4\\u7b54\\u58f0\\uff0c\\u611f\\u53d71\\u79d2\\u7684\\u957f\\u77ed\\u3002\\u2462\\u5c1d\\u8bd5\\u57281\\u79d2\\u5185\\u5b8c\\u6210\\u4e00\\u4e2a\\u7b80\\u5355\\u52a8\\u4f5c\\uff0c\\u5982\\u62cd\\u624b\\u4e00\\u6b21\\u3002", "textbook_excerpt": "", "key_points": ["\\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002", "\\u79d2\\u9488\\u8d701\\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1\\u79d2\\u3002", "\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\u662f60\\u79d2\\uff0c\\u53731\\u5206\\u949f\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch1-\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u73871\\u520660\\u79d2-1", "kind": "concept", "title": "\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u7387\\uff081\\u5206=60\\u79d2\\uff09", "chapter_id": "be1aac29-6805-4916-878c-3670837bf554", "chapter_code": "ch1", "order_index": 102, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u201d\\u5355\\u5143\\u3002\\u5206\\u548c\\u79d2\\u4e4b\\u95f4\\u7684\\u8fdb\\u7387\\u662f60\\uff0c\\u53731\\u5206\\u7b49\\u4e8e60\\u79d2\\u3002", "study_suggestion": "\\u2460\\u719f\\u8bb01\\u5206=60\\u79d2\\uff0c\\u5e76\\u9ed8\\u5199\\u51e0\\u904d\\u3002\\u2461\\u505a\\u6362\\u7b97\\u7ec3\\u4e60\\uff1a\\u59822\\u5206=\\uff08 \\uff09\\u79d2\\uff0c3\\u5206=\\uff08 \\uff09\\u79d2\\u3002\\u2462\\u7528\\u949f\\u8868\\u5b9e\\u9645\\u89c2\\u5bdf\\u5206\\u9488\\u548c\\u79d2\\u9488\\u7684\\u8054\\u52a8\\uff0c\\u52a0\\u6df1\\u7406\\u89e3\\u3002", "textbook_excerpt": "", "key_points": ["\\u5206\\u9488\\u8d701\\u5c0f\\u683c\\u662f1\\u5206\\u949f\\uff0c\\u540c\\u65f6\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\u662f60\\u79d2\\u3002", "\\u8fdb\\u884c\\u5206\\u79d2\\u6362\\u7b97\\u65f6\\uff0c\\u8981\\u7262\\u8bb0\\u8fdb\\u7387\\u662f60\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch1-\\u65f6\\u5206\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97-2", "kind": "concept", "title": "\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97", "chapter_id": "be1aac29-6805-4916-878c-3670837bf554", "chapter_code": "ch1", "order_index": 103, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u201d\\u5355\\u5143\\u3002\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u76f8\\u90bb\\u5355\\u4f4d\\u4e4b\\u95f4\\u7684\\u8fdb\\u7387\\u90fd\\u662f60\\uff0c\\u6362\\u7b97\\u65f6\\u9700\\u4e58\\u6216\\u9664\\u4ee560\\u3002", "study_suggestion": "\\u2460\\u719f\\u8bb0\\u8fdb\\u7387\\u8868\\uff1a\\u65f6\\u2192\\u5206\\u2192\\u79d2\\uff0c\\u76f8\\u90bb\\u8fdb\\u738760\\u3002\\u2461\\u7ec3\\u4e60\\u5355\\u540d\\u6570\\u6362\\u7b97\\uff1a\\u59823\\u65f6=\\uff08 \\uff09\\u5206\\uff0c120\\u79d2=\\uff08 \\uff09\\u5206\\u3002\\u2462\\u7ec3\\u4e60\\u590d\\u540d\\u6570\\u6362\\u7b97\\uff1a\\u59822\\u520615\\u79d2=\\uff08 \\uff09\\u79d2\\uff0c\\u5e76\\u4e92\\u76f8\\u51fa\\u9898\\u3002", "textbook_excerpt": "", "key_points": ["\\u9ad8\\u7ea7\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u4f4e\\u7ea7\\u5355\\u4f4d\\uff1a\\u4e58\\u4ee5\\u8fdb\\u7387\\uff0c\\u59822\\u65f6=2\\u00d760=120\\u5206\\u3002", "\\u4f4e\\u7ea7\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u9ad8\\u7ea7\\u5355\\u4f4d\\uff1a\\u9664\\u4ee5\\u8fdb\\u7387\\uff0c\\u5982180\\u5206=180\\u00f760=3\\u65f6\\u3002", "\\u590d\\u540d\\u6570\\u6362\\u7b97\\uff1a\\u59821\\u520640\\u79d2=60\\u79d2+40\\u79d2=100\\u79d2\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch1-\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97-3", "kind": "concept", "title": "\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97", "chapter_id": "be1aac29-6805-4916-878c-3670837bf554", "chapter_code": "ch1", "order_index": 104, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u65f6\\u3001\\u5206\\u3001\\u79d2\\u201d\\u5355\\u5143\\u3002\\u8ba1\\u7b97\\u7ecf\\u8fc7\\u65f6\\u95f4\\uff0c\\u53ef\\u4ee5\\u7528\\u7ed3\\u675f\\u65f6\\u523b\\u51cf\\u53bb\\u5f00\\u59cb\\u65f6\\u523b\\uff0c\\u6216\\u5206\\u6bb5\\u8ba1\\u7b97\\u3002", "study_suggestion": "\\u2460\\u7528\\u949f\\u8868\\u6a21\\u578b\\u62e8\\u51fa\\u5f00\\u59cb\\u548c\\u7ed3\\u675f\\u65f6\\u523b\\uff0c\\u76f4\\u89c2\\u6570\\u51fa\\u7ecf\\u8fc7\\u65f6\\u95f4\\u3002\\u2461\\u7ec3\\u4e60\\u8ba1\\u7b97\\uff1a\\u5982\\u4ece9:15\\u52309:40\\u7ecf\\u8fc7\\u591a\\u957f\\u65f6\\u95f4\\u3002\\u2462\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff1a\\u5982\\u5c0f\\u660e7:30\\u79bb\\u5bb6\\uff0c7:45\\u5230\\u6821\\uff0c\\u6c42\\u8def\\u4e0a\\u7528\\u65f6\\u3002", "textbook_excerpt": "", "key_points": ["\\u7ecf\\u8fc7\\u65f6\\u95f4=\\u7ed3\\u675f\\u65f6\\u523b-\\u5f00\\u59cb\\u65f6\\u523b\\u3002", "\\u8ba1\\u7b97\\u65f6\\u6ce8\\u610f\\u5355\\u4f4d\\u7edf\\u4e00\\uff0c\\u59828:20-8:05=15\\u5206\\u949f\\u3002", "\\u5982\\u679c\\u5206\\u949f\\u4e0d\\u591f\\u51cf\\uff0c\\u53ef\\u4ee5\\u501f1\\u5c0f\\u65f6\\u5316\\u4f5c60\\u5206\\u518d\\u51cf\\u3002", "\\u4e5f\\u53ef\\u4ee5\\u7528\\u6570\\u683c\\u5b50\\u7684\\u65b9\\u6cd5\\uff1a\\u5206\\u9488\\u8d70\\u51e0\\u4e2a\\u5927\\u683c\\u5c31\\u662f\\u51e0\\u5206\\u949f\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch2-275d340a", "kind": "chapter", "title": "\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09", "chapter_id": "275d340a-e2e0-4976-9241-9140bd43f4f3", "chapter_code": "ch2", "order_index": 2, "summary": "\\u672c\\u5355\\u5143\\u5b66\\u4e60\\u4e24\\u4f4d\\u6570\\u52a0\\u3001\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff0c\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u3001\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff0c\\u4ee5\\u53ca\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u3002\\u53e3\\u7b97\\u65f6\\u628a\\u4e24\\u4f4d\\u6570\\u62c6\\u6210\\u6574\\u5341\\u6570\\u548c\\u4e00\\u4f4d\\u6570\\u5206\\u522b\\u76f8\\u52a0\\u51cf\\uff0c\\u7b14\\u7b97\\u65f6\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u7b97\\u8d77\\uff0c\\u4f30\\u7b97\\u65f6\\u628a\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6570\\u6216\\u6574\\u767e\\u6570\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\u3001\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09\\u3001\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09\\u3001\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09 \\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002 \\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002\\u2026", "key_points": ["\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09", "\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09", "\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09", "\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09", "\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff08\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09"], "grounded_on_textbook": true}, {"id": "concept-ch2-\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u62c6\\u6570\\u6cd5-0", "kind": "concept", "title": "\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09", "chapter_id": "275d340a-e2e0-4976-9241-9140bd43f4f3", "chapter_code": "ch2", "order_index": 201, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\uff0c\\u901a\\u8fc7\\u62c6\\u6570\\u8f6c\\u5316\\u4e3a\\u6574\\u5341\\u6570\\u52a0\\u6574\\u5341\\u6570\\u3001\\u4e2a\\u4f4d\\u6570\\u52a0\\u4e2a\\u4f4d\\u6570\\uff0c\\u518d\\u5408\\u5e76\\u7ed3\\u679c\\u3002", "study_suggestion": "\\u2460\\u591a\\u7ec3\\u4e60\\u62c6\\u6570\\u53e3\\u7b97\\uff0c\\u5982\\u968f\\u673a\\u51fa\\u4e24\\u4f4d\\u6570\\u52a0\\u6cd5\\u9898\\uff0c\\u5148\\u62c6\\u540e\\u52a0\\u3002\\u2461\\u6ce8\\u610f\\u8fdb\\u4f4d\\u60c5\\u51b5\\uff0c\\u53ef\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u518d\\u7b97\\u5341\\u4f4d\\u3002\\u2462\\u7528\\u7ad6\\u5f0f\\u9a8c\\u8bc1\\u53e3\\u7b97\\u7ed3\\u679c\\uff0c\\u786e\\u4fdd\\u6b63\\u786e\\u3002", "textbook_excerpt": "", "key_points": ["\\u62c6\\u6570\\u6cd5\\uff1a\\u5c06\\u4e00\\u4e2a\\u52a0\\u6570\\u62c6\\u6210\\u6574\\u5341\\u6570\\u548c\\u4e00\\u4f4d\\u6570\\uff0c\\u5206\\u522b\\u4e0e\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\u76f8\\u52a0\\u3002", "\\u4f8b\\u5982\\uff1a35+34\\uff0c\\u5148\\u7b9735+30=65\\uff0c\\u518d\\u7b9765+4=69\\u3002", "\\u4e5f\\u53ef\\u4ee5\\u4e24\\u4e2a\\u6570\\u90fd\\u62c6\\uff1a30+30=60\\uff0c5+4=9\\uff0c60+9=69\\u3002", "\\u6ce8\\u610f\\u8fdb\\u4f4d\\uff1a\\u4e2a\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c\\u8981\\u5411\\u5341\\u4f4d\\u8fdb1\\u3002", "\\u6613\\u9519\\u70b9\\uff1a\\u5fd8\\u8bb0\\u8fdb\\u4f4d\\u6216\\u62c6\\u6570\\u65f6\\u5f04\\u9519\\u6570\\u4f4d\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch2-\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u62c6\\u6570\\u6cd5-1", "kind": "concept", "title": "\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\uff08\\u62c6\\u6570\\u6cd5\\uff09", "chapter_id": "275d340a-e2e0-4976-9241-9140bd43f4f3", "chapter_code": "ch2", "order_index": 202, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\uff0c\\u901a\\u8fc7\\u62c6\\u6570\\u8f6c\\u5316\\u4e3a\\u6574\\u5341\\u6570\\u51cf\\u6574\\u5341\\u6570\\u3001\\u4e2a\\u4f4d\\u6570\\u51cf\\u4e2a\\u4f4d\\u6570\\uff0c\\u518d\\u5408\\u5e76\\u7ed3\\u679c\\u3002", "study_suggestion": "\\u2460\\u7ec3\\u4e60\\u62c6\\u6570\\u53e3\\u7b97\\uff0c\\u5982\\u968f\\u673a\\u51fa\\u4e24\\u4f4d\\u6570\\u51cf\\u6cd5\\u9898\\uff0c\\u5148\\u62c6\\u540e\\u51cf\\u3002\\u2461\\u6ce8\\u610f\\u9000\\u4f4d\\u60c5\\u51b5\\uff0c\\u53ef\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u518d\\u7b97\\u5341\\u4f4d\\u3002\\u2462\\u7528\\u7ad6\\u5f0f\\u9a8c\\u8bc1\\u53e3\\u7b97\\u7ed3\\u679c\\uff0c\\u786e\\u4fdd\\u6b63\\u786e\\u3002", "textbook_excerpt": "", "key_points": ["\\u62c6\\u6570\\u6cd5\\uff1a\\u5c06\\u51cf\\u6570\\u62c6\\u6210\\u6574\\u5341\\u6570\\u548c\\u4e00\\u4f4d\\u6570\\uff0c\\u5206\\u522b\\u4ece\\u88ab\\u51cf\\u6570\\u4e2d\\u51cf\\u53bb\\u3002", "\\u4f8b\\u5982\\uff1a45-34\\uff0c\\u5148\\u7b9745-30=15\\uff0c\\u518d\\u7b9715-4=11\\u3002", "\\u6ce8\\u610f\\u9000\\u4f4d\\uff1a\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\u65f6\\uff0c\\u8981\\u4ece\\u5341\\u4f4d\\u90001\\u5f5310\\u3002", "\\u6613\\u9519\\u70b9\\uff1a\\u9000\\u4f4d\\u65f6\\u5fd8\\u8bb0\\u51cf1\\uff0c\\u6216\\u62c6\\u6570\\u65f6\\u5f04\\u9519\\u6570\\u4f4d\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch2-\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u8fdb\\u4f4d-2", "kind": "concept", "title": "\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u8fdb\\u4f4d\\uff09", "chapter_id": "275d340a-e2e0-4976-9241-9140bd43f4f3", "chapter_code": "ch2", "order_index": 203, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff0c\\u6ce8\\u610f\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u6ee1\\u5341\\u8fdb\\u4e00\\u3002", "study_suggestion": "\\u2460\\u591a\\u7ec3\\u4e60\\u7b14\\u7b97\\uff0c\\u6ce8\\u610f\\u8fdb\\u4f4d\\u6807\\u8bb0\\u3002\\u2461\\u7528\\u4f30\\u7b97\\u68c0\\u9a8c\\u7ed3\\u679c\\u662f\\u5426\\u5408\\u7406\\u3002\\u2462\\u4e0e\\u53e3\\u7b97\\u7ed3\\u5408\\uff0c\\u63d0\\u9ad8\\u8ba1\\u7b97\\u80fd\\u529b\\u3002", "textbook_excerpt": "", "key_points": ["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\u3002", "\\u4e2a\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c\\u5411\\u5341\\u4f4d\\u8fdb1\\uff1b\\u5341\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c\\u5411\\u767e\\u4f4d\\u8fdb1\\u3002", "\\u7b14\\u7b97\\u65f6\\uff0c\\u8fdb\\u4f4d\\u70b9\\u8981\\u6807\\u6e05\\u695a\\uff0c\\u907f\\u514d\\u9057\\u6f0f\\u3002", "\\u6613\\u9519\\u70b9\\uff1a\\u5fd8\\u8bb0\\u8fdb\\u4f4d\\u6216\\u8fdb\\u4f4d\\u540e\\u6ca1\\u6709\\u52a0\\u5230\\u4e0b\\u4e00\\u4f4d\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch2-\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u9000\\u4f4d-3", "kind": "concept", "title": "\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\uff08\\u9000\\u4f4d\\uff09", "chapter_id": "275d340a-e2e0-4976-9241-9140bd43f4f3", "chapter_code": "ch2", "order_index": 204, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff0c\\u6ce8\\u610f\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\uff0c\\u4e0d\\u591f\\u51cf\\u65f6\\u9000\\u4f4d\\u3002", "study_suggestion": "\\u2460\\u591a\\u7ec3\\u4e60\\u7b14\\u7b97\\uff0c\\u6ce8\\u610f\\u9000\\u4f4d\\u6807\\u8bb0\\u3002\\u2461\\u7528\\u4f30\\u7b97\\u68c0\\u9a8c\\u7ed3\\u679c\\u662f\\u5426\\u5408\\u7406\\u3002\\u2462\\u4e0e\\u53e3\\u7b97\\u7ed3\\u5408\\uff0c\\u63d0\\u9ad8\\u8ba1\\u7b97\\u80fd\\u529b\\u3002", "textbook_excerpt": "", "key_points": ["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\u3002", "\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u4ece\\u5341\\u4f4d\\u90001\\u5f5310\\uff1b\\u5341\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u4ece\\u767e\\u4f4d\\u90001\\u5f5310\\u3002", "\\u9000\\u4f4d\\u540e\\uff0c\\u88ab\\u51cf\\u6570\\u7684\\u76f8\\u5e94\\u6570\\u4f4d\\u8981\\u51cf1\\u3002", "\\u6613\\u9519\\u70b9\\uff1a\\u5fd8\\u8bb0\\u9000\\u4f4d\\u6216\\u9000\\u4f4d\\u540e\\u6ca1\\u6709\\u51cf1\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch2-\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u4f30\\u5927\\u6216\\u4f30\\u5c0f-4", "kind": "concept", "title": "\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\uff08\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09", "chapter_id": "275d340a-e2e0-4976-9241-9140bd43f4f3", "chapter_code": "ch2", "order_index": 205, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u7684\\u65b9\\u6cd5\\uff0c\\u6839\\u636e\\u95ee\\u9898\\u60c5\\u5883\\u9009\\u62e9\\u5408\\u9002\\u7684\\u4f30\\u7b97\\u7b56\\u7565\\uff08\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09\\u3002", "study_suggestion": "\\u2460\\u7ec3\\u4e60\\u5c06\\u6570\\u770b\\u6210\\u6574\\u5341\\u3001\\u6574\\u767e\\u6570\\u3002\\u2461\\u5206\\u6790\\u95ee\\u9898\\u60c5\\u5883\\uff0c\\u5224\\u65ad\\u662f\\u4f30\\u5927\\u8fd8\\u662f\\u4f30\\u5c0f\\u3002\\u2462\\u7528\\u4f30\\u7b97\\u7ed3\\u679c\\u4e0e\\u7cbe\\u786e\\u8ba1\\u7b97\\u5bf9\\u6bd4\\uff0c\\u4f53\\u4f1a\\u4f30\\u7b97\\u7684\\u5b9e\\u7528\\u6027\\u3002", "textbook_excerpt": "", "key_points": ["\\u4f30\\u7b97\\u65f6\\uff0c\\u5c06\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u3001\\u6574\\u767e\\u6570\\u3002", "\\u4f30\\u5927\\uff1a\\u5c06\\u6570\\u5f80\\u5927\\u4f30\\uff0c\\u7528\\u4e8e\\u5224\\u65ad\\u591f\\u4e0d\\u591f\\uff1b\\u4f30\\u5c0f\\uff1a\\u5c06\\u6570\\u5f80\\u5c0f\\u4f30\\uff0c\\u7528\\u4e8e\\u5224\\u65ad\\u662f\\u5426\\u4e0d\\u8db3\\u3002", "\\u6839\\u636e\\u95ee\\u9898\\u9700\\u8981\\uff0c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u4f30\\u7b97\\u7b56\\u7565\\u3002", "\\u6613\\u9519\\u70b9\\uff1a\\u4f30\\u7b97\\u7b56\\u7565\\u9009\\u62e9\\u4e0d\\u5f53\\uff0c\\u5bfc\\u81f4\\u5224\\u65ad\\u9519\\u8bef\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch3-d3a50c5f", "kind": "chapter", "title": "\\u6d4b\\u91cf", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 3, "summary": "\\u672c\\u5355\\u5143\\u5b66\\u4e60\\u6beb\\u7c73\\u3001\\u5206\\u7c73\\u3001\\u5343\\u7c73\\u548c\\u5428\\u7b49\\u957f\\u5ea6\\u4e0e\\u8d28\\u91cf\\u5355\\u4f4d\\uff0c\\u638c\\u63e1\\u76f8\\u90bb\\u5355\\u4f4d\\u95f4\\u7684\\u8fdb\\u7387\\u53ca\\u6362\\u7b97\\u65b9\\u6cd5\\uff0c\\u80fd\\u6839\\u636e\\u7269\\u4f53\\u5b9e\\u9645\\u9009\\u62e9\\u5408\\u9002\\u7684\\u5355\\u4f4d\\uff0c\\u5e76\\u8fd0\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u7b80\\u5355\\u5b9e\\u9645\\u95ee\\u9898\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u6d4b\\u91cf\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c73=10\\u6beb\\u7c73\\u3001\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c73=10\\u5398\\u7c73\\u30011\\u7c73=10\\u5206\\u7c73\\u3001\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c73=1000\\u7c73\\u3001\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5428=1000\\u5343\\u514b\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002 \\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002 \\u60f3\\u4e00\\u60f3\\uff1a3 \\u5206=\\uff08 \\uff09\\u79d2 1\\uff0c2\\uff0c\\u2026", "key_points": ["\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c73=10\\u6beb\\u7c73", "\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c73=10\\u5398\\u7c73\\u30011\\u7c73=10\\u5206\\u7c73", "\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c73=1000\\u7c73", "\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5428=1000\\u5343\\u514b", "\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5", "\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5"], "grounded_on_textbook": true}, {"id": "concept-ch3-\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c7310\\u6beb\\u7c73-0", "kind": "concept", "title": "\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c73=10\\u6beb\\u7c73", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 301, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6d4b\\u91cf\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u6beb\\u7c73\\u8fd9\\u4e00\\u8f83\\u5c0f\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u3002\\u6838\\u5fc3\\u662f\\u7406\\u89e31\\u5398\\u7c73\\u7b49\\u4e8e10\\u6beb\\u7c73\\uff0c\\u5e76\\u80fd\\u5728\\u5b9e\\u9645\\u4e2d\\u611f\\u77e5\\u6beb\\u7c73\\u7684\\u5927\\u5c0f\\u3002", "study_suggestion": "\\u2460\\u627e\\u4e00\\u627e\\u8eab\\u8fb9\\u539a\\u5ea6\\u7ea61\\u6beb\\u7c73\\u7684\\u7269\\u4f53\\uff0c\\u5982\\u786c\\u5e01\\uff0c\\u52a0\\u6df1\\u5370\\u8c61\\u3002\\u2461\\u7ec3\\u4e60\\u7528\\u5c3a\\u5b50\\u6d4b\\u91cf\\u5c0f\\u7269\\u4f53\\uff0c\\u5982\\u6a61\\u76ae\\uff0c\\u8bb0\\u5f55\\u6beb\\u7c73\\u6570\\u3002\\u2462\\u719f\\u8bb01\\u5398\\u7c73=10\\u6beb\\u7c73\\uff0c\\u5e76\\u505a\\u5355\\u4f4d\\u6362\\u7b97\\u7ec3\\u4e60\\u3002", "textbook_excerpt": "", "key_points": ["\\u6beb\\u7c73\\u662f\\u6bd4\\u5398\\u7c73\\u66f4\\u5c0f\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\uff0c\\u7528\\u5b57\\u6bcdmm\\u8868\\u793a\\u3002", "\\u6d4b\\u91cf\\u7269\\u4f53\\u957f\\u5ea6\\u65f6\\uff0c\\u5f53\\u9700\\u8981\\u66f4\\u7cbe\\u786e\\u65f6\\u7528\\u6beb\\u7c73\\u4f5c\\u5355\\u4f4d\\u3002", "\\u751f\\u6d3b\\u4e2d\\uff0c\\u786c\\u5e01\\u7684\\u539a\\u5ea6\\u3001\\u8eab\\u4efd\\u8bc1\\u7684\\u539a\\u5ea6\\u7b49\\u5927\\u7ea61\\u6beb\\u7c73\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch3-\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c7310\\u5398\\u7c731\\u7c7310\\u5206\\u7c73-1", "kind": "concept", "title": "\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c73=10\\u5398\\u7c73\\u30011\\u7c73=10\\u5206\\u7c73", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 302, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6d4b\\u91cf\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u5206\\u7c73\\u8fd9\\u4e00\\u957f\\u5ea6\\u5355\\u4f4d\\u3002\\u6838\\u5fc3\\u662f\\u638c\\u63e11\\u5206\\u7c73\\u7b49\\u4e8e10\\u5398\\u7c73\\uff0c1\\u7c73\\u7b49\\u4e8e10\\u5206\\u7c73\\uff0c\\u5e76\\u80fd\\u8fdb\\u884c\\u7b80\\u5355\\u6362\\u7b97\\u3002", "study_suggestion": "\\u2460\\u7528\\u624b\\u6bd4\\u52121\\u5206\\u7c73\\u7684\\u5927\\u81f4\\u957f\\u5ea6\\uff0c\\u5efa\\u7acb\\u8868\\u8c61\\u3002\\u2461\\u7ec3\\u4e60\\u7c73\\u3001\\u5206\\u7c73\\u3001\\u5398\\u7c73\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\uff0c\\u59822\\u7c73=20\\u5206\\u7c73\\u3002\\u2462\\u6d4b\\u91cf\\u8bfe\\u684c\\u9ad8\\u5ea6\\u7b49\\uff0c\\u7528\\u5206\\u7c73\\u4f5c\\u5355\\u4f4d\\u3002", "textbook_excerpt": "", "key_points": ["\\u5206\\u7c73\\u662f\\u6bd4\\u5398\\u7c73\\u5927\\u3001\\u6bd4\\u7c73\\u5c0f\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\uff0c\\u7528\\u5b57\\u6bcddm\\u8868\\u793a\\u3002", "\\u751f\\u6d3b\\u4e2d\\uff0c\\u624b\\u638c\\u7684\\u5bbd\\u5ea6\\u5927\\u7ea61\\u5206\\u7c73\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch3-\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c731000\\u7c73-2", "kind": "concept", "title": "\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c73=1000\\u7c73", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 303, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6d4b\\u91cf\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u5343\\u7c73\\u8fd9\\u4e00\\u8f83\\u5927\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u3002\\u6838\\u5fc3\\u662f\\u638c\\u63e11\\u5343\\u7c73\\u7b49\\u4e8e1000\\u7c73\\uff0c\\u5e76\\u7406\\u89e3\\u5343\\u7c73\\u5728\\u751f\\u6d3b\\u4e2d\\u7684\\u5e94\\u7528\\u3002", "study_suggestion": "\\u2460\\u5b9e\\u9645\\u8d701\\u5343\\u7c73\\uff0c\\u611f\\u53d7\\u5176\\u957f\\u5ea6\\u3002\\u2461\\u719f\\u8bb01\\u5343\\u7c73=1000\\u7c73\\uff0c\\u5e76\\u7ec3\\u4e60\\u6362\\u7b97\\u3002\\u2462\\u89c2\\u5bdf\\u8def\\u6807\\uff0c\\u4e86\\u89e3\\u8ddd\\u79bb\\u7528\\u5343\\u7c73\\u8868\\u793a\\u3002", "textbook_excerpt": "", "key_points": ["\\u5343\\u7c73\\u662f\\u6bd4\\u7c73\\u5927\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\uff0c\\u7528\\u5b57\\u6bcdkm\\u8868\\u793a\\u3002", "\\u8ba1\\u91cf\\u8f83\\u8fdc\\u8def\\u7a0b\\u65f6\\u5e38\\u7528\\u5343\\u7c73\\u4f5c\\u5355\\u4f4d\\uff0c\\u5982\\u516c\\u8def\\u957f\\u5ea6\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch3-\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u54281000\\u5343\\u514b-3", "kind": "concept", "title": "\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5428=1000\\u5343\\u514b", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 304, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6d4b\\u91cf\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u5428\\u8fd9\\u4e00\\u8f83\\u5927\\u7684\\u8d28\\u91cf\\u5355\\u4f4d\\u3002\\u6838\\u5fc3\\u662f\\u638c\\u63e11\\u5428\\u7b49\\u4e8e1000\\u5343\\u514b\\uff0c\\u5e76\\u4e86\\u89e3\\u5428\\u7684\\u5e94\\u7528\\u573a\\u666f\\u3002", "study_suggestion": "\\u2460\\u4e3e\\u4f8b\\u8bf4\\u660e\\u54ea\\u4e9b\\u7269\\u4f53\\u7528\\u5428\\u4f5c\\u5355\\u4f4d\\uff0c\\u5982\\u5927\\u8c61\\u3002\\u2461\\u719f\\u8bb01\\u5428=1000\\u5343\\u514b\\uff0c\\u5e76\\u505a\\u6362\\u7b97\\u7ec3\\u4e60\\u3002\\u2462\\u4e86\\u89e3\\u751f\\u6d3b\\u4e2d\\u5428\\u7684\\u5e94\\u7528\\uff0c\\u5982\\u8d27\\u8f66\\u8f7d\\u91cd\\u3002", "textbook_excerpt": "", "key_points": ["\\u5428\\u662f\\u6bd4\\u5343\\u514b\\u5927\\u7684\\u8d28\\u91cf\\u5355\\u4f4d\\uff0c\\u7528\\u5b57\\u6bcdt\\u8868\\u793a\\u3002", "\\u8ba1\\u91cf\\u8f83\\u91cd\\u7269\\u54c1\\u6216\\u5927\\u5b97\\u8d27\\u7269\\u65f6\\u7528\\u5428\\u4f5c\\u5355\\u4f4d\\uff0c\\u5982\\u5361\\u8f66\\u8f7d\\u91cd\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch3-\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5-4", "kind": "concept", "title": "\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 305, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6d4b\\u91cf\\u7ae0\\u8282\\uff0c\\u8bb2\\u89e3\\u957f\\u5ea6\\u5355\\u4f4d\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u3002\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u4ece\\u9ad8\\u7ea7\\u5355\\u4f4d\\u5230\\u4f4e\\u7ea7\\u5355\\u4f4d\\u4e58\\u8fdb\\u7387\\uff0c\\u4ece\\u4f4e\\u7ea7\\u5230\\u9ad8\\u7ea7\\u9664\\u4ee5\\u8fdb\\u7387\\u3002", "study_suggestion": "\\u2460\\u719f\\u8bb0\\u5355\\u4f4d\\u8fdb\\u7387\\u8868\\u3002\\u2461\\u591a\\u505a\\u6362\\u7b97\\u7ec3\\u4e60\\uff0c\\u6ce8\\u610f\\u5355\\u4f4d\\u987a\\u5e8f\\u3002\\u2462\\u6613\\u9519\\u70b9\\uff1a\\u5343\\u7c73\\u548c\\u7c73\\u8fdb\\u7387\\u662f1000\\uff0c\\u5176\\u4ed6\\u76f8\\u90bb\\u8fdb\\u7387\\u662f10\\u3002", "textbook_excerpt": "", "key_points": ["\\u957f\\u5ea6\\u5355\\u4f4d\\u4ece\\u5927\\u5230\\u5c0f\\uff1a\\u5343\\u7c73\\u3001\\u7c73\\u3001\\u5206\\u7c73\\u3001\\u5398\\u7c73\\u3001\\u6beb\\u7c73\\u3002", "\\u76f8\\u90bb\\u5355\\u4f4d\\u95f4\\u7684\\u8fdb\\u7387\\uff1a1\\u5343\\u7c73=1000\\u7c73\\uff0c1\\u7c73=10\\u5206\\u7c73\\uff0c1\\u5206\\u7c73=10\\u5398\\u7c73\\uff0c1\\u5398\\u7c73=10\\u6beb\\u7c73\\u3002", "\\u9ad8\\u7ea7\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u4f4e\\u7ea7\\u5355\\u4f4d\\uff1a\\u4e58\\u4ee5\\u8fdb\\u7387\\uff0c\\u59822\\u7c73=20\\u5206\\u7c73\\u3002", "\\u4f4e\\u7ea7\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u9ad8\\u7ea7\\u5355\\u4f4d\\uff1a\\u9664\\u4ee5\\u8fdb\\u7387\\uff0c\\u598230\\u5398\\u7c73=3\\u5206\\u7c73\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch3-\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5-5", "kind": "concept", "title": "\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 306, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6d4b\\u91cf\\u7ae0\\u8282\\uff0c\\u8bb2\\u89e3\\u8d28\\u91cf\\u5355\\u4f4d\\u4e4b\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u3002\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u5428\\u3001\\u5343\\u514b\\u3001\\u514b\\u4e4b\\u95f4\\u7684\\u8fdb\\u7387\\u53ca\\u6362\\u7b97\\u89c4\\u5219\\u3002", "study_suggestion": "\\u2460 \\u5148\\u8bfb\\u6559\\u6750\\u300c\\u6d4b\\u91cf\\u300d\\u4e2d\\u300c\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2461 \\u7528\\u81ea\\u5df1\\u7684\\u8bdd\\u5199\\u51fa 2\\u20133 \\u6761\\u6b65\\u9aa4\\u6216\\u6ce8\\u610f\\u70b9\\uff1b\\u2462 \\u5b8c\\u6210\\u540c\\u7c7b\\u7ec3\\u4e60\\u5e76\\u5bf9\\u7167\\u89e3\\u7b54\\u8ba2\\u6b63\\u3002", "textbook_excerpt": "", "key_points": ["\\u8d28\\u91cf\\u5355\\u4f4d\\u4ece\\u5927\\u5230\\u5c0f\\uff1a\\u5428\\u3001\\u5343\\u514b\\u3001\\u514b\\u3002", "\\u76f8\\u90bb\\u5355\\u4f4d\\u95f4\\u7684\\u8fdb\\u7387\\uff1a1\\u5428=1000\\u5343\\u514b\\uff0c1\\u5343\\u514b=1000\\u514b\\u3002", "\\u9ad8\\u7ea7\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u4f4e\\u7ea7\\u5355\\u4f4d\\uff1a\\u4e58\\u4ee5\\u8fdb\\u7387\\uff0c\\u59822\\u5428=2000\\u5343\\u514b\\u3002", "\\u4f4e\\u7ea7\\u5355\\u4f4d\\u6362\\u7b97\\u6210\\u9ad8\\u7ea7\\u5355\\u4f4d\\uff1a\\u9664\\u4ee5\\u8fdb\\u7387\\uff0c\\u59825000\\u514b=5\\u5343\\u514b\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch4-a65cc19d", "kind": "chapter", "title": "\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09", "chapter_id": "a65cc19d-0dff-4f57-8f82-5536b174fdc6", "chapter_code": "ch4", "order_index": 4, "summary": "\\u672c\\u8bb2\\u5b66\\u4e60\\u4e09\\u4f4d\\u6570\\u52a0\\u3001\\u51cf\\u4e09\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff0c\\u91cd\\u70b9\\u638c\\u63e1\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5\\u548c\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\uff0c\\u5e76\\u80fd\\u7528\\u4ea4\\u6362\\u52a0\\u6570\\u4f4d\\u7f6e\\u6216\\u5dee\\u52a0\\u51cf\\u6570\\u7684\\u65b9\\u6cd5\\u8fdb\\u884c\\u9a8c\\u7b97\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\u3001\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5\\u3001\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5\\u3001\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09 \\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09 \\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002\\u2026", "key_points": ["\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5", "\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5", "\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5", "\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5", "\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5"], "grounded_on_textbook": true}, {"id": "concept-ch4-\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5-0", "kind": "concept", "title": "\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5", "chapter_id": "a65cc19d-0dff-4f57-8f82-5536b174fdc6", "chapter_code": "ch4", "order_index": 401, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09\\u5355\\u5143\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7684\\u7b14\\u7b97\\u6b65\\u9aa4\\u3002\\u8ba1\\u7b97\\u65f6\\u9700\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\uff0c\\u54ea\\u4e00\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002", "study_suggestion": "\\u2460 \\u7ec3\\u4e60\\u65f6\\u5148\\u5bf9\\u9f50\\u6570\\u4f4d\\uff0c\\u518d\\u9010\\u4f4d\\u76f8\\u52a0\\u3002\\u2461 \\u7528\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u540e\\uff0c\\u53ef\\u4ee5\\u4ea4\\u6362\\u52a0\\u6570\\u4f4d\\u7f6e\\u518d\\u7b97\\u4e00\\u904d\\uff0c\\u68c0\\u67e5\\u7ed3\\u679c\\u662f\\u5426\\u76f8\\u540c\\u3002\\u2462 \\u7279\\u522b\\u7559\\u610f\\u8fde\\u7eed\\u8fdb\\u4f4d\\u7684\\u60c5\\u51b5\\uff0c\\u907f\\u514d\\u6f0f\\u52a0\\u8fdb\\u4f4d\\u3002", "textbook_excerpt": "", "key_points": ["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u52a0\\u8d77\\u3002", "\\u54ea\\u4e00\\u4f4d\\u4e0a\\u7684\\u6570\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c\\u5c31\\u8981\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb1\\u3002", "\\u8ba1\\u7b97\\u65f6\\u4e0d\\u8981\\u5fd8\\u8bb0\\u52a0\\u4e0a\\u8fdb\\u4f4d\\u6765\\u76841\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch4-\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5-1", "kind": "concept", "title": "\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5", "chapter_id": "a65cc19d-0dff-4f57-8f82-5536b174fdc6", "chapter_code": "ch4", "order_index": 402, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09\\u5355\\u5143\\uff0c\\u6838\\u5fc3\\u662f\\u5904\\u7406\\u52a0\\u6cd5\\u4e2d\\u8fde\\u7eed\\u8fdb\\u4f4d\\u7684\\u60c5\\u51b5\\u3002\\u5f53\\u4e2a\\u4f4d\\u548c\\u5341\\u4f4d\\u76f8\\u52a0\\u90fd\\u6ee1\\u5341\\u65f6\\uff0c\\u9700\\u8981\\u8fde\\u7eed\\u5411\\u524d\\u8fdb\\u4f4d\\u3002", "study_suggestion": "\\u2460 \\u7528\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u65f6\\uff0c\\u5728\\u8fdb\\u4f4d\\u5904\\u505a\\u597d\\u6807\\u8bb0\\uff0c\\u907f\\u514d\\u9057\\u6f0f\\u3002\\u2461 \\u591a\\u7ec3\\u4e60\\u5982298+345\\u8fd9\\u7c7b\\u8fde\\u7eed\\u8fdb\\u4f4d\\u7684\\u9898\\u76ee\\u3002\\u2462 \\u7b97\\u5b8c\\u540e\\u7528\\u4f30\\u7b97\\u68c0\\u9a8c\\u7ed3\\u679c\\u662f\\u5426\\u5408\\u7406\\u3002", "textbook_excerpt": "", "key_points": ["\\u4e2a\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c\\u5411\\u5341\\u4f4d\\u8fdb1\\uff1b\\u5341\\u4f4d\\u76f8\\u52a0\\u6ee1\\u5341\\uff0c\\u5411\\u767e\\u4f4d\\u8fdb1\\u3002", "\\u8fde\\u7eed\\u8fdb\\u4f4d\\u65f6\\uff0c\\u6bcf\\u4e00\\u6b65\\u7684\\u8fdb\\u4f4d\\u90fd\\u8981\\u6b63\\u786e\\u52a0\\u4e0a\\u3002", "\\u767e\\u4f4d\\u76f8\\u52a0\\u65f6\\u4e5f\\u8981\\u8003\\u8651\\u5341\\u4f4d\\u8fdb\\u6765\\u7684\\u8fdb\\u4f4d\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch4-\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5-2", "kind": "concept", "title": "\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5", "chapter_id": "a65cc19d-0dff-4f57-8f82-5536b174fdc6", "chapter_code": "ch4", "order_index": 403, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09\\u5355\\u5143\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7684\\u7b14\\u7b97\\u6b65\\u9aa4\\u3002\\u8ba1\\u7b97\\u65f6\\u9700\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\uff0c\\u54ea\\u4e00\\u4f4d\\u4e0d\\u591f\\u51cf\\u8981\\u4ece\\u524d\\u4e00\\u4f4d\\u90001\\u5f5310\\u3002", "study_suggestion": "\\u2460 \\u7ec3\\u4e60\\u65f6\\u5148\\u5bf9\\u9f50\\u6570\\u4f4d\\uff0c\\u518d\\u9010\\u4f4d\\u76f8\\u51cf\\u3002\\u2461 \\u7528\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u65f6\\uff0c\\u5728\\u9000\\u4f4d\\u5904\\u505a\\u6807\\u8bb0\\uff0c\\u907f\\u514d\\u5fd8\\u8bb0\\u3002\\u2462 \\u53ef\\u4ee5\\u7528\\u52a0\\u6cd5\\u9a8c\\u7b97\\u51cf\\u6cd5\\uff0c\\u68c0\\u67e5\\u7ed3\\u679c\\u662f\\u5426\\u6b63\\u786e\\u3002", "textbook_excerpt": "", "key_points": ["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u51cf\\u8d77\\u3002", "\\u54ea\\u4e00\\u4f4d\\u4e0a\\u7684\\u6570\\u4e0d\\u591f\\u51cf\\uff0c\\u5c31\\u4ece\\u524d\\u4e00\\u4f4d\\u90001\\u5f5310\\uff0c\\u548c\\u672c\\u4f4d\\u4e0a\\u7684\\u6570\\u76f8\\u52a0\\u540e\\u518d\\u51cf\\u3002", "\\u9000\\u4f4d\\u540e\\uff0c\\u524d\\u4e00\\u4f4d\\u7684\\u6570\\u8981\\u51cf\\u53bb1\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch4-\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5-3", "kind": "concept", "title": "\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5", "chapter_id": "a65cc19d-0dff-4f57-8f82-5536b174fdc6", "chapter_code": "ch4", "order_index": 404, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09\\u5355\\u5143\\uff0c\\u6838\\u5fc3\\u662f\\u5904\\u7406\\u51cf\\u6cd5\\u4e2d\\u8fde\\u7eed\\u9000\\u4f4d\\u7684\\u60c5\\u51b5\\u3002\\u5f53\\u4e2a\\u4f4d\\u548c\\u5341\\u4f4d\\u90fd\\u4e0d\\u591f\\u51cf\\u65f6\\uff0c\\u9700\\u8981\\u8fde\\u7eed\\u4ece\\u524d\\u4e00\\u4f4d\\u9000\\u4f4d\\u3002", "study_suggestion": "\\u2460 \\u7528\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u65f6\\uff0c\\u5728\\u9000\\u4f4d\\u5904\\u505a\\u597d\\u6807\\u8bb0\\uff0c\\u907f\\u514d\\u6df7\\u6dc6\\u3002\\u2461 \\u591a\\u7ec3\\u4e60\\u5982403-158\\u8fd9\\u7c7b\\u8fde\\u7eed\\u9000\\u4f4d\\u7684\\u9898\\u76ee\\u3002\\u2462 \\u7b97\\u5b8c\\u540e\\u7528\\u52a0\\u6cd5\\u9a8c\\u7b97\\uff0c\\u786e\\u4fdd\\u7ed3\\u679c\\u6b63\\u786e\\u3002", "textbook_excerpt": "", "key_points": ["\\u4e2a\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u5411\\u5341\\u4f4d\\u90001\\u5f5310\\uff1b\\u5341\\u4f4d\\u4e0d\\u591f\\u51cf\\uff0c\\u5411\\u767e\\u4f4d\\u90001\\u5f5310\\u3002", "\\u8fde\\u7eed\\u9000\\u4f4d\\u65f6\\uff0c\\u6bcf\\u4e00\\u6b65\\u7684\\u9000\\u4f4d\\u90fd\\u8981\\u6b63\\u786e\\u5904\\u7406\\u3002", "\\u9000\\u4f4d\\u540e\\uff0c\\u88ab\\u9000\\u4f4d\\u7684\\u6570\\u8981\\u51cf1\\u518d\\u7ee7\\u7eed\\u8ba1\\u7b97\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch4-\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5-4", "kind": "concept", "title": "\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5", "chapter_id": "a65cc19d-0dff-4f57-8f82-5536b174fdc6", "chapter_code": "ch4", "order_index": 405, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09\\u5355\\u5143\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\u7684\\u9a8c\\u7b97\\u65b9\\u6cd5\\u3002\\u52a0\\u6cd5\\u53ef\\u4ee5\\u7528\\u4ea4\\u6362\\u52a0\\u6570\\u4f4d\\u7f6e\\u518d\\u7b97\\u4e00\\u904d\\u6216\\u51cf\\u6cd5\\u9a8c\\u7b97\\uff0c\\u51cf\\u6cd5\\u53ef\\u4ee5\\u7528\\u52a0\\u6cd5\\u9a8c\\u7b97\\u3002", "study_suggestion": "\\u2460 \\u6bcf\\u6b21\\u8ba1\\u7b97\\u540e\\u517b\\u6210\\u9a8c\\u7b97\\u7684\\u4e60\\u60ef\\u3002\\u2461 \\u52a0\\u6cd5\\u7528\\u51cf\\u6cd5\\u9a8c\\u7b97\\uff0c\\u51cf\\u6cd5\\u7528\\u52a0\\u6cd5\\u9a8c\\u7b97\\uff0c\\u53ef\\u4ee5\\u4e92\\u76f8\\u68c0\\u9a8c\\u3002\\u2462 \\u6ce8\\u610f\\u9a8c\\u7b97\\u65f6\\u6570\\u4f4d\\u8981\\u5bf9\\u9f50\\uff0c\\u907f\\u514d\\u6284\\u9519\\u6570\\u3002", "textbook_excerpt": "", "key_points": ["\\u52a0\\u6cd5\\u9a8c\\u7b97\\uff1a\\u4ea4\\u6362\\u4e24\\u4e2a\\u52a0\\u6570\\u7684\\u4f4d\\u7f6e\\u518d\\u7b97\\u4e00\\u904d\\uff0c\\u7ed3\\u679c\\u76f8\\u540c\\u5219\\u6b63\\u786e\\u3002", "\\u52a0\\u6cd5\\u9a8c\\u7b97\\uff1a\\u7528\\u548c\\u51cf\\u53bb\\u4e00\\u4e2a\\u52a0\\u6570\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e\\u53e6\\u4e00\\u4e2a\\u52a0\\u6570\\u3002", "\\u51cf\\u6cd5\\u9a8c\\u7b97\\uff1a\\u7528\\u5dee\\u52a0\\u4e0a\\u51cf\\u6570\\uff0c\\u770b\\u662f\\u5426\\u7b49\\u4e8e\\u88ab\\u51cf\\u6570\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch5-371863dc", "kind": "chapter", "title": "\\u500d\\u7684\\u8ba4\\u8bc6", "chapter_id": "371863dc-3ad7-4aaf-b051-32da8e9623ea", "chapter_code": "ch5", "order_index": 5, "summary": "\\u672c\\u7ae0\\u901a\\u8fc7\\u5177\\u4f53\\u60c5\\u5883\\u5e2e\\u52a9\\u5b66\\u751f\\u5efa\\u7acb\\u201c\\u500d\\u201d\\u7684\\u6982\\u5ff5\\uff0c\\u7406\\u89e3\\u201c\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u201d\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\uff0c\\u4ee5\\u53ca\\u201c\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u201d\\u7528\\u4e58\\u6cd5\\u8ba1\\u7b97\\uff0c\\u5e76\\u80fd\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u5b9e\\u9645\\u95ee\\u9898\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u500d\\u7684\\u8ba4\\u8bc6\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u500d\\u7684\\u6982\\u5ff5\\u3001\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u3001\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u500d\\u7684\\u8ba4\\u8bc6\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09 \\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09 \\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30\\u2026", "key_points": ["\\u500d\\u7684\\u6982\\u5ff5", "\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d", "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11"], "grounded_on_textbook": true}, {"id": "concept-ch5-\\u500d\\u7684\\u6982\\u5ff5-0", "kind": "concept", "title": "\\u500d\\u7684\\u6982\\u5ff5", "chapter_id": "371863dc-3ad7-4aaf-b051-32da8e9623ea", "chapter_code": "ch5", "order_index": 501, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u500d\\u7684\\u8ba4\\u8bc6\\u201d\\u7ae0\\u8282\\u3002\\u500d\\u8868\\u793a\\u4e24\\u4e2a\\u6570\\u4e4b\\u95f4\\u7684\\u6570\\u91cf\\u5173\\u7cfb\\uff0c\\u5373\\u4e00\\u4e2a\\u6570\\u91cc\\u9762\\u6709\\u51e0\\u4e2a\\u53e6\\u4e00\\u4e2a\\u6570\\uff0c\\u8fd9\\u4e2a\\u6570\\u5c31\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u3002", "study_suggestion": "\\u2460\\u7528\\u5b9e\\u7269\\u6216\\u56fe\\u5f62\\u6446\\u4e00\\u6446\\uff0c\\u59826\\u4e2a\\u82f9\\u679c\\u548c2\\u4e2a\\u82f9\\u679c\\uff0c\\u5708\\u4e00\\u5708\\u770b6\\u91cc\\u9762\\u6709\\u51e0\\u4e2a2\\u3002\\u2461\\u591a\\u7ec3\\u4e60\\u201c\\u51e0\\u4e2a\\u51e0\\u201d\\u7684\\u8bf4\\u6cd5\\uff0c\\u59823\\u4e2a4\\u53ef\\u4ee5\\u8bf4\\u62104\\u76843\\u500d\\u3002\\u2462\\u6ce8\\u610f\\u533a\\u5206\\u201c\\u500d\\u201d\\u548c\\u201c\\u51e0\\u4e2a\\u51e0\\u201d\\u7684\\u8054\\u7cfb\\uff0c\\u907f\\u514d\\u6df7\\u6dc6\\u3002", "textbook_excerpt": "", "key_points": ["\\u500d\\u4e0d\\u662f\\u5355\\u4f4d\\uff0c\\u800c\\u662f\\u4e00\\u79cd\\u6570\\u91cf\\u5173\\u7cfb\\u3002", "\\u786e\\u5b9a\\u500d\\u6570\\u65f6\\uff0c\\u8981\\u5148\\u786e\\u5b9a\\u6807\\u51c6\\u91cf\\uff08\\u53731\\u4efd\\u7684\\u91cf\\uff09\\u3002", "\\u6bd4\\u8f83\\u4e24\\u4e2a\\u6570\\u65f6\\uff0c\\u628a\\u8f83\\u5c0f\\u6570\\u770b\\u4f5c1\\u4efd\\uff0c\\u8f83\\u5927\\u6570\\u6709\\u51e0\\u4e2a\\u8fd9\\u6837\\u76841\\u4efd\\uff0c\\u5c31\\u662f\\u8f83\\u5c0f\\u6570\\u7684\\u51e0\\u500d\\u3002", "\\u500d\\u7684\\u5173\\u7cfb\\u53ef\\u4ee5\\u7528\\u9664\\u6cd5\\u7b97\\u5f0f\\u8868\\u793a\\uff1a\\u8f83\\u5927\\u6570\\u00f7\\u8f83\\u5c0f\\u6570=\\u500d\\u6570\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch5-\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d-1", "kind": "concept", "title": "\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d", "chapter_id": "371863dc-3ad7-4aaf-b051-32da8e9623ea", "chapter_code": "ch5", "order_index": 502, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u500d\\u7684\\u8ba4\\u8bc6\\u201d\\u7ae0\\u8282\\u3002\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\uff0c\\u5c31\\u662f\\u6c42\\u8fd9\\u4e2a\\u6570\\u91cc\\u9762\\u5305\\u542b\\u51e0\\u4e2a\\u53e6\\u4e00\\u4e2a\\u6570\\uff0c\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\u3002", "study_suggestion": "\\u2460\\u5148\\u627e\\u51fa\\u4e24\\u4e2a\\u6570\\u91cf\\uff0c\\u786e\\u5b9a\\u8c01\\u662f\\u88ab\\u9664\\u6570\\u8c01\\u662f\\u9664\\u6570\\u3002\\u2461\\u7528\\u9664\\u6cd5\\u5217\\u5f0f\\uff0c\\u5e76\\u53e3\\u7b54\\u201c\\u662f\\u7684\\u51e0\\u500d\\u201d\\u3002\\u2462\\u7ec3\\u4e60\\u65f6\\u6ce8\\u610f\\u7ed3\\u679c\\u4e0d\\u5e26\\u5355\\u4f4d\\uff0c\\u907f\\u514d\\u5199\\u6210\\u201c\\u500d\\u201d\\u5b57\\u3002", "textbook_excerpt": "", "key_points": ["\\u7528\\u9664\\u6cd5\\u8ba1\\u7b97\\uff1a\\u4e00\\u4e2a\\u6570\\u00f7\\u53e6\\u4e00\\u4e2a\\u6570=\\u500d\\u6570\\u3002", "\\u7ed3\\u679c\\u8868\\u793a\\u500d\\u6570\\u5173\\u7cfb\\uff0c\\u4e0d\\u5e26\\u5355\\u4f4d\\u3002", "\\u6ce8\\u610f\\u627e\\u51c6\\u88ab\\u9664\\u6570\\uff08\\u8f83\\u5927\\u6570\\uff09\\u548c\\u9664\\u6570\\uff08\\u8f83\\u5c0f\\u6570\\uff09\\u3002", "\\u53ef\\u4ee5\\u901a\\u8fc7\\u753b\\u56fe\\u6216\\u5708\\u4e00\\u5708\\u6765\\u5e2e\\u52a9\\u7406\\u89e3\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch5-\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11-2", "kind": "concept", "title": "\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11", "chapter_id": "371863dc-3ad7-4aaf-b051-32da8e9623ea", "chapter_code": "ch5", "order_index": 503, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c\\u201c\\u500d\\u7684\\u8ba4\\u8bc6\\u201d\\u7ae0\\u8282\\u3002\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\uff0c\\u5c31\\u662f\\u6c42\\u51e0\\u4e2a\\u8fd9\\u6837\\u7684\\u6570\\u76f8\\u52a0\\u7684\\u548c\\uff0c\\u7528\\u4e58\\u6cd5\\u8ba1\\u7b97\\u3002", "study_suggestion": "\\u2460\\u5148\\u786e\\u5b9a\\u6807\\u51c6\\u91cf\\u548c\\u500d\\u6570\\uff0c\\u518d\\u5217\\u4e58\\u6cd5\\u7b97\\u5f0f\\u3002\\u2461\\u7528\\u753b\\u56fe\\u6cd5\\u8868\\u793a\\u201c\\u51e0\\u4e2a\\u51e0\\u201d\\uff0c\\u5982\\u753b3\\u7ec45\\u4e2a\\u5706\\u5708\\u3002\\u2462\\u5bf9\\u6bd4\\u7ec3\\u4e60\\u4e24\\u7c7b\\u95ee\\u9898\\uff0c\\u52a0\\u6df1\\u7406\\u89e3\\u3002", "textbook_excerpt": "", "key_points": ["\\u7528\\u4e58\\u6cd5\\u8ba1\\u7b97\\uff1a\\u4e00\\u4e2a\\u6570\\u00d7\\u500d\\u6570=\\u7ed3\\u679c\\u3002", "\\u7406\\u89e3\\u201c\\u51e0\\u500d\\u201d\\u5c31\\u662f\\u201c\\u51e0\\u4e2a\\u51e0\\u201d\\u3002", "\\u6ce8\\u610f\\u533a\\u5206\\u201c\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u201d\\u548c\\u201c\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11\\u201d\\u3002", "\\u53ef\\u4ee5\\u901a\\u8fc7\\u753b\\u7ebf\\u6bb5\\u56fe\\u5e2e\\u52a9\\u7406\\u89e3\\u6570\\u91cf\\u5173\\u7cfb\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch6-901c0286", "kind": "chapter", "title": "\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570", "chapter_id": "901c0286-a8ed-4314-87cc-a93c63cd633d", "chapter_code": "ch6", "order_index": 6, "summary": "\\u672c\\u8bb2\\u56f4\\u7ed5\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u5c55\\u5f00\\uff0c\\u4ece\\u53e3\\u7b97\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u5165\\u624b\\uff0c\\u8fc7\\u6e21\\u5230\\u7b14\\u7b97\\u4e58\\u6cd5\\uff0c\\u91cd\\u70b9\\u638c\\u63e1\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\u3001\\u6ee1\\u51e0\\u5341\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb\\u51e0\\u7684\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u65b9\\u6cd5\\uff0c\\u5e76\\u7406\\u89e30\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u7684\\u89c4\\u5f8b\\uff0c\\u540c\\u65f6\\u5b66\\u4f1a\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\u3001\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0\\uff09\\u30010\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3001\\u4f30\\u7b97\\u65b9\\u6cd5\\uff08\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570\\uff09\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u500d\\u7684\\u8ba4\\u8bc6\\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e8c\\uff09 \\u4e07\\u4ee5\\u5185\\u7684\\u52a0\\u6cd5\\u548c\\u51cf\\u6cd5\\uff08\\u4e00\\uff09 \\u65f6\\u3001\\u5206\\u3001\\u79d2\\u6d4b\\u91cf\\u76ee \\u5f55\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u2026", "key_points": ["\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5", "\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0\\uff09", "0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970", "\\u4f30\\u7b97\\u65b9\\u6cd5\\uff08\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570\\uff09"], "grounded_on_textbook": true}, {"id": "concept-ch6-\\u6574\\u5341\\u6574\\u767e\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5-0", "kind": "concept", "title": "\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5", "chapter_id": "901c0286-a8ed-4314-87cc-a93c63cd633d", "chapter_code": "ch6", "order_index": 601, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7ae0\\u8282\\uff0c\\u662f\\u5b66\\u4e60\\u591a\\u4f4d\\u6570\\u4e58\\u6cd5\\u7684\\u57fa\\u7840\\u3002\\u6838\\u5fc3\\u65b9\\u6cd5\\u662f\\u5229\\u7528\\u6570\\u7684\\u7ec4\\u6210\\uff0c\\u5c06\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u8f6c\\u5316\\u4e3a\\u8868\\u5185\\u4e58\\u6cd5\\u8ba1\\u7b97\\u3002", "study_suggestion": "\\u2460 \\u5148\\u8bfb\\u6559\\u6750\\u300c\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u300d\\u4e2d\\u300c\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2461 \\u7528\\u81ea\\u5df1\\u7684\\u8bdd\\u5199\\u51fa 2\\u20133 \\u6761\\u6b65\\u9aa4\\u6216\\u6ce8\\u610f\\u70b9\\uff1b\\u2462 \\u5b8c\\u6210\\u540c\\u7c7b\\u7ec3\\u4e60\\u5e76\\u5bf9\\u7167\\u89e3\\u7b54\\u8ba2\\u6b63\\u3002", "textbook_excerpt": "", "key_points": ["\\u5148\\u628a\\u6574\\u5341\\u3001\\u6574\\u767e\\u3001\\u6574\\u5343\\u6570\\u770b\\u6210\\u51e0\\u4e2a\\u5341\\u3001\\u51e0\\u4e2a\\u767e\\u3001\\u51e0\\u4e2a\\u5343\\uff0c\\u7528\\u4e00\\u4f4d\\u6570\\u4e58\\u8fd9\\u4e2a\\u8ba1\\u6570\\u5355\\u4f4d\\u7684\\u4e2a\\u6570\\u3002", "\\u8ba1\\u7b97\\u65f6\\u5148\\u7b97\\u51e0\\u4e58\\u51e0\\uff0c\\u518d\\u5728\\u79ef\\u7684\\u672b\\u5c3e\\u6dfb\\u4e0a\\u76f8\\u5e94\\u4e2a\\u6570\\u76840\\u3002", "\\u6ce8\\u610f\\u79ef\\u7684\\u672b\\u5c3e0\\u7684\\u4e2a\\u6570\\u8981\\u4e0e\\u56e0\\u6570\\u4e2d0\\u7684\\u4e2a\\u6570\\u76f8\\u540c\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch6-\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0-1", "kind": "concept", "title": "\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\uff08\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0\\uff09", "chapter_id": "901c0286-a8ed-4314-87cc-a93c63cd633d", "chapter_code": "ch6", "order_index": 602, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7ae0\\u8282\\uff0c\\u662f\\u7b14\\u7b97\\u4e58\\u6cd5\\u7684\\u6838\\u5fc3\\u6cd5\\u5219\\u3002\\u8ba1\\u7b97\\u65f6\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\uff0c\\u7528\\u4e00\\u4f4d\\u6570\\u4f9d\\u6b21\\u4e58\\u591a\\u4f4d\\u6570\\u7684\\u6bcf\\u4e00\\u4f4d\\uff0c\\u6ee1\\u51e0\\u5341\\u5c31\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb\\u51e0\\u3002", "study_suggestion": "\\u2460\\u5217\\u7ad6\\u5f0f\\u65f6\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4e66\\u5199\\u5de5\\u6574\\u3002\\u2461\\u7ec3\\u4e60\\u65f6\\u5148\\u7b97\\u4e2a\\u4f4d\\uff0c\\u518d\\u7b97\\u5341\\u4f4d\\u3001\\u767e\\u4f4d\\uff0c\\u6bcf\\u6b65\\u90fd\\u68c0\\u67e5\\u8fdb\\u4f4d\\u3002\\u2462\\u7528\\u9519\\u8bef\\u4f8b\\u5b50\\uff08\\u5982\\u6f0f\\u52a0\\u8fdb\\u4f4d\\uff09\\u5bf9\\u6bd4\\uff0c\\u52a0\\u6df1\\u5370\\u8c61\\u3002", "textbook_excerpt": "", "key_points": ["\\u76f8\\u540c\\u6570\\u4f4d\\u5bf9\\u9f50\\uff0c\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\u3002", "\\u7528\\u4e00\\u4f4d\\u6570\\u4f9d\\u6b21\\u4e58\\u591a\\u4f4d\\u6570\\u7684\\u6bcf\\u4e00\\u4f4d\\u6570\\u3002", "\\u54ea\\u4e00\\u4f4d\\u4e0a\\u4e58\\u5f97\\u7684\\u79ef\\u6ee1\\u51e0\\u5341\\uff0c\\u5c31\\u5411\\u524d\\u4e00\\u4f4d\\u8fdb\\u51e0\\u3002", "\\u524d\\u4e00\\u4f4d\\u4e58\\u5b8c\\u540e\\u8981\\u52a0\\u4e0a\\u8fdb\\u4f4d\\u7684\\u6570\\u3002", "\\u6ce8\\u610f\\u8fdb\\u4f4d\\u4e0d\\u8981\\u6f0f\\u52a0\\uff0c\\u4e5f\\u4e0d\\u8981\\u52a0\\u9519\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch6-0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970-2", "kind": "concept", "title": "0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970", "chapter_id": "901c0286-a8ed-4314-87cc-a93c63cd633d", "chapter_code": "ch6", "order_index": 603, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7ae0\\u8282\\uff0c\\u662f\\u4e58\\u6cd5\\u8fd0\\u7b97\\u4e2d\\u7684\\u7279\\u6b8a\\u89c4\\u5219\\u3002\\u6838\\u5fc3\\u5185\\u5bb9\\u662f0\\u4e0e\\u4efb\\u4f55\\u6570\\u76f8\\u4e58\\uff0c\\u7ed3\\u679c\\u90fd\\u662f0\\u3002", "study_suggestion": "\\u2460\\u719f\\u8bb00\\u7684\\u4e58\\u6cd5\\u53e3\\u8bc0\\uff0c\\u591a\\u505a\\u53e3\\u7b97\\u3002\\u2461\\u5728\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u4e2d\\uff0c\\u9047\\u52300\\u4e58\\u67d0\\u6570\\u65f6\\uff0c\\u4e0d\\u8981\\u8df3\\u8fc7\\uff0c\\u8981\\u6b63\\u786e\\u5199\\u51fa0\\u3002\\u2462\\u901a\\u8fc7\\u5b9e\\u9645\\u4f8b\\u5b50\\uff08\\u59820\\u4e2a\\u82f9\\u679c\\u5206\\u7ed93\\u4eba\\uff09\\u7406\\u89e30\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970\\u3002", "textbook_excerpt": "", "key_points": ["\\u5728\\u7b14\\u7b97\\u4e2d\\uff0c\\u5982\\u679c\\u56e0\\u6570\\u4e2d\\u95f4\\u67090\\uff0c\\u4e5f\\u8981\\u7167\\u5e38\\u4e58\\uff0c\\u7ed3\\u679c\\u51990\\u3002", "\\u6ce8\\u610f0\\u4e58\\u4e00\\u4e2a\\u6570\\u65f6\\uff0c\\u79ef\\u7684\\u4e2a\\u4f4d\\u662f0\\uff0c\\u4f46\\u5341\\u4f4d\\u53ef\\u80fd\\u4e0d\\u662f0\\uff08\\u598210\\u00d73=30\\uff09\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch6-\\u4f30\\u7b97\\u65b9\\u6cd5\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570-3", "kind": "concept", "title": "\\u4f30\\u7b97\\u65b9\\u6cd5\\uff08\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570\\uff09", "chapter_id": "901c0286-a8ed-4314-87cc-a93c63cd633d", "chapter_code": "ch6", "order_index": 604, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7ae0\\u8282\\uff0c\\u662f\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u7684\\u5e38\\u7528\\u7b56\\u7565\\u3002\\u6838\\u5fc3\\u65b9\\u6cd5\\u662f\\u5c06\\u591a\\u4f4d\\u6570\\u770b\\u4f5c\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u3001\\u6574\\u767e\\u6570\\uff0c\\u518d\\u4e0e\\u4e00\\u4f4d\\u6570\\u76f8\\u4e58\\uff0c\\u5f97\\u5230\\u8fd1\\u4f3c\\u7ed3\\u679c\\u3002", "study_suggestion": "\\u2460\\u7ec3\\u4e60\\u5c06\\u591a\\u4f4d\\u6570\\u56db\\u820d\\u4e94\\u5165\\u5230\\u6574\\u5341\\u3001\\u6574\\u767e\\uff0c\\u598248\\u224850\\uff0c312\\u2248300\\u3002\\u2461\\u6bd4\\u8f83\\u4f30\\u7b97\\u7ed3\\u679c\\u4e0e\\u7cbe\\u786e\\u7ed3\\u679c\\u7684\\u5dee\\u5f02\\uff0c\\u7406\\u89e3\\u4f30\\u7b97\\u7684\\u610f\\u4e49\\u3002\\u2462\\u5728\\u8d2d\\u7269\\u3001\\u884c\\u7a0b\\u7b49\\u5b9e\\u9645\\u95ee\\u9898\\u4e2d\\uff0c\\u7ec3\\u4e60\\u7528\\u4f30\\u7b97\\u5224\\u65ad\\u591f\\u4e0d\\u591f\\u3002", "textbook_excerpt": "", "key_points": ["\\u4f30\\u7b97\\u65f6\\uff0c\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u4e0e\\u5b83\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u3001\\u6574\\u767e\\u6216\\u6574\\u5343\\u6570\\u3002", "\\u7528\\u8fd1\\u4f3c\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\uff0c\\u5f97\\u5230\\u7684\\u7ed3\\u679c\\u662f\\u539f\\u5f0f\\u7684\\u8fd1\\u4f3c\\u503c\\u3002", "\\u4f30\\u7b97\\u7ed3\\u679c\\u7528\\u7ea6\\u7b49\\u53f7\\u201c\\u2248\\u201d\\u8868\\u793a\\u3002", "\\u4f30\\u7b97\\u65f6\\u8981\\u6839\\u636e\\u5b9e\\u9645\\u60c5\\u5883\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8fd1\\u4f3c\\u6570\\uff08\\u5982\\u4f30\\u5927\\u6216\\u4f30\\u5c0f\\uff09\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch7-adc8748c", "kind": "chapter", "title": "\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 7, "summary": "\\u672c\\u7ae0\\u8ba4\\u8bc6\\u56db\\u8fb9\\u5f62\\u3001\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81\\uff0c\\u7406\\u89e3\\u5468\\u957f\\u7684\\u542b\\u4e49\\uff0c\\u5e76\\u638c\\u63e1\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81\\u3001\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81\\u3001\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81\\u3001\\u5468\\u957f\\u7684\\u6982\\u5ff5\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002 \\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002 \\u60f3\\u4e00\\u60f3\\uff1a3 \\u5206=\\uff08 \\uff09\\u79d2 1\\uff0c2\\uff0c3\\uff0c\\u2026\\uff0c59\\uff0c60\\u3002 2 \\u65f6\\u662f\\uff08 \\uff09\\u4e2a60\\u2026", "key_points": ["\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81", "\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81", "\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81", "\\u5468\\u957f\\u7684\\u6982\\u5ff5", "\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f", "\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f"], "grounded_on_textbook": true}, {"id": "concept-ch7-\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81-0", "kind": "concept", "title": "\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 701, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u56db\\u8fb9\\u5f62\\u7684\\u57fa\\u672c\\u7279\\u5f81\\u3002\\u56db\\u8fb9\\u5f62\\u662f\\u7531\\u56db\\u6761\\u7ebf\\u6bb5\\u56f4\\u6210\\u7684\\u5c01\\u95ed\\u56fe\\u5f62\\uff0c\\u6709\\u56db\\u4e2a\\u89d2\\u3002", "study_suggestion": "\\u2460\\u5728\\u56fe\\u5f62\\u4e2d\\u6570\\u4e00\\u6570\\u8fb9\\u548c\\u89d2\\u7684\\u6570\\u91cf\\uff0c\\u52a0\\u6df1\\u7406\\u89e3\\u3002\\u2461\\u7528\\u4e03\\u5de7\\u677f\\u62fc\\u51fa\\u4e0d\\u540c\\u7684\\u56db\\u8fb9\\u5f62\\uff0c\\u611f\\u53d7\\u7279\\u5f81\\u3002\\u2462\\u6613\\u9519\\u70b9\\uff1a\\u6ce8\\u610f\\u533a\\u5206\\u56db\\u8fb9\\u5f62\\u4e0e\\u4e09\\u89d2\\u5f62\\u3001\\u4e94\\u8fb9\\u5f62\\uff0c\\u5f3a\\u8c03\\u8fb9\\u6570\\u548c\\u89d2\\u6570\\u3002", "textbook_excerpt": "", "key_points": ["\\u56db\\u8fb9\\u5f62\\u67094\\u6761\\u76f4\\u8fb9\\u548c4\\u4e2a\\u89d2\\u3002", "\\u56db\\u8fb9\\u5f62\\u662f\\u5c01\\u95ed\\u56fe\\u5f62\\uff0c\\u8fb9\\u9996\\u5c3e\\u76f8\\u8fde\\u3002", "\\u5e38\\u89c1\\u7684\\u56db\\u8fb9\\u5f62\\u6709\\u957f\\u65b9\\u5f62\\u3001\\u6b63\\u65b9\\u5f62\\u3001\\u5e73\\u884c\\u56db\\u8fb9\\u5f62\\u7b49\\u3002", "\\u5224\\u65ad\\u56db\\u8fb9\\u5f62\\u65f6\\uff0c\\u6ce8\\u610f\\u8fb9\\u5fc5\\u987b\\u662f\\u76f4\\u7684\\uff0c\\u4e14\\u662f\\u5c01\\u95ed\\u7684\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch7-\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81-1", "kind": "concept", "title": "\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 702, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81\\u3002\\u957f\\u65b9\\u5f62\\u5bf9\\u8fb9\\u76f8\\u7b49\\uff0c\\u56db\\u4e2a\\u89d2\\u90fd\\u662f\\u76f4\\u89d2\\u3002", "study_suggestion": "\\u2460\\u7528\\u76f4\\u5c3a\\u91cf\\u4e00\\u91cf\\u957f\\u65b9\\u5f62\\u7eb8\\u7247\\u7684\\u957f\\u548c\\u5bbd\\uff0c\\u9a8c\\u8bc1\\u5bf9\\u8fb9\\u76f8\\u7b49\\u3002\\u2461\\u7528\\u4e09\\u89d2\\u677f\\u68c0\\u67e5\\u56db\\u4e2a\\u89d2\\u662f\\u5426\\u90fd\\u662f\\u76f4\\u89d2\\u3002\\u2462\\u6613\\u9519\\u70b9\\uff1a\\u5bb9\\u6613\\u5ffd\\u7565\\u201c\\u5bf9\\u8fb9\\u76f8\\u7b49\\u201d\\u800c\\u53ea\\u8bb0\\u201c\\u56db\\u4e2a\\u76f4\\u89d2\\u201d\\u3002", "textbook_excerpt": "", "key_points": ["\\u957f\\u65b9\\u5f62\\u67094\\u6761\\u8fb9\\uff0c\\u5bf9\\u8fb9\\u76f8\\u7b49\\u3002", "\\u957f\\u65b9\\u5f62\\u67094\\u4e2a\\u89d2\\uff0c\\u90fd\\u662f\\u76f4\\u89d2\\u3002", "\\u957f\\u65b9\\u5f62\\u662f\\u7279\\u6b8a\\u7684\\u56db\\u8fb9\\u5f62\\u3002", "\\u901a\\u5e38\\u628a\\u957f\\u8fb9\\u53eb\\u957f\\uff0c\\u77ed\\u8fb9\\u53eb\\u5bbd\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch7-\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81-2", "kind": "concept", "title": "\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 703, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81\\u3002\\u6b63\\u65b9\\u5f62\\u56db\\u6761\\u8fb9\\u90fd\\u76f8\\u7b49\\uff0c\\u56db\\u4e2a\\u89d2\\u90fd\\u662f\\u76f4\\u89d2\\u3002", "study_suggestion": "\\u2460\\u6298\\u4e00\\u6298\\u6b63\\u65b9\\u5f62\\u7eb8\\u7247\\uff0c\\u9a8c\\u8bc1\\u56db\\u6761\\u8fb9\\u76f8\\u7b49\\u3002\\u2461\\u6bd4\\u8f83\\u6b63\\u65b9\\u5f62\\u548c\\u957f\\u65b9\\u5f62\\u7684\\u5f02\\u540c\\uff0c\\u7406\\u89e3\\u6b63\\u65b9\\u5f62\\u662f\\u7279\\u6b8a\\u7684\\u957f\\u65b9\\u5f62\\u3002\\u2462\\u6613\\u9519\\u70b9\\uff1a\\u5bb9\\u6613\\u6df7\\u6dc6\\u6b63\\u65b9\\u5f62\\u548c\\u957f\\u65b9\\u5f62\\uff0c\\u6ce8\\u610f\\u6b63\\u65b9\\u5f62\\u5f3a\\u8c03\\u56db\\u8fb9\\u76f8\\u7b49\\u3002", "textbook_excerpt": "", "key_points": ["\\u6b63\\u65b9\\u5f62\\u67094\\u6761\\u8fb9\\uff0c\\u6bcf\\u6761\\u8fb9\\u90fd\\u76f8\\u7b49\\u3002", "\\u6b63\\u65b9\\u5f62\\u67094\\u4e2a\\u89d2\\uff0c\\u90fd\\u662f\\u76f4\\u89d2\\u3002", "\\u6b63\\u65b9\\u5f62\\u662f\\u7279\\u6b8a\\u7684\\u957f\\u65b9\\u5f62\\u3002", "\\u6b63\\u65b9\\u5f62\\u6bcf\\u6761\\u8fb9\\u7684\\u957f\\u5ea6\\u53eb\\u8fb9\\u957f\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch7-\\u5468\\u957f\\u7684\\u6982\\u5ff5-3", "kind": "concept", "title": "\\u5468\\u957f\\u7684\\u6982\\u5ff5", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 704, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u5468\\u957f\\u7684\\u6982\\u5ff5\\u3002\\u5468\\u957f\\u662f\\u5c01\\u95ed\\u56fe\\u5f62\\u4e00\\u5468\\u7684\\u957f\\u5ea6\\u3002", "study_suggestion": "\\u2460\\u7528\\u7ef3\\u5b50\\u56f4\\u4e00\\u56f4\\u6811\\u53f6\\u7b49\\u4e0d\\u89c4\\u5219\\u56fe\\u5f62\\uff0c\\u611f\\u53d7\\u5468\\u957f\\u3002\\u2461\\u8ba1\\u7b97\\u4e09\\u89d2\\u5f62\\u3001\\u56db\\u8fb9\\u5f62\\u7b49\\u56fe\\u5f62\\u7684\\u5468\\u957f\\uff0c\\u5de9\\u56fa\\u6982\\u5ff5\\u3002\\u2462\\u6613\\u9519\\u70b9\\uff1a\\u5bb9\\u6613\\u5fd8\\u8bb0\\u201c\\u5c01\\u95ed\\u56fe\\u5f62\\u201d\\u8fd9\\u4e00\\u6761\\u4ef6\\uff0c\\u5f00\\u653e\\u56fe\\u5f62\\u6ca1\\u6709\\u5468\\u957f\\u3002", "textbook_excerpt": "", "key_points": ["\\u5468\\u957f\\u662f\\u5c01\\u95ed\\u56fe\\u5f62\\u4e00\\u5468\\u7684\\u957f\\u5ea6\\u3002", "\\u6d4b\\u91cf\\u5468\\u957f\\u53ef\\u4ee5\\u7528\\u76f4\\u5c3a\\u91cf\\u5404\\u8fb9\\u957f\\u5ea6\\u518d\\u76f8\\u52a0\\u3002", "\\u4e0d\\u89c4\\u5219\\u56fe\\u5f62\\u53ef\\u4ee5\\u7528\\u7ef3\\u5b50\\u7ed5\\u4e00\\u5708\\u518d\\u91cf\\u7ef3\\u5b50\\u957f\\u5ea6\\u3002", "\\u5468\\u957f\\u662f\\u957f\\u5ea6\\uff0c\\u5355\\u4f4d\\u7528\\u5398\\u7c73\\u3001\\u7c73\\u7b49\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch7-\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f-4", "kind": "concept", "title": "\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 705, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u7684\\u8ba1\\u7b97\\u516c\\u5f0f\\u3002\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u7b49\\u4e8e\\u957f\\u52a0\\u5bbd\\u7684\\u548c\\u4e582\\u3002", "study_suggestion": "\\u2460\\u7528\\u516c\\u5f0f\\u8ba1\\u7b97\\u4e0d\\u540c\\u957f\\u5bbd\\u7684\\u957f\\u65b9\\u5f62\\u5468\\u957f\\uff0c\\u719f\\u8bb0\\u516c\\u5f0f\\u3002\\u2461\\u6613\\u9519\\u70b9\\uff1a\\u5fd8\\u8bb0\\u4e582\\uff0c\\u6216\\u53ea\\u52a0\\u4e00\\u6761\\u957f\\u548c\\u4e00\\u6761\\u5bbd\\u3002\\u2462\\u901a\\u8fc7\\u753b\\u56fe\\u7406\\u89e3\\u516c\\u5f0f\\u7684\\u63a8\\u5bfc\\u8fc7\\u7a0b\\u3002", "textbook_excerpt": "", "key_points": ["\\u957f\\u65b9\\u5f62\\u5468\\u957f = (\\u957f + \\u5bbd) \\u00d7 2\\u3002", "\\u4e5f\\u53ef\\u4ee5\\u5199\\u6210\\uff1a\\u957f\\u00d72 + \\u5bbd\\u00d72\\u3002", "\\u8ba1\\u7b97\\u65f6\\u5148\\u6c42\\u51fa\\u957f\\u52a0\\u5bbd\\u7684\\u548c\\uff0c\\u518d\\u4e582\\u3002", "\\u6ce8\\u610f\\u5355\\u4f4d\\u7edf\\u4e00\\uff0c\\u7ed3\\u679c\\u5e26\\u957f\\u5ea6\\u5355\\u4f4d\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch7-\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f-5", "kind": "concept", "title": "\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f", "chapter_id": "adc8748c-0b78-4b5b-b809-0d4c88f75fc3", "chapter_code": "ch7", "order_index": 706, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u7ae0\\u8282\\uff0c\\u4ecb\\u7ecd\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u7684\\u8ba1\\u7b97\\u516c\\u5f0f\\u3002\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u7b49\\u4e8e\\u8fb9\\u957f\\u4e584\\u3002", "study_suggestion": "\\u2460\\u7528\\u516c\\u5f0f\\u8ba1\\u7b97\\u4e0d\\u540c\\u8fb9\\u957f\\u7684\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\uff0c\\u719f\\u8bb0\\u516c\\u5f0f\\u3002\\u2461\\u6613\\u9519\\u70b9\\uff1a\\u5bb9\\u6613\\u4e0e\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u6df7\\u6dc6\\uff0c\\u6ce8\\u610f\\u6b63\\u65b9\\u5f62\\u662f\\u8fb9\\u957f\\u4e584\\u3002\\u2462\\u901a\\u8fc7\\u5b9e\\u9645\\u6d4b\\u91cf\\u6b63\\u65b9\\u5f62\\u7269\\u4f53\\uff08\\u5982\\u9b54\\u65b9\\u8868\\u9762\\uff09\\u8ba1\\u7b97\\u5468\\u957f\\uff0c\\u52a0\\u6df1\\u7406\\u89e3\\u3002", "textbook_excerpt": "", "key_points": ["\\u6b63\\u65b9\\u5f62\\u5468\\u957f = \\u8fb9\\u957f \\u00d7 4\\u3002", "\\u56e0\\u4e3a\\u6b63\\u65b9\\u5f62\\u56db\\u6761\\u8fb9\\u76f8\\u7b49\\uff0c\\u6240\\u4ee5\\u5468\\u957f\\u662f\\u8fb9\\u957f\\u76844\\u500d\\u3002", "\\u5df2\\u77e5\\u5468\\u957f\\u6c42\\u8fb9\\u957f\\uff1a\\u8fb9\\u957f = \\u5468\\u957f \\u00f7 4\\u3002", "\\u6ce8\\u610f\\u5355\\u4f4d\\u7edf\\u4e00\\uff0c\\u7ed3\\u679c\\u5e26\\u957f\\u5ea6\\u5355\\u4f4d\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch8-67e09a10", "kind": "chapter", "title": "\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 8, "summary": "\\u672c\\u7ae0\\u4ece\\u201c\\u5206\\u6708\\u997c\\u201d\\u7b49\\u751f\\u6d3b\\u60c5\\u5883\\u5f15\\u5165\\uff0c\\u8ba4\\u8bc6\\u51e0\\u5206\\u4e4b\\u4e00\\u548c\\u51e0\\u5206\\u4e4b\\u51e0\\uff0c\\u7406\\u89e3\\u5206\\u6570\\u7684\\u542b\\u4e49\\uff0c\\u5b66\\u4f1a\\u6bd4\\u8f83\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u7684\\u5927\\u5c0f\\uff0c\\u5e76\\u80fd\\u8fdb\\u884c\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u7684\\u7b80\\u5355\\u52a0\\u51cf\\u8ba1\\u7b97\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49\\u3001\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49\\u3001\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0\\u3001\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002 \\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002 \\u60f3\\u4e00\\u60f3\\uff1a3 \\u5206=\\uff08 \\uff09\\u79d2 1\\uff0c2\\uff0c3\\uff0c\\u2026\\uff0c59\\uff0c60\\u3002 2 \\u65f6\\u662f\\u2026", "key_points": ["\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49", "\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49", "\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0", "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83", "\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83", "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5"], "grounded_on_textbook": true}, {"id": "concept-ch8-\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49-0", "kind": "concept", "title": "\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 801, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6838\\u5fc3\\u662f\\u7406\\u89e3\\u628a\\u4e00\\u4e2a\\u7269\\u4f53\\u6216\\u56fe\\u5f62\\u5e73\\u5747\\u5206\\u6210\\u82e5\\u5e72\\u4efd\\uff0c\\u8868\\u793a\\u5176\\u4e2d\\u4e00\\u4efd\\u7684\\u6570\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u4e00\\u3002", "study_suggestion": "\\u2460\\u52a8\\u624b\\u6298\\u4e00\\u6298\\u3001\\u753b\\u4e00\\u753b\\uff0c\\u628a\\u6b63\\u65b9\\u5f62\\u7eb8\\u5e73\\u5747\\u5206\\u62102\\u4efd\\u30014\\u4efd\\uff0c\\u6807\\u51fa\\u6bcf\\u4efd\\u7684\\u5206\\u6570\\u3002\\u2461\\u5224\\u65ad\\u4e0b\\u5217\\u56fe\\u5f62\\u4e2d\\u7684\\u6d82\\u8272\\u90e8\\u5206\\u80fd\\u5426\\u7528\\u5206\\u6570\\u8868\\u793a\\uff0c\\u6ce8\\u610f\\u662f\\u5426\\u5e73\\u5747\\u5206\\u3002\\u2462\\u81ea\\u5df1\\u4e3e\\u4f8b\\u8bf4\\u4e00\\u4e2a\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u5206\\u6570\\uff0c\\u5e76\\u8bf4\\u660e\\u5b83\\u8868\\u793a\\u7684\\u610f\\u4e49\\u3002", "textbook_excerpt": "", "key_points": ["\\u628a\\u4e00\\u4e2a\\u7269\\u4f53\\u6216\\u56fe\\u5f62\\u5e73\\u5747\\u5206\\u6210\\u51e0\\u4efd\\uff0c\\u6bcf\\u4efd\\u5c31\\u662f\\u5b83\\u7684\\u51e0\\u5206\\u4e4b\\u4e00\\u3002", "\\u53ea\\u6709\\u5e73\\u5747\\u5206\\u624d\\u80fd\\u7528\\u5206\\u6570\\u8868\\u793a\\uff0c\\u4e0d\\u662f\\u5e73\\u5747\\u5206\\u4e0d\\u80fd\\u7528\\u5206\\u6570\\u8868\\u793a\\u3002", "\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u5206\\u6570\\uff0c\\u5206\\u5b50\\u90fd\\u662f1\\uff0c\\u5206\\u6bcd\\u8868\\u793a\\u5e73\\u5747\\u5206\\u7684\\u4efd\\u6570\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch8-\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49-1", "kind": "concept", "title": "\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 802, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6838\\u5fc3\\u662f\\u7406\\u89e3\\u628a\\u4e00\\u4e2a\\u6574\\u4f53\\u5e73\\u5747\\u5206\\u6210\\u82e5\\u5e72\\u4efd\\uff0c\\u8868\\u793a\\u5176\\u4e2d\\u51e0\\u4efd\\u7684\\u6570\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u51e0\\u3002", "study_suggestion": "\\u2460\\u7528\\u5706\\u5f62\\u7eb8\\u7247\\u5e73\\u5747\\u5206\\u62108\\u4efd\\uff0c\\u6d82\\u51fa3\\u4efd\\uff0c\\u5199\\u51fa\\u5206\\u6570\\u5e76\\u8bf4\\u51fa\\u542b\\u4e49\\u3002\\u2461\\u6bd4\\u8f83\\u51e0\\u5206\\u4e4b\\u4e00\\u548c\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u5f02\\u540c\\uff0c\\u59821/4\\u548c3/4\\u3002\\u2462\\u5b8c\\u6210\\u8bfe\\u672c\\u4e2d\\u7684\\u6d82\\u8272\\u7ec3\\u4e60\\uff0c\\u52a0\\u6df1\\u7406\\u89e3\\u3002", "textbook_excerpt": "", "key_points": ["\\u628a\\u4e00\\u4e2a\\u6574\\u4f53\\u5e73\\u5747\\u5206\\u6210\\u82e5\\u5e72\\u4efd\\uff0c\\u53d6\\u5176\\u4e2d\\u7684\\u51e0\\u4efd\\uff0c\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u51e0\\u3002", "\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u5206\\u6570\\uff0c\\u5206\\u6bcd\\u8868\\u793a\\u5e73\\u5747\\u5206\\u7684\\u4efd\\u6570\\uff0c\\u5206\\u5b50\\u8868\\u793a\\u6240\\u53d6\\u7684\\u4efd\\u6570\\u3002", "\\u51e0\\u5206\\u4e4b\\u4e00\\u548c\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u5173\\u7cfb\\uff1a\\u51e0\\u4e2a\\u51e0\\u5206\\u4e4b\\u4e00\\u5c31\\u662f\\u51e0\\u5206\\u4e4b\\u51e0\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch8-\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0-2", "kind": "concept", "title": "\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 803, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0\\uff1a\\u5206\\u5b50\\u3001\\u5206\\u6bcd\\u548c\\u5206\\u6570\\u7ebf\\uff0c\\u5e76\\u7406\\u89e3\\u5b83\\u4eec\\u8868\\u793a\\u7684\\u610f\\u4e49\\u3002", "study_suggestion": "\\u2460\\u5199\\u51fa\\u51e0\\u4e2a\\u5206\\u6570\\uff0c\\u6807\\u51fa\\u5206\\u5b50\\u3001\\u5206\\u6bcd\\u548c\\u5206\\u6570\\u7ebf\\u3002\\u2461\\u8bf4\\u51fa\\u6bcf\\u4e2a\\u5206\\u6570\\u4e2d\\u5206\\u6bcd\\u548c\\u5206\\u5b50\\u7684\\u610f\\u4e49\\u3002\\u2462\\u6ce8\\u610f\\u5206\\u6bcd\\u4e0d\\u80fd\\u4e3a0\\uff0c\\u56e0\\u4e3a\\u5e73\\u5747\\u5206\\u7684\\u4efd\\u6570\\u4e0d\\u80fd\\u662f0\\u3002", "textbook_excerpt": "", "key_points": ["\\u5206\\u6570\\u4e2d\\u95f4\\u7684\\u6a2a\\u7ebf\\u53eb\\u5206\\u6570\\u7ebf\\uff0c\\u8868\\u793a\\u5e73\\u5747\\u5206\\u3002", "\\u5206\\u6570\\u7ebf\\u4e0b\\u9762\\u7684\\u6570\\u53eb\\u5206\\u6bcd\\uff0c\\u8868\\u793a\\u628a\\u6574\\u4f53\\u5e73\\u5747\\u5206\\u6210\\u7684\\u4efd\\u6570\\u3002", "\\u5206\\u6570\\u7ebf\\u4e0a\\u9762\\u7684\\u6570\\u53eb\\u5206\\u5b50\\uff0c\\u8868\\u793a\\u6240\\u53d6\\u7684\\u4efd\\u6570\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch8-\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83-3", "kind": "concept", "title": "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 804, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\u7684\\u65b9\\u6cd5\\uff1a\\u5206\\u6bcd\\u76f8\\u540c\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5c31\\u5927\\u3002", "study_suggestion": "\\u2460\\u7528\\u56fe\\u5f62\\u8868\\u793a\\u540c\\u5206\\u6bcd\\u5206\\u6570\\uff0c\\u76f4\\u89c2\\u6bd4\\u8f83\\u5927\\u5c0f\\u3002\\u2461\\u5b8c\\u6210\\u8bfe\\u672c\\u4e2d\\u7684\\u6bd4\\u8f83\\u7ec3\\u4e60\\uff0c\\u59823/5\\u548c2/5\\u3002\\u2462\\u81ea\\u5df1\\u51fa\\u51e0\\u7ec4\\u540c\\u5206\\u6bcd\\u5206\\u6570\\uff0c\\u6bd4\\u8f83\\u5927\\u5c0f\\u5e76\\u8bf4\\u660e\\u7406\\u7531\\u3002", "textbook_excerpt": "", "key_points": ["\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\uff0c\\u5206\\u5b50\\u5927\\u7684\\u5206\\u6570\\u5927\\u3002", "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u8868\\u793a\\u5e73\\u5747\\u5206\\u7684\\u4efd\\u6570\\u76f8\\u540c\\uff0c\\u5206\\u5b50\\u8868\\u793a\\u53d6\\u7684\\u4efd\\u6570\\uff0c\\u53d6\\u7684\\u4efd\\u6570\\u591a\\u5c31\\u5927\\u3002", "\\u6bd4\\u8f83\\u65f6\\u5148\\u770b\\u5206\\u6bcd\\u662f\\u5426\\u76f8\\u540c\\uff0c\\u518d\\u6bd4\\u8f83\\u5206\\u5b50\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch8-\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83-4", "kind": "concept", "title": "\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 805, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u6bd4\\u8f83\\u5927\\u5c0f\\u7684\\u65b9\\u6cd5\\uff1a\\u5206\\u5b50\\u76f8\\u540c\\uff0c\\u5206\\u6bcd\\u5927\\u7684\\u5206\\u6570\\u53cd\\u800c\\u5c0f\\u3002", "study_suggestion": "\\u2460\\u7528\\u540c\\u6837\\u5927\\u5c0f\\u7684\\u7eb8\\u6298\\u51fa1/2\\u30011/4\\u30011/8\\uff0c\\u89c2\\u5bdf\\u5927\\u5c0f\\u3002\\u2461\\u5b8c\\u6210\\u8bfe\\u672c\\u4e2d\\u7684\\u6bd4\\u8f83\\u7ec3\\u4e60\\uff0c\\u59821/2\\u548c1/3\\u3002\\u2462\\u81ea\\u5df1\\u51fa\\u51e0\\u7ec4\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\uff0c\\u6bd4\\u8f83\\u5927\\u5c0f\\u5e76\\u8bf4\\u660e\\u7406\\u7531\\u3002", "textbook_excerpt": "", "key_points": ["\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\uff0c\\u5206\\u6bcd\\u8d8a\\u5927\\uff0c\\u5206\\u6570\\u8d8a\\u5c0f\\u3002", "\\u56e0\\u4e3a\\u5206\\u5b50\\u76f8\\u540c\\uff0c\\u8868\\u793a\\u53d6\\u7684\\u4efd\\u6570\\u90fd\\u662f1\\u4efd\\uff0c\\u5206\\u6bcd\\u8d8a\\u5927\\u8868\\u793a\\u5206\\u7684\\u4efd\\u6570\\u8d8a\\u591a\\uff0c\\u6bcf\\u4efd\\u5c31\\u8d8a\\u5c0f\\u3002", "\\u6bd4\\u8f83\\u65f6\\u5148\\u770b\\u5206\\u5b50\\u662f\\u5426\\u90fd\\u662f1\\uff0c\\u518d\\u6bd4\\u8f83\\u5206\\u6bcd\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch8-\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5-5", "kind": "concept", "title": "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 806, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\uff0c\\u6838\\u5fc3\\u662f\\u638c\\u63e1\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5\\u7684\\u8ba1\\u7b97\\u65b9\\u6cd5\\uff1a\\u5206\\u6bcd\\u4e0d\\u53d8\\uff0c\\u5206\\u5b50\\u76f8\\u52a0\\u51cf\\u3002", "study_suggestion": "\\u2460\\u7528\\u56fe\\u5f62\\u8868\\u793a\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5\\u7684\\u8fc7\\u7a0b\\uff0c\\u59822/5+1/5\\u3002\\u2461\\u5b8c\\u6210\\u8bfe\\u672c\\u4e2d\\u7684\\u8ba1\\u7b97\\u7ec3\\u4e60\\uff0c\\u6ce8\\u610f\\u5206\\u6bcd\\u4e0d\\u53d8\\u3002\\u2462\\u81ea\\u5df1\\u7f16\\u4e00\\u9053\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5\\u5e94\\u7528\\u9898\\u5e76\\u89e3\\u7b54\\u3002", "textbook_excerpt": "", "key_points": ["\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u76f8\\u52a0\\uff0c\\u5206\\u6bcd\\u4e0d\\u53d8\\uff0c\\u5206\\u5b50\\u76f8\\u52a0\\u3002", "\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u76f8\\u51cf\\uff0c\\u5206\\u6bcd\\u4e0d\\u53d8\\uff0c\\u5206\\u5b50\\u76f8\\u51cf\\u3002", "\\u8ba1\\u7b97\\u7ed3\\u679c\\u80fd\\u7ea6\\u5206\\u7684\\u8981\\u7ea6\\u6210\\u6700\\u7b80\\u5206\\u6570\\uff0c\\u4f46\\u672c\\u9636\\u6bb5\\u4e0d\\u8981\\u6c42\\u7ea6\\u5206\\uff0c\\u7ed3\\u679c\\u4fdd\\u6301\\u539f\\u5206\\u6570\\u5f62\\u5f0f\\u5373\\u53ef\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "chapter-ch9-118e7370", "kind": "chapter", "title": "\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408", "chapter_id": "118e7370-104e-4a37-8c26-8a6ab0163063", "chapter_code": "ch9", "order_index": 9, "summary": "\\u672c\\u7ae0\\u901a\\u8fc7\\u96c6\\u5408\\u56fe\\uff08\\u97e6\\u6069\\u56fe\\uff09\\u89e3\\u51b3\\u7b80\\u5355\\u7684\\u91cd\\u53e0\\u95ee\\u9898\\uff0c\\u7406\\u89e3\\u4ea4\\u96c6\\u3001\\u5e76\\u96c6\\u7684\\u6982\\u5ff5\\uff0c\\u5b66\\u4f1a\\u7528\\u96c6\\u5408\\u601d\\u60f3\\u5206\\u6790\\u91cd\\u590d\\u8ba1\\u6570\\u95ee\\u9898\\u3002", "study_suggestion": "\\u2460 \\u5148\\u901a\\u8bfb\\u6559\\u6750\\u300c\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u300d\\u5bf9\\u5e94\\u5c0f\\u8282\\uff0c\\u5efa\\u7acb\\u6574\\u4f53\\u6846\\u67b6\\uff1b\\u2461 \\u6309\\u300c\\u690d\\u6811\\u95ee\\u9898\\u3001\\u4e24\\u7aef\\u90fd\\u683d\\u3001\\u4e24\\u7aef\\u4e0d\\u683d\\u3001\\u95f4\\u9694\\u4e0e\\u68f5\\u6570\\u300d\\u9010\\u4e2a\\u653b\\u514b\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2462 \\u5b8c\\u6210\\u672c\\u7ae0\\u7ec3\\u4e60\\u5e76\\u9488\\u5bf9\\u9519\\u9898\\u56de\\u770b\\u6559\\u6750\\u539f\\u6587\\u3002", "textbook_excerpt": "\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u603b\\u590d\\u4e60\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u957f\\u65b9\\u5f62\\u548c\\u6b63\\u65b9\\u5f62\\u6570\\u5b57\\u7f16\\u7801\\u65f6\\u3001\\u5206\\u3001\\u79d2 10\\u30019\\u30018\\u30017\\u30016\\u3001 5\\u30014\\u30013\\u30012\\u30011\\u3002 1 \\u5206\\u949f\\u5230\\uff0c115 \\u4e2a\\u3002 9 \\u79d2\\u3002 \\u65b0\\u5e74\\u7684\\u949f\\u58f0\\u6572\\u54cd\\u4e86\\uff01 \\u8ba1\\u91cf\\u5f88\\u77ed\\u7684\\u65f6\\u95f4\\uff0c\\u5e38\\u7528\\u79d2\\u3002 \\u79d2\\u662f\\u6bd4\\u5206\\u66f4\\u5c0f\\u7684\\u65f6\\u95f4\\u5355\\u4f4d\\u3002 \\u949f\\u9762\\u4e0a\\u6700\\u957f\\u6700\\u7ec6\\u7684\\u9488\\u662f\\u79d2\\u9488\\u3002 \\u79d2\\u9488\\u8d701 \\u5c0f\\u683c\\u7684\\u65f6\\u95f4\\u662f1 \\u79d2\\u3002 \\u89c2\\u5bdf\\u4e00\\u4e0b\\uff0c\\u79d2\\u9488\\u8d70\\u4e00\\u5708\\uff0c\\u5206\\u9488\\u8d70\\u591a\\u5c11\\u5c0f\\u683c\\u3002 \\u4f60\\u53d1\\u73b0\\u4e86\\u4ec0\\u4e48\\uff1f 1 \\u5206=\\uff08 \\uff09\\u79d2 1 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u6709\\u7684\\u7535\\u5b50\\u8868\\u53ef\\u4ee5\\u663e\\u793a\\u5230\\u79d2\\u3002 \\u8fd9\\u4e9b\\u662f\\u79d2\\u8868\\u3002 \\u4e00\\u822c\\u5728\\u4f53\\u80b2\\u8fd0\\u52a8\\u4e2d\\u7528\\u6765\\u8bb0\\u5f55\\u4ee5\\u79d2\\u4e3a\\u5355\\u4f4d\\u7684\\u65f6\\u95f4\\u3002 6 \\u65f655 \\u520657 \\u79d2 1\\u79d2\\u949f\\u53ef\\u4ee5\\u505a\\u54ea\\u4e9b\\u4e8b\\u60c5\\u5462\\uff1f \\u949f\\u8868\\u6ef4\\u7b54\\u4e00\\u58f0\\u662f1 \\u79d2\\u3002 30 \\u79d2\\u6709\\u591a\\u957f\\uff1f \\u5206\\u522b\\u752830 \\u79d2\\u8fdb\\u884c\\u4e0b\\u9762\\u7684\\u6d3b\\u52a8\\uff0c\\u8bb0\\u5f55\\u7ed3\\u679c\\u3002 60 \\u79d2=\\uff08 \\uff09\\u5206 4 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u520640 \\u79d2=\\uff08 \\uff09\\u79d2 1 \\u5206\\u949f\\u6709\\u591a\\u957f\\uff1f 2 \\u65f6=\\uff08 \\uff09\\u5206 1 \\u65f6\\u662f60 \\u5206\\u3002 \\u6df1\\u547c\\u5438\\u8d70\\u8def\\u5199\\u6570\\u6b21\\u7c73\\u4ece1 \\u5199\\u5230\\u53e6\\u9009\\u4e00\\u9879\\u6d3b\\u52a8\\uff0c\\u505a30 \\u79d2\\u3002 \\u50cf\\u4e0a\\u9762\\u90a3\\u6837\\u8bb0\\u5f55\\u6d3b\\u52a8\\u7684\\u7ed3\\u679c\\u3002 \\u60f3\\u4e00\\u60f3\\uff1a3 \\u5206=\\uff08 \\uff09\\u79d2 1\\uff0c2\\uff0c3\\uff0c\\u2026\\uff0c5\\u2026", "key_points": ["\\u690d\\u6811\\u95ee\\u9898", "\\u4e24\\u7aef\\u90fd\\u683d", "\\u4e24\\u7aef\\u4e0d\\u683d", "\\u95f4\\u9694\\u4e0e\\u68f5\\u6570"], "grounded_on_textbook": true}, {"id": "concept-ch9-\\u690d\\u6811\\u95ee\\u9898-0", "kind": "concept", "title": "\\u690d\\u6811\\u95ee\\u9898", "chapter_id": "118e7370-104e-4a37-8c26-8a6ab0163063", "chapter_code": "ch9", "order_index": 901, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u6570\\u5b66\\u5e7f\\u89d2\\u2014\\u96c6\\u5408\\u7ae0\\u8282\\u4e2d\\u7684\\u690d\\u6811\\u95ee\\u9898\\u3002\\u6838\\u5fc3\\u662f\\u7814\\u7a76\\u5728\\u4e00\\u6761\\u7ebf\\u6bb5\\u4e0a\\u7b49\\u8ddd\\u79bb\\u690d\\u6811\\u65f6\\uff0c\\u68f5\\u6570\\u4e0e\\u95f4\\u9694\\u6570\\u4e4b\\u95f4\\u7684\\u5173\\u7cfb\\u3002", "study_suggestion": "\\u2460\\u753b\\u7ebf\\u6bb5\\u56fe\\u5e2e\\u52a9\\u7406\\u89e3\\u68f5\\u6570\\u4e0e\\u95f4\\u9694\\u6570\\u7684\\u5173\\u7cfb\\uff1b\\u2461\\u719f\\u8bb0\\u4e09\\u79cd\\u60c5\\u51b5\\u4e0b\\u7684\\u68f5\\u6570\\u4e0e\\u95f4\\u9694\\u6570\\u516c\\u5f0f\\uff1b\\u2462\\u591a\\u505a\\u5bf9\\u6bd4\\u7ec3\\u4e60\\uff0c\\u533a\\u5206\\u4e0d\\u540c\\u60c5\\u51b5\\u3002", "textbook_excerpt": "", "key_points": ["\\u690d\\u6811\\u95ee\\u9898\\u901a\\u5e38\\u6d89\\u53ca\\u603b\\u957f\\u3001\\u95f4\\u9694\\u957f\\u5ea6\\u548c\\u95f4\\u9694\\u6570\\u4e09\\u4e2a\\u91cf\\u3002", "\\u95f4\\u9694\\u6570 = \\u603b\\u957f \\u00f7 \\u95f4\\u9694\\u957f\\u5ea6\\u3002", "\\u68f5\\u6570\\u4e0e\\u95f4\\u9694\\u6570\\u7684\\u5173\\u7cfb\\u53d6\\u51b3\\u4e8e\\u4e24\\u7aef\\u662f\\u5426\\u690d\\u6811\\u3002", "\\u89e3\\u51b3\\u690d\\u6811\\u95ee\\u9898\\u9700\\u5148\\u660e\\u786e\\u662f\\u54ea\\u79cd\\u60c5\\u51b5\\uff08\\u4e24\\u7aef\\u90fd\\u683d\\u3001\\u4e24\\u7aef\\u4e0d\\u683d\\u3001\\u53ea\\u683d\\u4e00\\u7aef\\uff09\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch9-\\u4e24\\u7aef\\u90fd\\u683d-1", "kind": "concept", "title": "\\u4e24\\u7aef\\u90fd\\u683d", "chapter_id": "118e7370-104e-4a37-8c26-8a6ab0163063", "chapter_code": "ch9", "order_index": 902, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u690d\\u6811\\u95ee\\u9898\\u4e2d\\u7684\\u4e24\\u7aef\\u90fd\\u683d\\u60c5\\u51b5\\u3002\\u6838\\u5fc3\\u662f\\u5f53\\u4e24\\u7aef\\u90fd\\u690d\\u6811\\u65f6\\uff0c\\u68f5\\u6570\\u6bd4\\u95f4\\u9694\\u6570\\u591a1\\u3002", "study_suggestion": "\\u2460\\u7528\\u753b\\u56fe\\u6cd5\\u6a21\\u62df\\u4e24\\u7aef\\u90fd\\u683d\\u7684\\u690d\\u6811\\u8fc7\\u7a0b\\uff1b\\u2461\\u8bb0\\u5fc6\\u516c\\u5f0f\\u201c\\u68f5\\u6570=\\u95f4\\u9694\\u6570+1\\u201d\\uff1b\\u2462\\u901a\\u8fc7\\u5b9e\\u9645\\u4f8b\\u5b50\\uff08\\u5982\\u8def\\u65c1\\u79cd\\u6811\\uff09\\u52a0\\u6df1\\u7406\\u89e3\\u3002", "textbook_excerpt": "", "key_points": ["\\u4e24\\u7aef\\u90fd\\u683d\\u65f6\\uff0c\\u68f5\\u6570 = \\u95f4\\u9694\\u6570 + 1\\u3002", "\\u95f4\\u9694\\u6570 = \\u68f5\\u6570 - 1\\u3002", "\\u603b\\u957f = \\u95f4\\u9694\\u957f\\u5ea6 \\u00d7 \\u95f4\\u9694\\u6570\\u3002", "\\u82e5\\u5df2\\u77e5\\u68f5\\u6570\\u548c\\u95f4\\u9694\\u957f\\u5ea6\\uff0c\\u53ef\\u6c42\\u603b\\u957f\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch9-\\u4e24\\u7aef\\u4e0d\\u683d-2", "kind": "concept", "title": "\\u4e24\\u7aef\\u4e0d\\u683d", "chapter_id": "118e7370-104e-4a37-8c26-8a6ab0163063", "chapter_code": "ch9", "order_index": 903, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u690d\\u6811\\u95ee\\u9898\\u4e2d\\u7684\\u4e24\\u7aef\\u4e0d\\u683d\\u60c5\\u51b5\\u3002\\u6838\\u5fc3\\u662f\\u5f53\\u4e24\\u7aef\\u90fd\\u4e0d\\u690d\\u6811\\u65f6\\uff0c\\u68f5\\u6570\\u6bd4\\u95f4\\u9694\\u6570\\u5c111\\u3002", "study_suggestion": "\\u2460\\u5bf9\\u6bd4\\u4e24\\u7aef\\u90fd\\u683d\\u7684\\u56fe\\u5f62\\uff0c\\u627e\\u51fa\\u5dee\\u5f02\\uff1b\\u2461\\u8bb0\\u5fc6\\u516c\\u5f0f\\u201c\\u68f5\\u6570=\\u95f4\\u9694\\u6570-1\\u201d\\uff1b\\u2462\\u7ec3\\u4e60\\u5728\\u8def\\u65c1\\u79cd\\u6811\\u4f46\\u4e24\\u7aef\\u6709\\u5efa\\u7b51\\u7269\\u7684\\u60c5\\u51b5\\u3002", "textbook_excerpt": "", "key_points": ["\\u4e24\\u7aef\\u4e0d\\u683d\\u65f6\\uff0c\\u68f5\\u6570 = \\u95f4\\u9694\\u6570 - 1\\u3002", "\\u95f4\\u9694\\u6570 = \\u68f5\\u6570 + 1\\u3002", "\\u603b\\u957f = \\u95f4\\u9694\\u957f\\u5ea6 \\u00d7 \\u95f4\\u9694\\u6570\\u3002", "\\u6ce8\\u610f\\u4e0e\\u4e24\\u7aef\\u90fd\\u683d\\u7684\\u533a\\u522b\\uff0c\\u907f\\u514d\\u6df7\\u6dc6\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch9-\\u95f4\\u9694\\u4e0e\\u68f5\\u6570-3", "kind": "concept", "title": "\\u95f4\\u9694\\u4e0e\\u68f5\\u6570", "chapter_id": "118e7370-104e-4a37-8c26-8a6ab0163063", "chapter_code": "ch9", "order_index": 904, "summary": "\\u672c\\u77e5\\u8bc6\\u70b9\\u5c5e\\u4e8e\\u690d\\u6811\\u95ee\\u9898\\u4e2d\\u7684\\u95f4\\u9694\\u4e0e\\u68f5\\u6570\\u5173\\u7cfb\\u3002\\u6838\\u5fc3\\u662f\\u7406\\u89e3\\u95f4\\u9694\\u6570\\u4e0e\\u68f5\\u6570\\u5728\\u4e0d\\u540c\\u60c5\\u51b5\\u4e0b\\u7684\\u5bf9\\u5e94\\u5173\\u7cfb\\u3002", "study_suggestion": "\\u2460\\u603b\\u7ed3\\u4e09\\u79cd\\u60c5\\u51b5\\u4e0b\\u7684\\u516c\\u5f0f\\uff0c\\u5236\\u4f5c\\u8868\\u683c\\u5bf9\\u6bd4\\uff1b\\u2461\\u901a\\u8fc7\\u753b\\u56fe\\u76f4\\u89c2\\u7406\\u89e3\\u95f4\\u9694\\u4e0e\\u68f5\\u6570\\u7684\\u5173\\u7cfb\\uff1b\\u2462\\u505a\\u7efc\\u5408\\u7ec3\\u4e60\\u9898\\uff0c\\u7075\\u6d3b\\u8fd0\\u7528\\u516c\\u5f0f\\u3002", "textbook_excerpt": "", "key_points": ["\\u95f4\\u9694\\u6570 = \\u603b\\u957f \\u00f7 \\u95f4\\u9694\\u957f\\u5ea6\\u3002", "\\u4e24\\u7aef\\u90fd\\u683d\\uff1a\\u68f5\\u6570 = \\u95f4\\u9694\\u6570 + 1\\u3002", "\\u4e24\\u7aef\\u4e0d\\u683d\\uff1a\\u68f5\\u6570 = \\u95f4\\u9694\\u6570 - 1\\u3002", "\\u53ea\\u683d\\u4e00\\u7aef\\uff1a\\u68f5\\u6570 = \\u95f4\\u9694\\u6570\\u3002", "\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u65f6\\uff0c\\u5148\\u5224\\u65ad\\u5c5e\\u4e8e\\u54ea\\u79cd\\u60c5\\u51b5\\u3002"], "grounded_on_textbook": true, "generation_source": "deepseek+concept-cards"}, {"id": "concept-ch3-\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d-6", "kind": "concept", "title": "\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 307, "summary": "\\u300c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u300d\\u5c5e\\u4e8e\\u300c\\u6d4b\\u91cf\\u300d\\u3002\\u6293\\u4f4f\\u5b9a\\u4e49\\u3001\\u5173\\u952e\\u6b65\\u9aa4\\u4e0e\\u5178\\u578b\\u4f8b\\u9898\\u4e2d\\u7684\\u7b49\\u91cf/\\u8fd0\\u7b97\\u5173\\u7cfb\\uff0c\\u5148\\u7406\\u89e3\\u6cd5\\u5219\\u518d\\u52a8\\u624b\\u7ec3\\u4e60\\u3002", "study_suggestion": "\\u2460 \\u5148\\u8bfb\\u6559\\u6750\\u300c\\u6d4b\\u91cf\\u300d\\u4e2d\\u300c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2461 \\u7528\\u81ea\\u5df1\\u7684\\u8bdd\\u5199\\u51fa 2\\u20133 \\u6761\\u6b65\\u9aa4\\u6216\\u6ce8\\u610f\\u70b9\\uff1b\\u2462 \\u5b8c\\u6210\\u540c\\u7c7b\\u7ec3\\u4e60\\u5e76\\u5bf9\\u7167\\u89e3\\u7b54\\u8ba2\\u6b63\\u3002", "textbook_excerpt": "", "key_points": ["\\u7406\\u89e3\\u300c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u9002\\u7528\\u6761\\u4ef6", "\\u8ddf\\u505a\\u6559\\u6750\\u4f8b\\u9898\\uff0c\\u5206\\u6e05\\u6bcf\\u4e00\\u6b65\\u5728\\u505a\\u4ec0\\u4e48", "\\u72ec\\u7acb\\u7ec3\\u4e60\\u540e\\u56de\\u770b\\u6613\\u9519\\u6b65\\u9aa4"], "grounded_on_textbook": true, "generation_source": "textbook-foci-backfill"}, {"id": "concept-ch3-\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d-7", "kind": "concept", "title": "\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d", "chapter_id": "d3a50c5f-7c17-41e1-8d5d-c5235179a9dc", "chapter_code": "ch3", "order_index": 308, "summary": "\\u300c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d\\u300d\\u5c5e\\u4e8e\\u300c\\u6d4b\\u91cf\\u300d\\u3002\\u6293\\u4f4f\\u5b9a\\u4e49\\u3001\\u5173\\u952e\\u6b65\\u9aa4\\u4e0e\\u5178\\u578b\\u4f8b\\u9898\\u4e2d\\u7684\\u7b49\\u91cf/\\u8fd0\\u7b97\\u5173\\u7cfb\\uff0c\\u5148\\u7406\\u89e3\\u6cd5\\u5219\\u518d\\u52a8\\u624b\\u7ec3\\u4e60\\u3002", "study_suggestion": "\\u2460 \\u5148\\u8bfb\\u6559\\u6750\\u300c\\u6d4b\\u91cf\\u300d\\u4e2d\\u300c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2461 \\u7528\\u81ea\\u5df1\\u7684\\u8bdd\\u5199\\u51fa 2\\u20133 \\u6761\\u6b65\\u9aa4\\u6216\\u6ce8\\u610f\\u70b9\\uff1b\\u2462 \\u5b8c\\u6210\\u540c\\u7c7b\\u7ec3\\u4e60\\u5e76\\u5bf9\\u7167\\u89e3\\u7b54\\u8ba2\\u6b63\\u3002", "textbook_excerpt": "", "key_points": ["\\u7406\\u89e3\\u300c\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u9002\\u7528\\u6761\\u4ef6", "\\u8ddf\\u505a\\u6559\\u6750\\u4f8b\\u9898\\uff0c\\u5206\\u6e05\\u6bcf\\u4e00\\u6b65\\u5728\\u505a\\u4ec0\\u4e48", "\\u72ec\\u7acb\\u7ec3\\u4e60\\u540e\\u56de\\u770b\\u6613\\u9519\\u6b65\\u9aa4"], "grounded_on_textbook": true, "generation_source": "textbook-foci-backfill"}, {"id": "concept-ch8-1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570-6", "kind": "concept", "title": "1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570", "chapter_id": "67e09a10-dd57-4d13-8dae-5eff4558f27c", "chapter_code": "ch8", "order_index": 807, "summary": "\\u300c1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u300d\\u5c5e\\u4e8e\\u300c\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u300d\\u3002\\u6293\\u4f4f\\u5b9a\\u4e49\\u3001\\u5173\\u952e\\u6b65\\u9aa4\\u4e0e\\u5178\\u578b\\u4f8b\\u9898\\u4e2d\\u7684\\u7b49\\u91cf/\\u8fd0\\u7b97\\u5173\\u7cfb\\uff0c\\u5148\\u7406\\u89e3\\u6cd5\\u5219\\u518d\\u52a8\\u624b\\u7ec3\\u4e60\\u3002", "study_suggestion": "\\u2460 \\u5148\\u8bfb\\u6559\\u6750\\u300c\\u5206\\u6570\\u7684\\u521d\\u6b65\\u8ba4\\u8bc6\\u300d\\u4e2d\\u300c1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u4f8b\\u9898\\uff1b\\u2461 \\u7528\\u81ea\\u5df1\\u7684\\u8bdd\\u5199\\u51fa 2\\u20133 \\u6761\\u6b65\\u9aa4\\u6216\\u6ce8\\u610f\\u70b9\\uff1b\\u2462 \\u5b8c\\u6210\\u540c\\u7c7b\\u7ec3\\u4e60\\u5e76\\u5bf9\\u7167\\u89e3\\u7b54\\u8ba2\\u6b63\\u3002", "textbook_excerpt": "", "key_points": ["\\u7406\\u89e3\\u300c1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570\\u300d\\u7684\\u5b9a\\u4e49\\u4e0e\\u9002\\u7528\\u6761\\u4ef6", "\\u8ddf\\u505a\\u6559\\u6750\\u4f8b\\u9898\\uff0c\\u5206\\u6e05\\u6bcf\\u4e00\\u6b65\\u5728\\u505a\\u4ec0\\u4e48", "\\u72ec\\u7acb\\u7ec3\\u4e60\\u540e\\u56de\\u770b\\u6613\\u9519\\u6b65\\u9aa4"], "grounded_on_textbook": true, "generation_source": "textbook-foci-backfill"}], "edges": [{"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch1-be1aac29", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch1-be1aac29", "relation": "contains"}, {"id": "e-contains-chapter-ch1-be1aac29-concept-ch1-\\u79d2\\u7684\\u8ba4\\u8bc6-0", "source": "chapter-ch1-be1aac29", "target": "concept-ch1-\\u79d2\\u7684\\u8ba4\\u8bc6-0", "relation": "contains"}, {"id": "e-contains-chapter-ch1-be1aac29-concept-ch1-\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u73871\\u520660\\u79d2-1", "source": "chapter-ch1-be1aac29", "target": "concept-ch1-\\u5206\\u4e0e\\u79d2\\u7684\\u8fdb\\u73871\\u520660\\u79d2-1", "relation": "contains"}, {"id": "e-contains-chapter-ch1-be1aac29-concept-ch1-\\u65f6\\u5206\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97-2", "source": "chapter-ch1-be1aac29", "target": "concept-ch1-\\u65f6\\u5206\\u79d2\\u4e4b\\u95f4\\u7684\\u6362\\u7b97-2", "relation": "contains"}, {"id": "e-contains-chapter-ch1-be1aac29-concept-ch1-\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97-3", "source": "chapter-ch1-be1aac29", "target": "concept-ch1-\\u7ecf\\u8fc7\\u65f6\\u95f4\\u7684\\u8ba1\\u7b97-3", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch2-275d340a", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch2-275d340a", "relation": "contains"}, {"id": "e-precedes-chapter-ch1-be1aac29-chapter-ch2-275d340a", "source": "chapter-ch1-be1aac29", "target": "chapter-ch2-275d340a", "relation": "precedes"}, {"id": "e-contains-chapter-ch2-275d340a-concept-ch2-\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u62c6\\u6570\\u6cd5-0", "source": "chapter-ch2-275d340a", "target": "concept-ch2-\\u4e24\\u4f4d\\u6570\\u52a0\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u62c6\\u6570\\u6cd5-0", "relation": "contains"}, {"id": "e-contains-chapter-ch2-275d340a-concept-ch2-\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u62c6\\u6570\\u6cd5-1", "source": "chapter-ch2-275d340a", "target": "concept-ch2-\\u4e24\\u4f4d\\u6570\\u51cf\\u4e24\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u62c6\\u6570\\u6cd5-1", "relation": "contains"}, {"id": "e-contains-chapter-ch2-275d340a-concept-ch2-\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u8fdb\\u4f4d-2", "source": "chapter-ch2-275d340a", "target": "concept-ch2-\\u51e0\\u767e\\u51e0\\u5341\\u52a0\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u8fdb\\u4f4d-2", "relation": "contains"}, {"id": "e-contains-chapter-ch2-275d340a-concept-ch2-\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u9000\\u4f4d-3", "source": "chapter-ch2-275d340a", "target": "concept-ch2-\\u51e0\\u767e\\u51e0\\u5341\\u51cf\\u51e0\\u767e\\u51e0\\u5341\\u7684\\u7b14\\u7b97\\u9000\\u4f4d-3", "relation": "contains"}, {"id": "e-contains-chapter-ch2-275d340a-concept-ch2-\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u4f30\\u5927\\u6216\\u4f30\\u5c0f-4", "source": "chapter-ch2-275d340a", "target": "concept-ch2-\\u7528\\u4f30\\u7b97\\u89e3\\u51b3\\u5b9e\\u9645\\u95ee\\u9898\\u4f30\\u5927\\u6216\\u4f30\\u5c0f-4", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch3-d3a50c5f", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch3-d3a50c5f", "relation": "contains"}, {"id": "e-precedes-chapter-ch2-275d340a-chapter-ch3-d3a50c5f", "source": "chapter-ch2-275d340a", "target": "chapter-ch3-d3a50c5f", "relation": "precedes"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c7310\\u6beb\\u7c73-0", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u6beb\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5398\\u7c7310\\u6beb\\u7c73-0", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c7310\\u5398\\u7c731\\u7c7310\\u5206\\u7c73-1", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u5206\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5206\\u7c7310\\u5398\\u7c731\\u7c7310\\u5206\\u7c73-1", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c731000\\u7c73-2", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u5343\\u7c73\\u7684\\u8ba4\\u8bc6\\u53ca1\\u5343\\u7c731000\\u7c73-2", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u54281000\\u5343\\u514b-3", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u5428\\u7684\\u8ba4\\u8bc6\\u53ca1\\u54281000\\u5343\\u514b-3", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5-4", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u957f\\u5ea6\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5-4", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5-5", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u8d28\\u91cf\\u5355\\u4f4d\\u95f4\\u7684\\u6362\\u7b97\\u65b9\\u6cd5-5", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch4-a65cc19d", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch4-a65cc19d", "relation": "contains"}, {"id": "e-precedes-chapter-ch3-d3a50c5f-chapter-ch4-a65cc19d", "source": "chapter-ch3-d3a50c5f", "target": "chapter-ch4-a65cc19d", "relation": "precedes"}, {"id": "e-contains-chapter-ch4-a65cc19d-concept-ch4-\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5-0", "source": "chapter-ch4-a65cc19d", "target": "concept-ch4-\\u4e09\\u4f4d\\u6570\\u52a0\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5-0", "relation": "contains"}, {"id": "e-contains-chapter-ch4-a65cc19d-concept-ch4-\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5-1", "source": "chapter-ch4-a65cc19d", "target": "concept-ch4-\\u8fde\\u7eed\\u8fdb\\u4f4d\\u52a0\\u6cd5-1", "relation": "contains"}, {"id": "e-contains-chapter-ch4-a65cc19d-concept-ch4-\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5-2", "source": "chapter-ch4-a65cc19d", "target": "concept-ch4-\\u4e09\\u4f4d\\u6570\\u51cf\\u6cd5\\u7b14\\u7b97\\u65b9\\u6cd5-2", "relation": "contains"}, {"id": "e-contains-chapter-ch4-a65cc19d-concept-ch4-\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5-3", "source": "chapter-ch4-a65cc19d", "target": "concept-ch4-\\u8fde\\u7eed\\u9000\\u4f4d\\u51cf\\u6cd5-3", "relation": "contains"}, {"id": "e-contains-chapter-ch4-a65cc19d-concept-ch4-\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5-4", "source": "chapter-ch4-a65cc19d", "target": "concept-ch4-\\u52a0\\u51cf\\u6cd5\\u9a8c\\u7b97\\u65b9\\u6cd5-4", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch5-371863dc", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch5-371863dc", "relation": "contains"}, {"id": "e-precedes-chapter-ch4-a65cc19d-chapter-ch5-371863dc", "source": "chapter-ch4-a65cc19d", "target": "chapter-ch5-371863dc", "relation": "precedes"}, {"id": "e-contains-chapter-ch5-371863dc-concept-ch5-\\u500d\\u7684\\u6982\\u5ff5-0", "source": "chapter-ch5-371863dc", "target": "concept-ch5-\\u500d\\u7684\\u6982\\u5ff5-0", "relation": "contains"}, {"id": "e-contains-chapter-ch5-371863dc-concept-ch5-\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d-1", "source": "chapter-ch5-371863dc", "target": "concept-ch5-\\u6c42\\u4e00\\u4e2a\\u6570\\u662f\\u53e6\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d-1", "relation": "contains"}, {"id": "e-contains-chapter-ch5-371863dc-concept-ch5-\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11-2", "source": "chapter-ch5-371863dc", "target": "concept-ch5-\\u6c42\\u4e00\\u4e2a\\u6570\\u7684\\u51e0\\u500d\\u662f\\u591a\\u5c11-2", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch6-901c0286", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch6-901c0286", "relation": "contains"}, {"id": "e-precedes-chapter-ch5-371863dc-chapter-ch6-901c0286", "source": "chapter-ch5-371863dc", "target": "chapter-ch6-901c0286", "relation": "precedes"}, {"id": "e-contains-chapter-ch6-901c0286-concept-ch6-\\u6574\\u5341\\u6574\\u767e\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5-0", "source": "chapter-ch6-901c0286", "target": "concept-ch6-\\u6574\\u5341\\u6574\\u767e\\u6574\\u5343\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u53e3\\u7b97\\u65b9\\u6cd5-0", "relation": "contains"}, {"id": "e-contains-chapter-ch6-901c0286-concept-ch6-\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0-1", "source": "chapter-ch6-901c0286", "target": "concept-ch6-\\u591a\\u4f4d\\u6570\\u4e58\\u4e00\\u4f4d\\u6570\\u7684\\u7b14\\u7b97\\u65b9\\u6cd5\\u4ece\\u4e2a\\u4f4d\\u4e58\\u8d77\\u6ee1\\u51e0\\u5341\\u8fdb\\u51e0-1", "relation": "contains"}, {"id": "e-contains-chapter-ch6-901c0286-concept-ch6-0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970-2", "source": "chapter-ch6-901c0286", "target": "concept-ch6-0\\u4e58\\u4efb\\u4f55\\u6570\\u90fd\\u5f970-2", "relation": "contains"}, {"id": "e-contains-chapter-ch6-901c0286-concept-ch6-\\u4f30\\u7b97\\u65b9\\u6cd5\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570-3", "source": "chapter-ch6-901c0286", "target": "concept-ch6-\\u4f30\\u7b97\\u65b9\\u6cd5\\u628a\\u591a\\u4f4d\\u6570\\u770b\\u6210\\u63a5\\u8fd1\\u7684\\u6574\\u5341\\u6574\\u767e\\u6570-3", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch7-adc8748c", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch7-adc8748c", "relation": "contains"}, {"id": "e-precedes-chapter-ch6-901c0286-chapter-ch7-adc8748c", "source": "chapter-ch6-901c0286", "target": "chapter-ch7-adc8748c", "relation": "precedes"}, {"id": "e-contains-chapter-ch7-adc8748c-concept-ch7-\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81-0", "source": "chapter-ch7-adc8748c", "target": "concept-ch7-\\u56db\\u8fb9\\u5f62\\u7684\\u7279\\u5f81-0", "relation": "contains"}, {"id": "e-contains-chapter-ch7-adc8748c-concept-ch7-\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81-1", "source": "chapter-ch7-adc8748c", "target": "concept-ch7-\\u957f\\u65b9\\u5f62\\u7684\\u7279\\u5f81-1", "relation": "contains"}, {"id": "e-contains-chapter-ch7-adc8748c-concept-ch7-\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81-2", "source": "chapter-ch7-adc8748c", "target": "concept-ch7-\\u6b63\\u65b9\\u5f62\\u7684\\u7279\\u5f81-2", "relation": "contains"}, {"id": "e-contains-chapter-ch7-adc8748c-concept-ch7-\\u5468\\u957f\\u7684\\u6982\\u5ff5-3", "source": "chapter-ch7-adc8748c", "target": "concept-ch7-\\u5468\\u957f\\u7684\\u6982\\u5ff5-3", "relation": "contains"}, {"id": "e-contains-chapter-ch7-adc8748c-concept-ch7-\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f-4", "source": "chapter-ch7-adc8748c", "target": "concept-ch7-\\u957f\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f-4", "relation": "contains"}, {"id": "e-contains-chapter-ch7-adc8748c-concept-ch7-\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f-5", "source": "chapter-ch7-adc8748c", "target": "concept-ch7-\\u6b63\\u65b9\\u5f62\\u5468\\u957f\\u516c\\u5f0f-5", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch8-67e09a10", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch8-67e09a10", "relation": "contains"}, {"id": "e-precedes-chapter-ch7-adc8748c-chapter-ch8-67e09a10", "source": "chapter-ch7-adc8748c", "target": "chapter-ch8-67e09a10", "relation": "precedes"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49-0", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-\\u51e0\\u5206\\u4e4b\\u4e00\\u7684\\u542b\\u4e49-0", "relation": "contains"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49-1", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-\\u51e0\\u5206\\u4e4b\\u51e0\\u7684\\u542b\\u4e49-1", "relation": "contains"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0-2", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-\\u5206\\u6570\\u5404\\u90e8\\u5206\\u7684\\u540d\\u79f0-2", "relation": "contains"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83-3", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83-3", "relation": "contains"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83-4", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-\\u5206\\u5b50\\u662f1\\u7684\\u5206\\u6570\\u5927\\u5c0f\\u6bd4\\u8f83-4", "relation": "contains"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5-5", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-\\u540c\\u5206\\u6bcd\\u5206\\u6570\\u52a0\\u51cf\\u6cd5-5", "relation": "contains"}, {"id": "e-contains-course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c-chapter-ch9-118e7370", "source": "course-c48eadf1-\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c", "target": "chapter-ch9-118e7370", "relation": "contains"}, {"id": "e-precedes-chapter-ch8-67e09a10-chapter-ch9-118e7370", "source": "chapter-ch8-67e09a10", "target": "chapter-ch9-118e7370", "relation": "precedes"}, {"id": "e-contains-chapter-ch9-118e7370-concept-ch9-\\u690d\\u6811\\u95ee\\u9898-0", "source": "chapter-ch9-118e7370", "target": "concept-ch9-\\u690d\\u6811\\u95ee\\u9898-0", "relation": "contains"}, {"id": "e-contains-chapter-ch9-118e7370-concept-ch9-\\u4e24\\u7aef\\u90fd\\u683d-1", "source": "chapter-ch9-118e7370", "target": "concept-ch9-\\u4e24\\u7aef\\u90fd\\u683d-1", "relation": "contains"}, {"id": "e-contains-chapter-ch9-118e7370-concept-ch9-\\u4e24\\u7aef\\u4e0d\\u683d-2", "source": "chapter-ch9-118e7370", "target": "concept-ch9-\\u4e24\\u7aef\\u4e0d\\u683d-2", "relation": "contains"}, {"id": "e-contains-chapter-ch9-118e7370-concept-ch9-\\u95f4\\u9694\\u4e0e\\u68f5\\u6570-3", "source": "chapter-ch9-118e7370", "target": "concept-ch9-\\u95f4\\u9694\\u4e0e\\u68f5\\u6570-3", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d-6", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u9009\\u62e9\\u5408\\u9002\\u7684\\u957f\\u5ea6\\u5355\\u4f4d-6", "relation": "contains"}, {"id": "e-contains-chapter-ch3-d3a50c5f-concept-ch3-\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d-7", "source": "chapter-ch3-d3a50c5f", "target": "concept-ch3-\\u9009\\u62e9\\u5408\\u9002\\u7684\\u8d28\\u91cf\\u5355\\u4f4d-7", "relation": "contains"}, {"id": "e-contains-chapter-ch8-67e09a10-concept-ch8-1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570-6", "source": "chapter-ch8-67e09a10", "target": "concept-ch8-1\\u51cf\\u53bb\\u4e00\\u4e2a\\u5206\\u6570-6", "relation": "contains"}]}}	{"headings": ["\\u6587\\u4ef6\\uff1a\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf", "2.\\u7b14\\u7b97\\u4e58\\u6cd5\\u8fd8\\u53ef\\u4ee5\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002", "2.\\u2005\\u5206\\u6570\\u7684\\u7b80\\u5355\\u8ba1\\u7b97\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002"], "chapters": [{"code": "ch1", "title": "\\u6587\\u4ef6\\uff1a\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66___\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c.pdf", "order_index": 1}, {"code": "ch2", "title": "2.\\u7b14\\u7b97\\u4e58\\u6cd5\\u8fd8\\u53ef\\u4ee5\\u5217\\u7ad6\\u5f0f\\u8ba1\\u7b97\\u3002", "order_index": 2}, {"code": "ch3", "title": "2.\\u2005\\u5206\\u6570\\u7684\\u7b80\\u5355\\u8ba1\\u7b97\\u8ba1\\u7b97\\u4e0b\\u9762\\u5404\\u9898\\u3002", "order_index": 3}], "source_characters": 25309}	义务教育教科书_·_数学三年级上册.pdf	mixed/course-import	uploads/protected/courses/a5eb8eb4-3c9b-4ff7-b2b9-84ae6f576cf9/imports/8dc443ec05ae4ea38cc0cec358a3872e	f	ready	2026-08-13 11:05:10.760992	2026-08-13 11:05:59.405631	2026-08-13 11:05:57.923802
\.


--
-- Data for Name: exercise_hint_cache; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.exercise_hint_cache (id, exercise_item_id, hint_level, hint_text, model, prompt_hash, created_at) FROM stdin;
\.


--
-- Data for Name: exercise_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.exercise_items (id, subject_id, knowledge_node_id, chapter_id, source_annotation, item_type, stem, options, answer_key, rubric, hints, initial_code, expected_output, test_cases, difficulty, estimated_seconds, tags, llm_generation_meta, created_at, updated_at, question_group_id, source_type, source_task_id) FROM stdin;
\.


--
-- Data for Name: exercise_results; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.exercise_results (id, user_id, exercise_id, status, score, error_tags, submitted_at) FROM stdin;
\.


--
-- Data for Name: exercises; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.exercises (id, title, exercise_type, difficulty, linked_nodes, content, answer) FROM stdin;
\.


--
-- Data for Name: knowledge_nodes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.knowledge_nodes (id, code, title, difficulty, duration_minutes, prerequisites, attributes, subject_id, chapter_id, description, order_index, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: learning_path_clarification_message; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.learning_path_clarification_message (id, session_id, role, message_type, content, structured_payload, turn_index, created_at) FROM stdin;
\.


--
-- Data for Name: learning_path_clarification_session; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.learning_path_clarification_session (id, user_id, subject_key, status, current_turn_index, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: learning_path_generation_context; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.learning_path_generation_context (id, session_id, goal_summary, constraints_json, prompt_inputs_json, generated_path_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: learning_path_preference_snapshot; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.learning_path_preference_snapshot (id, session_id, known_node_ids, target_node_ids, avoid_node_ids, free_text_notes, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: learning_tasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.learning_tasks (id, user_id, title, task_type, payload, due_date, status, created_at) FROM stdin;
\.


--
-- Data for Name: platform_notifications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.platform_notifications (id, recipient_id, actor_id, notification_type, title, message, payload, is_read, created_at) FROM stdin;
c9d14034-a81f-4bdb-a925-885252eca2b2	752bfefc-17f2-4149-8442-d034f382991a	a5eb8eb4-3c9b-4ff7-b2b9-84ae6f576cf9	course_published	新课程已发布	老师发布了《义务教育教科书_·_数学三年级上册》，可以开始学习了。	{"course_id": "c48eadf1-a564-4f86-9806-c3dfbadd04f8", "course_title": "\\u4e49\\u52a1\\u6559\\u80b2\\u6559\\u79d1\\u4e66_\\u00b7_\\u6570\\u5b66\\u4e09\\u5e74\\u7ea7\\u4e0a\\u518c"}	f	2026-08-13 11:05:57.925382+00
\.


--
-- Data for Name: question_groups; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.question_groups (id, user_id, source_type, source_task_id, source_annotation, subject_id, title, description, status, item_count, last_synced_at, created_at, updated_at, learning_path_id, learning_path_version, learning_path_version_name, source_day, source_chapter_id, source_chapter_title, source_task_title, source_scope_key) FROM stdin;
\.


--
-- Data for Name: question_recommendations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.question_recommendations (id, user_id, exercise_item_id, score, reason_code, reason_detail, source, generated_at, expires_at) FROM stdin;
\.


--
-- Data for Name: subject_skill_map; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.subject_skill_map (id, subject_key, version, tree_json, is_active, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: subjects; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.subjects (id, key, name, icon, description, is_active, created_at) FROM stdin;
\.


--
-- Data for Name: user_achievements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_achievements (id, user_id, badge_id, awarded_at, meta) FROM stdin;
\.


--
-- Data for Name: user_behavior_memory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_behavior_memory (id, user_id, behavior_type, context, event_metadata, created_at) FROM stdin;
\.


--
-- Data for Name: user_context_memory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_context_memory (id, user_id, context_type, context_data, expires_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_exercise_progress; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_exercise_progress (id, user_id, exercise_item_id, status, attempts_count, correct_count, wrong_count, last_attempt_at, last_correct_at, last_wrong_at, mastery_score, next_review_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_gamification_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_gamification_profiles (id, user_id, level, xp, total_points, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_interaction_memory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_interaction_memory (id, user_id, interaction_type, question, response, context, is_helpful, feedback_text, model_used, created_at) FROM stdin;
\.


--
-- Data for Name: user_learning_paths; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_learning_paths (id, user_id, goal, total_days, daily_minutes, data, created_at, updated_at, subject_key, version, is_active, version_name, archived_at) FROM stdin;
\.


--
-- Data for Name: user_learning_pattern; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_learning_pattern (id, user_id, pattern_type, pattern_description, pattern_data, evidence_count, confidence, first_observed_at, last_observed_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_llm_configs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_llm_configs (id, user_id, model_role, api_base_url, api_key_encrypted, model_name, temperature, max_tokens, timeout_seconds, is_active, created_at, updated_at) FROM stdin;
d2c132c7-90da-44b1-bf03-fe8805f335f1	a5eb8eb4-3c9b-4ff7-b2b9-84ae6f576cf9	default	https://api.deepseek.com	gAAAAABqfaPdQsSi0OfO6JnCmTTX4xivyMIEgoQyxS0qb7uInh4l4j_7itC8RUFJUouPpK5pQAlLdhqzjFs_16XP5DWvcbflE8X5fIAWKZEPDhSj7ceN6YQMf4eB-d-NGtJggZDRBYJO	deepseek-v4-flash	70	2048	30	t	2026-08-13 11:00:45.213543	2026-08-13 11:00:45.213548
\.


--
-- Data for Name: user_node_masteries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_node_masteries (id, user_id, knowledge_node_id, mastery, status, practice_count, correct_count, last_practiced_at, evidence, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_node_states; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_node_states (id, user_id, node_code, status, mastery, updated_at, latest_errors) FROM stdin;
\.


--
-- Data for Name: user_practice_streaks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_practice_streaks (id, user_id, subject_id, current_streak_days, longest_streak_days, last_practice_date, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_preference_memory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_preference_memory (id, user_id, preference_key, preference_value, confidence_score, evidence_count, last_observed_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_profiles (id, user_id, preferences, portrait, updated_at) FROM stdin;
97343c93-0695-417e-ae7f-08c12a208fc8	a5eb8eb4-3c9b-4ff7-b2b9-84ae6f576cf9	{}	{"nickname": "Teacher1", "learning_stage": "", "learning_goals": "", "onboarding_completed": "true", "message": "Onboarding pending survey & diagnostics"}	2026-08-13 10:59:34.124074
bc3fdbe8-83d2-4a7d-97ae-b60d614ab3c8	752bfefc-17f2-4149-8442-d034f382991a	{}	{"nickname": "Student1", "learning_stage": "", "learning_goals": "", "onboarding_completed": "true", "message": "Onboarding pending survey & diagnostics"}	2026-08-13 11:05:20.151404
\.


--
-- Data for Name: user_question_group_stats; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_question_group_stats (id, user_id, question_group_id, attempts_count, correct_count, wrong_count, accuracy_rate, completed_count, total_count, last_practiced_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_skill_tree_snapshot; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_skill_tree_snapshot (id, user_id, subject_key, name, base_version, tree_json, is_active, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_subject_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_subject_profiles (id, user_id, subject_id, level, pace_preference, goal, onboarding_status, diagnostic_summary, ability_tags, active_learning_path_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_subject_skill_expansion_node; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_subject_skill_expansion_node (id, user_id, subject_key, parent_node_id, node_id, label, description, tags, order_index, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_wrong_questions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_wrong_questions (id, user_id, exercise_item_id, wrong_count, last_wrong_at, resolved_at, last_attempt_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (id, email, phone, hashed_password, created_at, pace_preference, survey_answers, ability_tags, last_login, role, class_name, managed_classes) FROM stdin;
752bfefc-17f2-4149-8442-d034f382991a	student@edu.com	\N	$argon2id$v=19$m=65536,t=3,p=4$g/CeE6KU0to7h3BurRViDA$XceG9VY2g1WiHd3GgfK9u2HFSiK4HfPuVA3IX2UDkcc	2026-08-13 11:05:06.809289	medium	{}	{}	2026-08-13 11:05:11.646978	student	1班	\N
a5eb8eb4-3c9b-4ff7-b2b9-84ae6f576cf9	teacher@edu.com	\N	$argon2id$v=19$m=65536,t=3,p=4$dA7BuJdSas1Za41xztn7vw$mkeYmL3GilhLsMZov3BJ2c0/6zJcbtYKlxWkzkcwKl4	2026-08-13 10:59:15.510314	medium	{}	{}	2026-08-13 11:05:31.222162	teacher	\N	["1\\u73ed", "6\\u73ed", "7\\u73ed", "2\\u73ed", "3\\u73ed", "5\\u73ed", "10\\u73ed", "9\\u73ed", "4\\u73ed", "8\\u73ed"]
\.


--
-- Data for Name: weaknesses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.weaknesses (id, user_id, node_code, error_tag, count, updated_at) FROM stdin;
\.


--
-- Name: achievement_badges achievement_badges_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.achievement_badges
    ADD CONSTRAINT achievement_badges_pkey PRIMARY KEY (id);


--
-- Name: alembic_version alembic_version_pkc; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alembic_version
    ADD CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num);


--
-- Name: attempts attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_pkey PRIMARY KEY (id);


--
-- Name: chapters chapters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chapters
    ADD CONSTRAINT chapters_pkey PRIMARY KEY (id);


--
-- Name: class_join_applications class_join_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.class_join_applications
    ADD CONSTRAINT class_join_applications_pkey PRIMARY KEY (id);


--
-- Name: classroom_sessions classroom_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.classroom_sessions
    ADD CONSTRAINT classroom_sessions_pkey PRIMARY KEY (id);


--
-- Name: community_comment_likes community_comment_likes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comment_likes
    ADD CONSTRAINT community_comment_likes_pkey PRIMARY KEY (id);


--
-- Name: community_comments community_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comments
    ADD CONSTRAINT community_comments_pkey PRIMARY KEY (id);


--
-- Name: community_notifications community_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_notifications
    ADD CONSTRAINT community_notifications_pkey PRIMARY KEY (id);


--
-- Name: community_post_likes community_post_likes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_post_likes
    ADD CONSTRAINT community_post_likes_pkey PRIMARY KEY (id);


--
-- Name: community_posts community_posts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_posts
    ADD CONSTRAINT community_posts_pkey PRIMARY KEY (id);


--
-- Name: concept_contents concept_contents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.concept_contents
    ADD CONSTRAINT concept_contents_pkey PRIMARY KEY (id);


--
-- Name: conversation_messages conversation_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_messages
    ADD CONSTRAINT conversation_messages_pkey PRIMARY KEY (id);


--
-- Name: conversation_sessions conversation_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_sessions
    ADD CONSTRAINT conversation_sessions_pkey PRIMARY KEY (id);


--
-- Name: course_attempts course_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_attempts
    ADD CONSTRAINT course_attempts_pkey PRIMARY KEY (id);


--
-- Name: course_chapters course_chapters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_chapters
    ADD CONSTRAINT course_chapters_pkey PRIMARY KEY (id);


--
-- Name: course_exercises course_exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_exercises
    ADD CONSTRAINT course_exercises_pkey PRIMARY KEY (id);


--
-- Name: course_review_items course_review_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_review_items
    ADD CONSTRAINT course_review_items_pkey PRIMARY KEY (id);


--
-- Name: course_source_chunks course_source_chunks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_source_chunks
    ADD CONSTRAINT course_source_chunks_pkey PRIMARY KEY (id);


--
-- Name: courses courses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (id);


--
-- Name: exercise_hint_cache exercise_hint_cache_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_hint_cache
    ADD CONSTRAINT exercise_hint_cache_pkey PRIMARY KEY (id);


--
-- Name: exercise_items exercise_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_items
    ADD CONSTRAINT exercise_items_pkey PRIMARY KEY (id);


--
-- Name: exercise_results exercise_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_results
    ADD CONSTRAINT exercise_results_pkey PRIMARY KEY (id);


--
-- Name: exercises exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercises
    ADD CONSTRAINT exercises_pkey PRIMARY KEY (id);


--
-- Name: knowledge_nodes knowledge_nodes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.knowledge_nodes
    ADD CONSTRAINT knowledge_nodes_pkey PRIMARY KEY (id);


--
-- Name: learning_path_clarification_message learning_path_clarification_message_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_clarification_message
    ADD CONSTRAINT learning_path_clarification_message_pkey PRIMARY KEY (id);


--
-- Name: learning_path_clarification_session learning_path_clarification_session_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_clarification_session
    ADD CONSTRAINT learning_path_clarification_session_pkey PRIMARY KEY (id);


--
-- Name: learning_path_generation_context learning_path_generation_context_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_generation_context
    ADD CONSTRAINT learning_path_generation_context_pkey PRIMARY KEY (id);


--
-- Name: learning_path_preference_snapshot learning_path_preference_snapshot_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_preference_snapshot
    ADD CONSTRAINT learning_path_preference_snapshot_pkey PRIMARY KEY (id);


--
-- Name: learning_tasks learning_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_tasks
    ADD CONSTRAINT learning_tasks_pkey PRIMARY KEY (id);


--
-- Name: platform_notifications platform_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_notifications
    ADD CONSTRAINT platform_notifications_pkey PRIMARY KEY (id);


--
-- Name: question_groups question_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_groups
    ADD CONSTRAINT question_groups_pkey PRIMARY KEY (id);


--
-- Name: question_recommendations question_recommendations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_recommendations
    ADD CONSTRAINT question_recommendations_pkey PRIMARY KEY (id);


--
-- Name: subject_skill_map subject_skill_map_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subject_skill_map
    ADD CONSTRAINT subject_skill_map_pkey PRIMARY KEY (id);


--
-- Name: subjects subjects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subjects
    ADD CONSTRAINT subjects_pkey PRIMARY KEY (id);


--
-- Name: chapters uq_chapter_subject_code; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chapters
    ADD CONSTRAINT uq_chapter_subject_code UNIQUE (subject_id, code);


--
-- Name: classroom_sessions uq_classroom_sessions_scope; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.classroom_sessions
    ADD CONSTRAINT uq_classroom_sessions_scope UNIQUE (user_id, source_scope_key);


--
-- Name: community_comment_likes uq_community_comment_likes_comment_user; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comment_likes
    ADD CONSTRAINT uq_community_comment_likes_comment_user UNIQUE (comment_id, user_id);


--
-- Name: community_post_likes uq_community_post_likes_post_user; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_post_likes
    ADD CONSTRAINT uq_community_post_likes_post_user UNIQUE (post_id, user_id);


--
-- Name: concept_contents uq_concept_contents_scope; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.concept_contents
    ADD CONSTRAINT uq_concept_contents_scope UNIQUE (user_id, source_scope_key);


--
-- Name: course_attempts uq_course_attempts_user_exercise; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_attempts
    ADD CONSTRAINT uq_course_attempts_user_exercise UNIQUE (user_id, exercise_id);


--
-- Name: exercise_hint_cache uq_exercise_hint_cache; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_hint_cache
    ADD CONSTRAINT uq_exercise_hint_cache UNIQUE (exercise_item_id, hint_level, prompt_hash);


--
-- Name: question_groups uq_question_groups_source_scope; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_groups
    ADD CONSTRAINT uq_question_groups_source_scope UNIQUE (user_id, source_type, source_scope_key);


--
-- Name: question_recommendations uq_question_recommendations; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_recommendations
    ADD CONSTRAINT uq_question_recommendations UNIQUE (user_id, exercise_item_id);


--
-- Name: user_achievements uq_user_achievements; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_achievements
    ADD CONSTRAINT uq_user_achievements UNIQUE (user_id, badge_id);


--
-- Name: user_exercise_progress uq_user_exercise_progress; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_exercise_progress
    ADD CONSTRAINT uq_user_exercise_progress UNIQUE (user_id, exercise_item_id);


--
-- Name: user_gamification_profiles uq_user_gamification_profiles_user_id; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_gamification_profiles
    ADD CONSTRAINT uq_user_gamification_profiles_user_id UNIQUE (user_id);


--
-- Name: user_node_masteries uq_user_node_mastery; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_node_masteries
    ADD CONSTRAINT uq_user_node_mastery UNIQUE (user_id, knowledge_node_id);


--
-- Name: user_practice_streaks uq_user_practice_streaks; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_practice_streaks
    ADD CONSTRAINT uq_user_practice_streaks UNIQUE (user_id, subject_id);


--
-- Name: user_question_group_stats uq_user_question_group_stats; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_question_group_stats
    ADD CONSTRAINT uq_user_question_group_stats UNIQUE (user_id, question_group_id);


--
-- Name: user_subject_profiles uq_user_subject_profile; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subject_profiles
    ADD CONSTRAINT uq_user_subject_profile UNIQUE (user_id, subject_id);


--
-- Name: user_wrong_questions uq_user_wrong_questions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_wrong_questions
    ADD CONSTRAINT uq_user_wrong_questions UNIQUE (user_id, exercise_item_id);


--
-- Name: user_achievements user_achievements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_achievements
    ADD CONSTRAINT user_achievements_pkey PRIMARY KEY (id);


--
-- Name: user_behavior_memory user_behavior_memory_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_behavior_memory
    ADD CONSTRAINT user_behavior_memory_pkey PRIMARY KEY (id);


--
-- Name: user_context_memory user_context_memory_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_context_memory
    ADD CONSTRAINT user_context_memory_pkey PRIMARY KEY (id);


--
-- Name: user_exercise_progress user_exercise_progress_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_exercise_progress
    ADD CONSTRAINT user_exercise_progress_pkey PRIMARY KEY (id);


--
-- Name: user_gamification_profiles user_gamification_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_gamification_profiles
    ADD CONSTRAINT user_gamification_profiles_pkey PRIMARY KEY (id);


--
-- Name: user_interaction_memory user_interaction_memory_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_interaction_memory
    ADD CONSTRAINT user_interaction_memory_pkey PRIMARY KEY (id);


--
-- Name: user_learning_paths user_learning_paths_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_learning_paths
    ADD CONSTRAINT user_learning_paths_pkey PRIMARY KEY (id);


--
-- Name: user_learning_pattern user_learning_pattern_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_learning_pattern
    ADD CONSTRAINT user_learning_pattern_pkey PRIMARY KEY (id);


--
-- Name: user_llm_configs user_llm_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_llm_configs
    ADD CONSTRAINT user_llm_configs_pkey PRIMARY KEY (id);


--
-- Name: user_node_masteries user_node_masteries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_node_masteries
    ADD CONSTRAINT user_node_masteries_pkey PRIMARY KEY (id);


--
-- Name: user_node_states user_node_states_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_node_states
    ADD CONSTRAINT user_node_states_pkey PRIMARY KEY (id);


--
-- Name: user_practice_streaks user_practice_streaks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_practice_streaks
    ADD CONSTRAINT user_practice_streaks_pkey PRIMARY KEY (id);


--
-- Name: user_preference_memory user_preference_memory_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_preference_memory
    ADD CONSTRAINT user_preference_memory_pkey PRIMARY KEY (id);


--
-- Name: user_profiles user_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_pkey PRIMARY KEY (id);


--
-- Name: user_question_group_stats user_question_group_stats_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_question_group_stats
    ADD CONSTRAINT user_question_group_stats_pkey PRIMARY KEY (id);


--
-- Name: user_skill_tree_snapshot user_skill_tree_snapshot_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_skill_tree_snapshot
    ADD CONSTRAINT user_skill_tree_snapshot_pkey PRIMARY KEY (id);


--
-- Name: user_subject_profiles user_subject_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subject_profiles
    ADD CONSTRAINT user_subject_profiles_pkey PRIMARY KEY (id);


--
-- Name: user_subject_skill_expansion_node user_subject_skill_expansion_node_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subject_skill_expansion_node
    ADD CONSTRAINT user_subject_skill_expansion_node_pkey PRIMARY KEY (id);


--
-- Name: user_wrong_questions user_wrong_questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_wrong_questions
    ADD CONSTRAINT user_wrong_questions_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: weaknesses weaknesses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weaknesses
    ADD CONSTRAINT weaknesses_pkey PRIMARY KEY (id);


--
-- Name: idx_behavior_user_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_behavior_user_time ON public.user_behavior_memory USING btree (user_id, created_at);


--
-- Name: idx_behavior_user_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_behavior_user_type ON public.user_behavior_memory USING btree (user_id, behavior_type);


--
-- Name: idx_context_user_expires; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_context_user_expires ON public.user_context_memory USING btree (user_id, expires_at);


--
-- Name: idx_context_user_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_context_user_type ON public.user_context_memory USING btree (user_id, context_type);


--
-- Name: idx_interaction_user_helpful; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_interaction_user_helpful ON public.user_interaction_memory USING btree (user_id, is_helpful);


--
-- Name: idx_interaction_user_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_interaction_user_time ON public.user_interaction_memory USING btree (user_id, created_at);


--
-- Name: idx_learning_path_generation_context_session; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_learning_path_generation_context_session ON public.learning_path_generation_context USING btree (session_id);


--
-- Name: idx_learning_path_message_session_turn; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_learning_path_message_session_turn ON public.learning_path_clarification_message USING btree (session_id, turn_index);


--
-- Name: idx_learning_path_session_user_subject; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_learning_path_session_user_subject ON public.learning_path_clarification_session USING btree (user_id, subject_key);


--
-- Name: idx_learning_path_snapshot_session; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_learning_path_snapshot_session ON public.learning_path_preference_snapshot USING btree (session_id);


--
-- Name: idx_pattern_confidence; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pattern_confidence ON public.user_learning_pattern USING btree (user_id, confidence);


--
-- Name: idx_pattern_user_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pattern_user_type ON public.user_learning_pattern USING btree (user_id, pattern_type);


--
-- Name: idx_preference_confidence; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_preference_confidence ON public.user_preference_memory USING btree (user_id, confidence_score);


--
-- Name: idx_preference_user_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_preference_user_key ON public.user_preference_memory USING btree (user_id, preference_key);


--
-- Name: idx_subject_skill_map_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_subject_skill_map_active ON public.subject_skill_map USING btree (subject_key, is_active);


--
-- Name: idx_subject_skill_map_version; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_subject_skill_map_version ON public.subject_skill_map USING btree (subject_key, version);


--
-- Name: idx_user_snapshot_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_user_snapshot_active ON public.user_skill_tree_snapshot USING btree (user_id, subject_key) WHERE (is_active = true);


--
-- Name: idx_user_snapshot_list; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_snapshot_list ON public.user_skill_tree_snapshot USING btree (user_id, subject_key);


--
-- Name: idx_user_subject_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subject_active ON public.user_learning_paths USING btree (user_id, subject_key, is_active);


--
-- Name: idx_user_subject_skill_expansion_node; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_user_subject_skill_expansion_node ON public.user_subject_skill_expansion_node USING btree (user_id, subject_key, node_id);


--
-- Name: idx_user_subject_skill_expansion_parent; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subject_skill_expansion_parent ON public.user_subject_skill_expansion_node USING btree (user_id, subject_key, parent_node_id);


--
-- Name: idx_user_subject_version; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_subject_version ON public.user_learning_paths USING btree (user_id, subject_key, version);


--
-- Name: ix_achievement_badges_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_achievement_badges_code ON public.achievement_badges USING btree (code);


--
-- Name: ix_attempt_user_exercise; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_attempt_user_exercise ON public.attempts USING btree (user_id, exercise_item_id);


--
-- Name: ix_attempts_exercise_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_attempts_exercise_item_id ON public.attempts USING btree (exercise_item_id);


--
-- Name: ix_attempts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_attempts_user_id ON public.attempts USING btree (user_id);


--
-- Name: ix_chapter_subject_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_chapter_subject_order ON public.chapters USING btree (subject_id, order_index);


--
-- Name: ix_chapters_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_chapters_code ON public.chapters USING btree (code);


--
-- Name: ix_chapters_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_chapters_subject_id ON public.chapters USING btree (subject_id);


--
-- Name: ix_class_join_applications_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_class_join_applications_class_name ON public.class_join_applications USING btree (class_name);


--
-- Name: ix_class_join_applications_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_class_join_applications_status ON public.class_join_applications USING btree (status);


--
-- Name: ix_class_join_applications_student_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_class_join_applications_student_user_id ON public.class_join_applications USING btree (student_user_id);


--
-- Name: ix_class_join_applications_target_teacher_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_class_join_applications_target_teacher_id ON public.class_join_applications USING btree (target_teacher_id);


--
-- Name: ix_class_join_status_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_class_join_status_created ON public.class_join_applications USING btree (status, created_at);


--
-- Name: ix_classroom_sessions_scope; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_classroom_sessions_scope ON public.classroom_sessions USING btree (user_id, source_scope_key);


--
-- Name: ix_classroom_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_classroom_sessions_user_id ON public.classroom_sessions USING btree (user_id);


--
-- Name: ix_community_comment_likes_comment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_comment_likes_comment_id ON public.community_comment_likes USING btree (comment_id);


--
-- Name: ix_community_comment_likes_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_comment_likes_user_id ON public.community_comment_likes USING btree (user_id);


--
-- Name: ix_community_comments_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_comments_author_id ON public.community_comments USING btree (author_id);


--
-- Name: ix_community_comments_post_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_comments_post_id ON public.community_comments USING btree (post_id);


--
-- Name: ix_community_notifications_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_notifications_created_at ON public.community_notifications USING btree (created_at);


--
-- Name: ix_community_notifications_recipient_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_notifications_recipient_id ON public.community_notifications USING btree (recipient_id);


--
-- Name: ix_community_notifications_recipient_read; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_notifications_recipient_read ON public.community_notifications USING btree (recipient_id, is_read);


--
-- Name: ix_community_post_likes_post_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_post_likes_post_id ON public.community_post_likes USING btree (post_id);


--
-- Name: ix_community_post_likes_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_post_likes_user_id ON public.community_post_likes USING btree (user_id);


--
-- Name: ix_community_posts_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_posts_author_id ON public.community_posts USING btree (author_id);


--
-- Name: ix_community_posts_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_community_posts_created_at ON public.community_posts USING btree (created_at);


--
-- Name: ix_concept_contents_scope; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_concept_contents_scope ON public.concept_contents USING btree (user_id, source_scope_key);


--
-- Name: ix_concept_contents_task_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_concept_contents_task_id ON public.concept_contents USING btree (task_id);


--
-- Name: ix_concept_contents_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_concept_contents_user_id ON public.concept_contents USING btree (user_id);


--
-- Name: ix_conversation_messages_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_conversation_messages_session_id ON public.conversation_messages USING btree (session_id);


--
-- Name: ix_conversation_sessions_scope_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_conversation_sessions_scope_id ON public.conversation_sessions USING btree (scope_id);


--
-- Name: ix_conversation_sessions_scope_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_conversation_sessions_scope_type ON public.conversation_sessions USING btree (scope_type);


--
-- Name: ix_conversation_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_conversation_sessions_user_id ON public.conversation_sessions USING btree (user_id);


--
-- Name: ix_course_attempts_chapter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_attempts_chapter_id ON public.course_attempts USING btree (chapter_id);


--
-- Name: ix_course_attempts_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_attempts_course_id ON public.course_attempts USING btree (course_id);


--
-- Name: ix_course_attempts_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_attempts_created_at ON public.course_attempts USING btree (created_at);


--
-- Name: ix_course_attempts_exercise_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_attempts_exercise_id ON public.course_attempts USING btree (exercise_id);


--
-- Name: ix_course_attempts_user_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_attempts_user_created ON public.course_attempts USING btree (user_id, created_at);


--
-- Name: ix_course_attempts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_attempts_user_id ON public.course_attempts USING btree (user_id);


--
-- Name: ix_course_chapters_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_chapters_code ON public.course_chapters USING btree (code);


--
-- Name: ix_course_chapters_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_chapters_course_id ON public.course_chapters USING btree (course_id);


--
-- Name: ix_course_exercises_chapter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_exercises_chapter_id ON public.course_exercises USING btree (chapter_id);


--
-- Name: ix_course_exercises_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_exercises_course_id ON public.course_exercises USING btree (course_id);


--
-- Name: ix_course_exercises_item_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_exercises_item_type ON public.course_exercises USING btree (item_type);


--
-- Name: ix_course_review_items_chapter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_review_items_chapter_id ON public.course_review_items USING btree (chapter_id);


--
-- Name: ix_course_review_items_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_review_items_course_id ON public.course_review_items USING btree (course_id);


--
-- Name: ix_course_review_items_exercise_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_review_items_exercise_id ON public.course_review_items USING btree (exercise_id);


--
-- Name: ix_course_review_items_mastered; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_review_items_mastered ON public.course_review_items USING btree (mastered);


--
-- Name: ix_course_review_items_next_review_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_review_items_next_review_at ON public.course_review_items USING btree (next_review_at);


--
-- Name: ix_course_review_items_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_review_items_user_id ON public.course_review_items USING btree (user_id);


--
-- Name: ix_course_source_chunks_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_source_chunks_course_id ON public.course_source_chunks USING btree (course_id);


--
-- Name: ix_course_source_chunks_course_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_course_source_chunks_course_index ON public.course_source_chunks USING btree (course_id, chunk_index);


--
-- Name: ix_courses_owner_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_courses_owner_user_id ON public.courses USING btree (owner_user_id);


--
-- Name: ix_courses_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_courses_status ON public.courses USING btree (status);


--
-- Name: ix_exercise_hint_cache_exercise_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_hint_cache_exercise_item_id ON public.exercise_hint_cache USING btree (exercise_item_id);


--
-- Name: ix_exercise_items_chapter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_items_chapter_id ON public.exercise_items USING btree (chapter_id);


--
-- Name: ix_exercise_items_item_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_items_item_type ON public.exercise_items USING btree (item_type);


--
-- Name: ix_exercise_items_knowledge_node_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_items_knowledge_node_id ON public.exercise_items USING btree (knowledge_node_id);


--
-- Name: ix_exercise_items_question_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_items_question_group_id ON public.exercise_items USING btree (question_group_id);


--
-- Name: ix_exercise_items_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_items_subject_id ON public.exercise_items USING btree (subject_id);


--
-- Name: ix_exercise_results_exercise_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_results_exercise_id ON public.exercise_results USING btree (exercise_id);


--
-- Name: ix_exercise_results_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_exercise_results_user_id ON public.exercise_results USING btree (user_id);


--
-- Name: ix_knowledge_nodes_chapter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_knowledge_nodes_chapter_id ON public.knowledge_nodes USING btree (chapter_id);


--
-- Name: ix_knowledge_nodes_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_knowledge_nodes_code ON public.knowledge_nodes USING btree (code);


--
-- Name: ix_knowledge_nodes_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_knowledge_nodes_subject_id ON public.knowledge_nodes USING btree (subject_id);


--
-- Name: ix_learning_path_clarification_message_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_learning_path_clarification_message_session_id ON public.learning_path_clarification_message USING btree (session_id);


--
-- Name: ix_learning_path_clarification_session_subject_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_learning_path_clarification_session_subject_key ON public.learning_path_clarification_session USING btree (subject_key);


--
-- Name: ix_learning_path_clarification_session_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_learning_path_clarification_session_user_id ON public.learning_path_clarification_session USING btree (user_id);


--
-- Name: ix_learning_path_generation_context_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_learning_path_generation_context_session_id ON public.learning_path_generation_context USING btree (session_id);


--
-- Name: ix_learning_path_preference_snapshot_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_learning_path_preference_snapshot_session_id ON public.learning_path_preference_snapshot USING btree (session_id);


--
-- Name: ix_learning_tasks_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_learning_tasks_user_id ON public.learning_tasks USING btree (user_id);


--
-- Name: ix_platform_notifications_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_platform_notifications_created_at ON public.platform_notifications USING btree (created_at);


--
-- Name: ix_platform_notifications_recipient_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_platform_notifications_recipient_id ON public.platform_notifications USING btree (recipient_id);


--
-- Name: ix_platform_notifications_recipient_read; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_platform_notifications_recipient_read ON public.platform_notifications USING btree (recipient_id, is_read);


--
-- Name: ix_question_groups_scope; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_groups_scope ON public.question_groups USING btree (source_type, source_scope_key);


--
-- Name: ix_question_groups_source; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_groups_source ON public.question_groups USING btree (source_type, source_task_id);


--
-- Name: ix_question_groups_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_groups_subject_id ON public.question_groups USING btree (subject_id);


--
-- Name: ix_question_groups_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_groups_user_id ON public.question_groups USING btree (user_id);


--
-- Name: ix_question_recommendations_exercise_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_recommendations_exercise_item_id ON public.question_recommendations USING btree (exercise_item_id);


--
-- Name: ix_question_recommendations_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_recommendations_user_id ON public.question_recommendations USING btree (user_id);


--
-- Name: ix_question_recommendations_user_score; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_question_recommendations_user_score ON public.question_recommendations USING btree (user_id, score);


--
-- Name: ix_subject_skill_map_is_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_subject_skill_map_is_active ON public.subject_skill_map USING btree (is_active);


--
-- Name: ix_subject_skill_map_subject_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_subject_skill_map_subject_key ON public.subject_skill_map USING btree (subject_key);


--
-- Name: ix_subjects_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_subjects_key ON public.subjects USING btree (key);


--
-- Name: ix_user_achievements_badge_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_achievements_badge_id ON public.user_achievements USING btree (badge_id);


--
-- Name: ix_user_achievements_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_achievements_user_id ON public.user_achievements USING btree (user_id);


--
-- Name: ix_user_behavior_memory_behavior_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_behavior_memory_behavior_type ON public.user_behavior_memory USING btree (behavior_type);


--
-- Name: ix_user_behavior_memory_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_behavior_memory_user_id ON public.user_behavior_memory USING btree (user_id);


--
-- Name: ix_user_context_memory_context_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_context_memory_context_type ON public.user_context_memory USING btree (context_type);


--
-- Name: ix_user_context_memory_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_context_memory_user_id ON public.user_context_memory USING btree (user_id);


--
-- Name: ix_user_exercise_progress_exercise_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_exercise_progress_exercise_item_id ON public.user_exercise_progress USING btree (exercise_item_id);


--
-- Name: ix_user_exercise_progress_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_exercise_progress_user_id ON public.user_exercise_progress USING btree (user_id);


--
-- Name: ix_user_exercise_progress_user_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_exercise_progress_user_status ON public.user_exercise_progress USING btree (user_id, status);


--
-- Name: ix_user_gamification_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_gamification_profiles_user_id ON public.user_gamification_profiles USING btree (user_id);


--
-- Name: ix_user_interaction_memory_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_interaction_memory_user_id ON public.user_interaction_memory USING btree (user_id);


--
-- Name: ix_user_learning_paths_is_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_learning_paths_is_active ON public.user_learning_paths USING btree (is_active);


--
-- Name: ix_user_learning_paths_subject_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_learning_paths_subject_key ON public.user_learning_paths USING btree (subject_key);


--
-- Name: ix_user_learning_paths_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_learning_paths_user_id ON public.user_learning_paths USING btree (user_id);


--
-- Name: ix_user_learning_pattern_pattern_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_learning_pattern_pattern_type ON public.user_learning_pattern USING btree (pattern_type);


--
-- Name: ix_user_learning_pattern_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_learning_pattern_user_id ON public.user_learning_pattern USING btree (user_id);


--
-- Name: ix_user_llm_configs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_llm_configs_user_id ON public.user_llm_configs USING btree (user_id);


--
-- Name: ix_user_node_masteries_knowledge_node_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_node_masteries_knowledge_node_id ON public.user_node_masteries USING btree (knowledge_node_id);


--
-- Name: ix_user_node_masteries_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_node_masteries_user_id ON public.user_node_masteries USING btree (user_id);


--
-- Name: ix_user_node_states_node_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_node_states_node_code ON public.user_node_states USING btree (node_code);


--
-- Name: ix_user_node_states_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_node_states_user_id ON public.user_node_states USING btree (user_id);


--
-- Name: ix_user_practice_streaks_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_practice_streaks_subject_id ON public.user_practice_streaks USING btree (subject_id);


--
-- Name: ix_user_practice_streaks_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_practice_streaks_user_id ON public.user_practice_streaks USING btree (user_id);


--
-- Name: ix_user_preference_memory_preference_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_preference_memory_preference_key ON public.user_preference_memory USING btree (preference_key);


--
-- Name: ix_user_preference_memory_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_preference_memory_user_id ON public.user_preference_memory USING btree (user_id);


--
-- Name: ix_user_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_profiles_user_id ON public.user_profiles USING btree (user_id);


--
-- Name: ix_user_question_group_stats_question_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_question_group_stats_question_group_id ON public.user_question_group_stats USING btree (question_group_id);


--
-- Name: ix_user_question_group_stats_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_question_group_stats_user_id ON public.user_question_group_stats USING btree (user_id);


--
-- Name: ix_user_skill_tree_snapshot_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_skill_tree_snapshot_user_id ON public.user_skill_tree_snapshot USING btree (user_id);


--
-- Name: ix_user_subject_profiles_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_subject_profiles_subject_id ON public.user_subject_profiles USING btree (subject_id);


--
-- Name: ix_user_subject_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_subject_profiles_user_id ON public.user_subject_profiles USING btree (user_id);


--
-- Name: ix_user_subject_skill_expansion_node_parent_node_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_subject_skill_expansion_node_parent_node_id ON public.user_subject_skill_expansion_node USING btree (parent_node_id);


--
-- Name: ix_user_subject_skill_expansion_node_subject_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_subject_skill_expansion_node_subject_key ON public.user_subject_skill_expansion_node USING btree (subject_key);


--
-- Name: ix_user_subject_skill_expansion_node_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_subject_skill_expansion_node_user_id ON public.user_subject_skill_expansion_node USING btree (user_id);


--
-- Name: ix_user_wrong_questions_exercise_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_wrong_questions_exercise_item_id ON public.user_wrong_questions USING btree (exercise_item_id);


--
-- Name: ix_user_wrong_questions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_user_wrong_questions_user_id ON public.user_wrong_questions USING btree (user_id);


--
-- Name: ix_users_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_users_email ON public.users USING btree (email);


--
-- Name: ix_users_phone; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_users_phone ON public.users USING btree (phone);


--
-- Name: ix_weaknesses_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_weaknesses_user_id ON public.weaknesses USING btree (user_id);


--
-- Name: uq_course_review_user_exercise; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_course_review_user_exercise ON public.course_review_items USING btree (user_id, exercise_id);


--
-- Name: attempts attempts_exercise_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_exercise_item_id_fkey FOREIGN KEY (exercise_item_id) REFERENCES public.exercise_items(id) ON DELETE CASCADE;


--
-- Name: attempts attempts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: chapters chapters_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chapters
    ADD CONSTRAINT chapters_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(id) ON DELETE CASCADE;


--
-- Name: class_join_applications class_join_applications_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.class_join_applications
    ADD CONSTRAINT class_join_applications_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: class_join_applications class_join_applications_student_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.class_join_applications
    ADD CONSTRAINT class_join_applications_student_user_id_fkey FOREIGN KEY (student_user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: community_comment_likes community_comment_likes_comment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comment_likes
    ADD CONSTRAINT community_comment_likes_comment_id_fkey FOREIGN KEY (comment_id) REFERENCES public.community_comments(id) ON DELETE CASCADE;


--
-- Name: community_comments community_comments_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comments
    ADD CONSTRAINT community_comments_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.community_comments(id) ON DELETE CASCADE;


--
-- Name: community_comments community_comments_post_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comments
    ADD CONSTRAINT community_comments_post_id_fkey FOREIGN KEY (post_id) REFERENCES public.community_posts(id) ON DELETE CASCADE;


--
-- Name: community_notifications community_notifications_comment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_notifications
    ADD CONSTRAINT community_notifications_comment_id_fkey FOREIGN KEY (comment_id) REFERENCES public.community_comments(id) ON DELETE CASCADE;


--
-- Name: community_notifications community_notifications_post_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_notifications
    ADD CONSTRAINT community_notifications_post_id_fkey FOREIGN KEY (post_id) REFERENCES public.community_posts(id) ON DELETE CASCADE;


--
-- Name: community_post_likes community_post_likes_post_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_post_likes
    ADD CONSTRAINT community_post_likes_post_id_fkey FOREIGN KEY (post_id) REFERENCES public.community_posts(id) ON DELETE CASCADE;


--
-- Name: conversation_messages conversation_messages_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_messages
    ADD CONSTRAINT conversation_messages_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.conversation_sessions(id);


--
-- Name: course_attempts course_attempts_chapter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_attempts
    ADD CONSTRAINT course_attempts_chapter_id_fkey FOREIGN KEY (chapter_id) REFERENCES public.course_chapters(id) ON DELETE CASCADE;


--
-- Name: course_attempts course_attempts_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_attempts
    ADD CONSTRAINT course_attempts_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- Name: course_attempts course_attempts_exercise_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_attempts
    ADD CONSTRAINT course_attempts_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.course_exercises(id) ON DELETE CASCADE;


--
-- Name: course_attempts course_attempts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_attempts
    ADD CONSTRAINT course_attempts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: course_chapters course_chapters_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_chapters
    ADD CONSTRAINT course_chapters_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- Name: course_exercises course_exercises_chapter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_exercises
    ADD CONSTRAINT course_exercises_chapter_id_fkey FOREIGN KEY (chapter_id) REFERENCES public.course_chapters(id) ON DELETE CASCADE;


--
-- Name: course_exercises course_exercises_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_exercises
    ADD CONSTRAINT course_exercises_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- Name: course_review_items course_review_items_chapter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_review_items
    ADD CONSTRAINT course_review_items_chapter_id_fkey FOREIGN KEY (chapter_id) REFERENCES public.course_chapters(id) ON DELETE CASCADE;


--
-- Name: course_review_items course_review_items_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_review_items
    ADD CONSTRAINT course_review_items_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- Name: course_review_items course_review_items_exercise_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_review_items
    ADD CONSTRAINT course_review_items_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.course_exercises(id) ON DELETE CASCADE;


--
-- Name: course_review_items course_review_items_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_review_items
    ADD CONSTRAINT course_review_items_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: course_source_chunks course_source_chunks_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_source_chunks
    ADD CONSTRAINT course_source_chunks_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- Name: courses courses_owner_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: exercise_hint_cache exercise_hint_cache_exercise_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_hint_cache
    ADD CONSTRAINT exercise_hint_cache_exercise_item_id_fkey FOREIGN KEY (exercise_item_id) REFERENCES public.exercise_items(id) ON DELETE CASCADE;


--
-- Name: exercise_items exercise_items_chapter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_items
    ADD CONSTRAINT exercise_items_chapter_id_fkey FOREIGN KEY (chapter_id) REFERENCES public.chapters(id) ON DELETE SET NULL;


--
-- Name: exercise_items exercise_items_knowledge_node_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_items
    ADD CONSTRAINT exercise_items_knowledge_node_id_fkey FOREIGN KEY (knowledge_node_id) REFERENCES public.knowledge_nodes(id) ON DELETE SET NULL;


--
-- Name: exercise_items exercise_items_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_items
    ADD CONSTRAINT exercise_items_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(id) ON DELETE CASCADE;


--
-- Name: class_join_applications fk_class_join_target_teacher; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.class_join_applications
    ADD CONSTRAINT fk_class_join_target_teacher FOREIGN KEY (target_teacher_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: exercise_items fk_exercise_items_question_group_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_items
    ADD CONSTRAINT fk_exercise_items_question_group_id FOREIGN KEY (question_group_id) REFERENCES public.question_groups(id) ON DELETE SET NULL;


--
-- Name: knowledge_nodes fk_knowledge_nodes_chapter_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.knowledge_nodes
    ADD CONSTRAINT fk_knowledge_nodes_chapter_id FOREIGN KEY (chapter_id) REFERENCES public.chapters(id) ON DELETE SET NULL;


--
-- Name: knowledge_nodes fk_knowledge_nodes_subject_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.knowledge_nodes
    ADD CONSTRAINT fk_knowledge_nodes_subject_id FOREIGN KEY (subject_id) REFERENCES public.subjects(id) ON DELETE CASCADE;


--
-- Name: learning_path_clarification_message learning_path_clarification_message_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_clarification_message
    ADD CONSTRAINT learning_path_clarification_message_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.learning_path_clarification_session(id) ON DELETE CASCADE;


--
-- Name: learning_path_generation_context learning_path_generation_context_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_generation_context
    ADD CONSTRAINT learning_path_generation_context_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.learning_path_clarification_session(id) ON DELETE CASCADE;


--
-- Name: learning_path_preference_snapshot learning_path_preference_snapshot_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.learning_path_preference_snapshot
    ADD CONSTRAINT learning_path_preference_snapshot_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.learning_path_clarification_session(id) ON DELETE CASCADE;


--
-- Name: question_groups question_groups_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_groups
    ADD CONSTRAINT question_groups_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(id) ON DELETE SET NULL;


--
-- Name: question_groups question_groups_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_groups
    ADD CONSTRAINT question_groups_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: question_recommendations question_recommendations_exercise_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_recommendations
    ADD CONSTRAINT question_recommendations_exercise_item_id_fkey FOREIGN KEY (exercise_item_id) REFERENCES public.exercise_items(id) ON DELETE CASCADE;


--
-- Name: question_recommendations question_recommendations_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_recommendations
    ADD CONSTRAINT question_recommendations_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_achievements user_achievements_badge_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_achievements
    ADD CONSTRAINT user_achievements_badge_id_fkey FOREIGN KEY (badge_id) REFERENCES public.achievement_badges(id) ON DELETE CASCADE;


--
-- Name: user_achievements user_achievements_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_achievements
    ADD CONSTRAINT user_achievements_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_exercise_progress user_exercise_progress_exercise_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_exercise_progress
    ADD CONSTRAINT user_exercise_progress_exercise_item_id_fkey FOREIGN KEY (exercise_item_id) REFERENCES public.exercise_items(id) ON DELETE CASCADE;


--
-- Name: user_exercise_progress user_exercise_progress_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_exercise_progress
    ADD CONSTRAINT user_exercise_progress_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_gamification_profiles user_gamification_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_gamification_profiles
    ADD CONSTRAINT user_gamification_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_node_masteries user_node_masteries_knowledge_node_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_node_masteries
    ADD CONSTRAINT user_node_masteries_knowledge_node_id_fkey FOREIGN KEY (knowledge_node_id) REFERENCES public.knowledge_nodes(id) ON DELETE CASCADE;


--
-- Name: user_node_masteries user_node_masteries_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_node_masteries
    ADD CONSTRAINT user_node_masteries_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_practice_streaks user_practice_streaks_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_practice_streaks
    ADD CONSTRAINT user_practice_streaks_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(id) ON DELETE SET NULL;


--
-- Name: user_practice_streaks user_practice_streaks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_practice_streaks
    ADD CONSTRAINT user_practice_streaks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_question_group_stats user_question_group_stats_question_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_question_group_stats
    ADD CONSTRAINT user_question_group_stats_question_group_id_fkey FOREIGN KEY (question_group_id) REFERENCES public.question_groups(id) ON DELETE CASCADE;


--
-- Name: user_question_group_stats user_question_group_stats_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_question_group_stats
    ADD CONSTRAINT user_question_group_stats_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_subject_profiles user_subject_profiles_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subject_profiles
    ADD CONSTRAINT user_subject_profiles_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(id) ON DELETE CASCADE;


--
-- Name: user_subject_profiles user_subject_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_subject_profiles
    ADD CONSTRAINT user_subject_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_wrong_questions user_wrong_questions_exercise_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_wrong_questions
    ADD CONSTRAINT user_wrong_questions_exercise_item_id_fkey FOREIGN KEY (exercise_item_id) REFERENCES public.exercise_items(id) ON DELETE CASCADE;


--
-- Name: user_wrong_questions user_wrong_questions_last_attempt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_wrong_questions
    ADD CONSTRAINT user_wrong_questions_last_attempt_id_fkey FOREIGN KEY (last_attempt_id) REFERENCES public.attempts(id) ON DELETE SET NULL;


--
-- Name: user_wrong_questions user_wrong_questions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_wrong_questions
    ADD CONSTRAINT user_wrong_questions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict ntl0EcfvHu2B4cJ5xoDJhH88OnOGPEL8Tyee3bzpTyV2WyKg9WVnzO5VQHuLf0b


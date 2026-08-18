<div align="center">

<img src="docs/images/logo.png" alt="StuAI Logo" width="120" />

# StuAI

**AI-powered classroom teaching and learning platform**

_Interactive courses, lessons, exercises, and learning analytics_

[简体中文](./README.md) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![GitHub Stars](https://img.shields.io/github/stars/boojacky/StuAI?style=social)](https://github.com/boojacky/StuAI/stargazers)
[![GitHub Issues](https://img.shields.io/github/issues/boojacky/StuAI)](https://github.com/boojacky/StuAI/issues)
[![GitHub Pull Requests](https://img.shields.io/github/issues-pr/boojacky/StuAI)](https://github.com/boojacky/StuAI/pulls)

[![Python 3.10+](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)](#)
[![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)](#)
[![React 18](https://img.shields.io/badge/React-18-61DAFB?logo=react&logoColor=white)](#)
[![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white)](#)
[![Vue 3](https://img.shields.io/badge/Vue-3-4FC08D?logo=vuedotjs&logoColor=white)](#)
[![uv](https://img.shields.io/badge/uv-Native_Run-0f235a?logo=python&logoColor=white)](#)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)](#)

</div>

---

<div align="center">

> 🎓 A platform for **classroom courses**, **interactive lessons**, **practice**, and **learning analytics**
>
> Includes a standalone **admin dashboard** for user, course, and system management.

</div>

<div align="center">

[![Deployment Guide](https://img.shields.io/badge/📖_Deployment_Guide-Read_docs-0f235a?style=for-the-badge&logoColor=white)](docs/deployment_guide.md)
[![GitHub](https://img.shields.io/badge/⭐_Source-boojacky%2FStuAI-24292f?style=for-the-badge&logo=github&logoColor=white)](https://github.com/boojacky/StuAI)

</div>

> **Note**: The demo server (`8.148.82.93`) still runs the legacy A-track build. Follow the [redeploy-from-GitHub guide](docs/deployment_guide.md#从-github-重新部署替换旧版-atrack) to update it. Legacy screenshots have been removed from the README until the demo is refreshed.

---

## 📑 Table of Contents

- [✨ Key Features](#-key-features)
- [🚀 Quick Start](#-quick-start-native-local-run)
- [🛠️ Tech Stack](#️-tech-stack)
- [📸 Screenshots](#-screenshots)
- [🎓 User Guide](#-user-guide)
- [⚙️ AI Configuration](#️-ai-configuration)
- [📂 Project Structure](#-project-structure)
- [📚 API Overview](#-api-overview)
- [🔧 Development Guide](#-development-guide)
- [🤝 Contributing](#-contributing)
- [📄 License](#-license)

---

## ✨ Key Features

<table>
<tr>
<td width="50%">

### 🎯 Adaptive Assessment
Quick quizzes generate ability profiles, pinpointing knowledge gaps to create a personalized starting point.

</td>
<td width="50%">

### 🤖 Socratic AI Tutor
Guided teaching over direct answers — combines user memory streams for personalized hints and deep tutoring.

</td>
</tr>
<tr>
<td width="50%">

### 🗺️ Dynamic Knowledge Graph
Interactive visualization of knowledge trees and prerequisite dependencies, clearly mapping subject structures.

</td>
<td width="50%">

### 🧠 User Memory System
Tracks behavior, preferences, and learning patterns across sessions — your AI gets smarter with every interaction.

</td>
</tr>
<tr>
<td width="50%">

### 💻 Interactive Practice Environment
Code display + frontend lightweight execution / backend sandbox execution + diverse question types.

</td>
<td width="50%">

### 📖 Concept Learning Workbench
Streaming content generation with embedded AI Q&A and SVG illustrations for immersive learning.

</td>
</tr>
<tr>
<td width="50%">

### 🛤️ AI Learning Path Planner
AI generates multi-stage personalized study plans with daily tasks — never feel lost again.

</td>
<td width="50%">

### 📊 Ability Radar Chart
Multi-dimensional visualization of learning progress and achievements across all subjects.

</td>
</tr>
</table>

<details>
<summary><b>🔽 More Features</b></summary>

| Module | Description |
|--------|-------------|
| 📚 **Multi-Subject Learning** | Systematic learning paths for core STEM courses |
| 📝 **Smart Question Bank** | AI-generated questions, auto-arranged by difficulty |
| 🏆 **Achievement Tree** | Chapter-level progress visualization and unlocks |
| 💬 **Learning Community** | Posts, likes, comments, and notifications |
| 📐 **Math Lab** | Interactive formula calculator + JSXGraph plotting |
| 🃏 **Flashcard System** | Spaced repetition algorithm-based memory tool |
| 🎲 **GPT-Vis Playground** | Smart chart rendering with @antv/gpt-vis |
| 🧊 **3D Canvas** | Three.js interactive 3D learning scenes |
| 🏢 **Admin Panel** | Standalone Vue 3 management dashboard |

</details>

---

## 🚀 Quick Start (Native Local Run)

> **Prerequisite**: Python 3.10+ ([uv](https://docs.astral.sh/uv/) recommended), Node.js 18+, PostgreSQL 17 (local, default `127.0.0.1:15432`).

### 1️⃣ Clone

```bash
git clone https://github.com/boojacky/StuAI.git
cd StuAI
```

### 2️⃣ Prepare the Database

Start a local PostgreSQL. The backend connects to `127.0.0.1:15432` by default (user `ai_learning`, database `learning_platform`), configured in `backend/config.toml` under `[database].url`. Edit it or set `DATABASE_URL` to change the connection.

### 3️⃣ Start the Backend

```bash
cd backend
uv sync               # first-time dependency install
uv run python run.py  # FastAPI on 127.0.0.1:8010 (hot reload)
```

### 4️⃣ Start the Frontend (new terminal)

```bash
cd frontend
npm install           # first time
npm run dev           # Vite at http://localhost:5173
```

### 5️⃣ Start the Admin Panel (new terminal)

```bash
cd admin
npm install           # first time
npm run dev           # Vite at http://localhost:5174/admin/
```

### 🎉 Open Your Browser

| URL | Description |
|-----|-------------|
| `http://localhost:5173` | 🌐 Frontend App |
| `http://localhost:5174/admin/` | 🏢 Admin Panel |
| `http://localhost:8010/docs` | 📖 API Docs (Swagger) |

> 💡 **Tips**:
> - **AI features**: configure the LLM in `backend/config.toml` (or `DEEPSEEK_API_KEY` in the root `.env`).
> - **Math visualizations**: mathviz is served automatically by the frontend Vite dev server (built into `frontend/vite.config.ts`).
> - **LLM call metrics**: `http://127.0.0.1:8010/api/llm-metrics` (in-process, reset on restart).

---

## 🛠️ Tech Stack

<table>
<tr>
<td align="center" width="33%">

### Backend

[![Python](https://img.shields.io/badge/Python-3.10+-3776AB?style=for-the-badge&logo=python&logoColor=white)](#)
[![FastAPI](https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white)](#)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](#)
[![Redis](https://img.shields.io/badge/Redis-DC382D?style=for-the-badge&logo=redis&logoColor=white)](#)
[![LangChain](https://img.shields.io/badge/LangChain-1C3C3C?style=for-the-badge&logo=langchain&logoColor=white)](#)

</td>
<td align="center" width="33%">

### Frontend

[![React](https://img.shields.io/badge/React_18-61DAFB?style=for-the-badge&logo=react&logoColor=black)](#)
[![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white)](#)
[![Vite](https://img.shields.io/badge/Vite_5-646CFF?style=for-the-badge&logo=vite&logoColor=white)](#)
[![TailwindCSS](https://img.shields.io/badge/Tailwind-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white)](#)
[![Three.js](https://img.shields.io/badge/Three.js-000000?style=for-the-badge&logo=threedotjs&logoColor=white)](#)

</td>
<td align="center" width="33%">

### Admin Panel

[![Vue 3](https://img.shields.io/badge/Vue_3-4FC08D?style=for-the-badge&logo=vuedotjs&logoColor=white)](#)
[![Element Plus](https://img.shields.io/badge/Element_Plus-409EFF?style=for-the-badge&logo=element&logoColor=white)](#)
[![ECharts](https://img.shields.io/badge/ECharts-AA344D?style=for-the-badge&logo=apacheecharts&logoColor=white)](#)

</td>
</tr>
</table>

<div align="center">

[![uv](https://img.shields.io/badge/Native_Run-uv_+_npm-0f235a?style=for-the-badge&logo=python&logoColor=white)](#)

</div>

---

## 📸 Screenshots

| Module | Description |
|--------|-------------|
| **Dashboard** | Daily learning rhythm, course progress, and quick links |
| **Class Courses** | Teachers publish courses; students learn by class and chapter |
| **Interactive Classroom** | Slides, quizzes, simulations, and ZIP import/export |
| **Question Bank** | AI-composed practice filtered by topic and difficulty |
| **Community** | Q&A, teacher replies, and role-based badges |
| **Analytics** | Student stats and teacher class insights |
| **Admin Panel** | User, course, and system configuration |

> 💡 **Tip**: Run natively per the Quick Start above (`cd backend && uv run python run.py` + `cd frontend && npm run dev`). For the public demo, redeploy the server using the [deployment guide](docs/deployment_guide.md) first.

---

## 🎓 User Guide

```
Sign Up → Choose Subject → Complete Assessment → Get Personalized Plan → Start Learning
```

<details>
<summary><b>📋 Feature Navigation</b></summary>

| Module | Route | Description |
|--------|-------|-------------|
| **Dashboard** | `/app/dashboard` | Learning rhythm, course progress, quick links |
| **Class Courses** | `/app/interactive-learning` | Course list, chapters, and interactive classroom |
| **Question Bank** | `/app/question-bank` | AI-composed practice by topic/difficulty |
| **Community** | `/app/community` | Q&A and teacher replies |
| **Statistics** | `/app/stats` | Student learning analytics |
| **Class Insights** | `/app/class-insights` | Teacher class overview |
| **Profile** | `/app/profile` | Account and preferences |
| **Admin Panel** | `/admin/` | User/course/community management |

</details>

---

## ⚙️ AI Configuration

Edit `backend/config.toml`:

```toml
[llm.system]
api_key = "sk-your-api-key-here"
base_url = "https://api.deepseek.com/v1"
model = "deepseek-chat"
enabled = true
```

Or configure via Web UI at `http://localhost:8010/config`.

---

## 📂 Project Structure

```
StuAI/
├── backend/          # FastAPI backend (Python 3.10+)
│   └── app/core/     # incl. platform_guide.py, llm_observability.py
├── frontend/         # React 18 + TypeScript frontend
│   └── vite.config.ts # serves mathviz static build in dev
├── admin/            # Vue 3 admin dashboard
├── mathviz-master/   # math visualization static build
├── nginx/            # Nginx configuration (server deploy)
├── docs/             # Documentation
└── README.md
```

---

## 📚 API Overview

| Prefix | Function | Description |
|--------|----------|-------------|
| `/api/auth` | 🔐 Auth | Register, login, JWT |
| `/api/subjects` | 📘 Subjects | List, chapters, switching |
| `/api/courses` | 📚 Class Courses | Course publishing, chapter learning |
| `/api/interactive-classroom` | 🎬 Interactive Classroom | Slides, quizzes, simulations |
| `/api/assessment` | 🎯 Assessment | Adaptive quiz generation |
| `/api/practice` | 📝 Practice | Multi-type exercises |
| `/api/question-bank` | 📝 Question Bank | AI question generation |
| `/api/concept-learning` | 📖 Concepts | Streaming content |
| `/api/ai-learning-path` | 🛤️ AI Path | Personalized plans |
| `/api/ai-tutor` | 🤖 AI Tutor | Socratic dialogue |
| `/api/community` | 💬 Community | Posts, comments, likes |
| `/api/reporting` | 📈 Reports | Progress analytics |
| `/api/teacher` | 👩‍🏫 Teacher | Class insights, analytics |
| `/api/user-memory` | 🧠 User Memory | Behavior tracking & preferences |
| `/api/llm-metrics` | 📊 LLM Metrics | Model / token / latency stats |

> Full API docs: `http://localhost:8010/docs`

---

## 🔧 Development Guide

```bash
# Backend tests
cd backend && uv run pytest

# Frontend tests
cd frontend && npm run test:run

# Code formatting
cd backend && uv run black . && uv run isort .
cd frontend && npm run lint
```

---

## 🤝 Contributing

Contributions welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for details.

[![Contributors](https://contrib.rocks/image?repo=boojacky/StuAI)](https://github.com/boojacky/StuAI/graphs/contributors)

---

## ⭐ Star History

If you find this project helpful, please give it a ⭐!

[![Star History Chart](https://api.star-history.com/svg?repos=boojacky/StuAI&type=Date)](https://star-history.com/#boojacky/StuAI&Date)

---

## 📄 License

This project is licensed under the [MIT License](LICENSE).

<div align="center">

**[⬆ Back to Top](#stuai)**

Made with ❤️ by [StuAI](https://github.com/boojacky/StuAI)

</div>

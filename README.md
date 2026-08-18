<div align="center">

<img src="docs/images/logo.png" alt="StuAI Logo" width="120" />

# StuAI

**AI 驱动的班级教学与学习平台**

_面向教材精讲、互动课堂、题库练习与学情分析_

[English](./README.en.md) · [变更日志](CHANGELOG.md) · [贡献指南](CONTRIBUTING.md)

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

> 🎓 面向 **班级课程**、**互动课堂**、**题库练习**与**学情分析**的教学平台
>
> 配备独立的 **管理后台**，用于用户管理、课程管理与系统配置。

</div>

<div align="center">

[![部署指南](https://img.shields.io/badge/📖_服务器部署指南-查看文档-0f235a?style=for-the-badge&logoColor=white)](docs/deployment_guide.md)
[![GitHub](https://img.shields.io/badge/⭐_源码仓库-boojacky%2FStuAI-24292f?style=for-the-badge&logo=github&logoColor=white)](https://github.com/boojacky/StuAI)

</div>

> **说明**：演示服务器（`8.148.82.93`）仍为旧版 A-track，需按 [部署指南 · 从 GitHub 重新部署](docs/deployment_guide.md#从-github-重新部署替换旧版-atrack) 更新后才会显示 StuAI 界面。README 中的历史截图也已移除，待演示站更新后补充新截图。

---

## 📑 目录

- [✨ 核心特性](#-核心特性)
- [🚀 快速开始](#-快速开始本地原生运行)
- [🛠️ 技术栈](#️-技术栈)
- [📸 功能展示](#-功能展示)
- [🎓 使用流程](#-使用流程)
- [⚙️ AI 功能配置](#️-ai-功能配置)
- [📂 项目结构](#-项目结构)
- [📚 API 端点概览](#-api-端点概览)
- [🔧 开发指南](#-开发指南)
- [🛠️ 常见问题](#️-常见问题)
- [🤝 贡献](#-贡献)
- [📄 License](#-license)

---

## ✨ 核心特性

<table>
<tr>
<td width="50%">

### 🎯 智能水平评估
快速测验生成能力画像，精准定位知识薄弱点，为每位学生量身打造学习起点。

</td>
<td width="50%">

### 🤖 苏格拉底 AI 导师
引导式教学而非直接给答案，结合用户记忆流提供个性化提示与深度辅导。

</td>
</tr>
<tr>
<td width="50%">

### 🗺️ 动态知识图谱
基于学科特性构建可视化知识树与前置依赖，清晰呈现知识脉络。

</td>
<td width="50%">

### 🧠 用户记忆系统
跨学习周期追踪行为、偏好与学习模式，AI 越用越懂你。

</td>
</tr>
<tr>
<td width="50%">

### 💻 交互式练习环境
工程学科代码展示 + 前端轻量执行 / 后端独立沙箱执行 + 多样化题型练习。

</td>
<td width="50%">

### 📖 概念学习工作台
流式生成学习内容，内嵌 AI 提问与 SVG 配图，沉浸式学习体验。

</td>
</tr>
<tr>
<td width="50%">

### 🛤️ AI 学习路线规划
AI 生成多阶段个性化学习计划与每日任务，让学习不再迷茫。

</td>
<td width="50%">

### 📊 能力雷达图
多维度可视化展示学习进度与成就，直观了解自身实力分布。

</td>
</tr>
</table>

<details>
<summary><b>🔽 更多特性</b></summary>

| 模块 | 说明 |
|------|------|
| 📚 **多学科沉浸式学习** | 涵盖文理科核心课程的系统化学习路径 |
| 📝 **智能题库** | AI 生成题目，按难度/知识点自动编排 |
| 🏆 **成就树系统** | 章节级进度可视化与成就解锁 |
| 💬 **学习社区** | 帖子分享、点赞、评论与互动通知 |
| 🔔 **游戏化通知** | 完成任务时的成就庆祝与激励反馈 |
| 🎛️ **Prompt Lab** | 开发环境的 Prompt 编辑、版本管理与调试工具 |
| 📐 **数学实验室** | 交互式数学公式计算、JSXGraph 函数图形绘制 |
| 🃏 **闪卡记忆系统** | 基于间隔重复算法的闪卡学习工具 |
| 🎲 **GPT-Vis 可视化** | 基于 @antv/gpt-vis 的智能图表渲染 Playground |
| 🧊 **3D 可视化画布** | 基于 Three.js 的 3D 交互式学习场景 |
| 📱 **互动式课程学习** | 结构化课程体系，含章节详情沉浸式学习 |
| 🏢 **管理后台** | 独立 Vue 3 管理面板，用户/学科/社区管理与数据分析 |

</details>

---

## 🚀 快速开始（本地原生运行）

> **前提**：Python 3.10+（建议用 [uv](https://docs.astral.sh/uv/) 管理依赖）、Node.js 18+、PostgreSQL 17（本地运行，默认连接 `127.0.0.1:15432`）。

### 1️⃣ 克隆项目

```bash
git clone https://github.com/boojacky/StuAI.git
cd StuAI
```

### 2️⃣ 准备数据库

启动本地 PostgreSQL。后端默认通过 `backend/config.toml` 的 `[database].url` 连接 `127.0.0.1:15432`（账号 `ai_learning` / 库 `learning_platform`）。如需改连接，编辑该文件或设置环境变量 `DATABASE_URL`。

### 3️⃣ 启动后端

```bash
cd backend
uv sync               # 首次安装依赖
uv run python run.py  # 启动 FastAPI，监听 127.0.0.1:8010（热重载）
```

### 4️⃣ 启动前端（新终端）

```bash
cd frontend
npm install           # 首次
npm run dev           # Vite，http://localhost:5173
```

### 5️⃣ 启动管理后台（新终端）

```bash
cd admin
npm install           # 首次
npm run dev           # Vite，http://localhost:5174/admin/
```

### 🎉 打开浏览器

| 地址 | 说明 |
|------|------|
| `http://localhost:5173` | 🌐 前端应用 |
| `http://localhost:5174/admin/` | 🏢 管理后台 |
| `http://localhost:8010/docs` | 📖 API 文档 (Swagger) |

> 💡 **提示**：
> - **AI 功能**：编辑 `backend/config.toml`（或根目录 `.env` 的 `DEEPSEEK_API_KEY`）配置 LLM。
> - **可视化实验**：mathviz 已由前端 Vite 自动托管（`frontend/vite.config.ts` 内置插件），无需额外配置。
> - **LLM 调用指标**：`http://127.0.0.1:8010/api/llm-metrics`（进程内统计，重启清空）。

---

## 🛠️ 技术栈

<table>
<tr>
<td align="center" width="33%">

### 后端

[![Python](https://img.shields.io/badge/Python-3.10+-3776AB?style=for-the-badge&logo=python&logoColor=white)](#)
[![FastAPI](https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white)](#)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](#)
[![Redis](https://img.shields.io/badge/Redis-DC382D?style=for-the-badge&logo=redis&logoColor=white)](#)
[![LangChain](https://img.shields.io/badge/LangChain-1C3C3C?style=for-the-badge&logo=langchain&logoColor=white)](#)

</td>
<td align="center" width="33%">

### 前端

[![React](https://img.shields.io/badge/React_18-61DAFB?style=for-the-badge&logo=react&logoColor=black)](#)
[![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white)](#)
[![Vite](https://img.shields.io/badge/Vite_5-646CFF?style=for-the-badge&logo=vite&logoColor=white)](#)
[![TailwindCSS](https://img.shields.io/badge/Tailwind-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white)](#)
[![Three.js](https://img.shields.io/badge/Three.js-000000?style=for-the-badge&logo=threedotjs&logoColor=white)](#)

</td>
<td align="center" width="33%">

### 管理后台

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

## 📸 功能展示

| 模块 | 说明 |
|------|------|
| **学习主页** | 今日学习节奏、课程进度与快捷入口 |
| **班级课程** | 教师发布课程，学生按班级学习章节与互动课堂 |
| **互动课堂** | PPT 讲解、随堂测验、仿真实验与 ZIP 导入导出 |
| **智能题库** | AI 组题，按知识点与难度筛选练习 |
| **学习社区** | 问答讨论、教师答疑与社区称号 |
| **学情分析** | 学生学习统计与教师班级洞察 |
| **管理后台** | 用户、课程与系统配置管理 |

> 💡 **提示**：本地预览请按上文「快速开始」原生启动（`cd backend && uv run python run.py` + `cd frontend && npm run dev`）。公网演示需先按 [部署指南](docs/deployment_guide.md) 将服务器更新到 StuAI 版本。

---

## 🎓 使用流程

```
注册账号 → 选择学科 → 完成评估 → 获取个性化方案 → 开始学习
```

<details>
<summary><b>📋 详细功能导览</b></summary>

| 功能模块 | 入口 | 说明 |
|----------|------|------|
| **学习主页** | `/app/dashboard` | 学习节奏、课程进度与快捷入口 |
| **班级课程** | `/app/interactive-learning` | 课程列表、章节学习与互动课堂 |
| **智能题库** | `/app/question-bank` | AI 组题、按知识点/难度筛选 |
| **学习社区** | `/app/community` | 问答讨论与教师答疑 |
| **学情统计** | `/app/stats` | 学生学习数据分析 |
| **班级洞察** | `/app/class-insights` | 教师查看班级学情（教师账号） |
| **个人中心** | `/app/profile` | 账号信息与学习偏好 |
| **管理后台** | `/admin/` | 用户/课程/社区管理与系统配置 |

</details>

---

## ⚙️ AI 功能配置

### 方式一：配置文件（推荐）

编辑 `backend/config.toml`：

```toml
[llm.system]
api_key = "sk-your-api-key-here"
base_url = "https://api.deepseek.com/v1"
model = "deepseek-chat"
enabled = true
```

<details>
<summary><b>📋 常用 API 服务商</b></summary>

| 服务商 | base_url | model |
|--------|----------|-------|
| DeepSeek | `https://api.deepseek.com` | `deepseek-v4-flash` / `deepseek-v4-pro` |
| OpenAI | `https://api.openai.com/v1` | `gpt-3.5-turbo` |
| 通义千问 | `https://dashscope.aliyuncs.com/compatible-mode/v1` | `qwen-turbo` |

</details>

### 方式二：可视化配置

访问 `http://localhost:8010/config` 通过 Web 界面配置。

---

## 📂 项目结构

```
StuAI/
├── backend/                          # FastAPI 后端
│   ├── app/
│   │   ├── core/                     # 核心基础设施（含 platform_guide.py / llm_observability.py）
│   │   ├── models/                   # SQLAlchemy 数据模型
│   │   ├── schemas/                  # Pydantic 请求/响应模型
│   │   ├── routers/                  # API 路由
│   │   ├── services/                 # 业务逻辑层
│   │   ├── prompts/                  # Prompt 管理系统
│   │   ├── dependencies/             # FastAPI 依赖注入
│   │   └── main.py                   # 应用入口
│   ├── scripts/                      # 运维脚本
│   ├── tests/                        # 后端测试
│   ├── alembic/                      # 数据库迁移
│   ├── sandbox_worker/               # 独立代码沙箱服务
│   ├── run.py                        # 本地启动入口（含 Windows 事件循环兼容）
│   └── config.toml                   # 应用配置文件
├── frontend/                         # React + TypeScript 前端
│   ├── vite.config.ts                # Vite 配置（内置 mathviz 静态托管）
│   └── src/
│       ├── pages/                    # 页面组件
│       ├── components/               # 可复用组件
│       ├── stores/                   # Zustand 状态管理
│       └── lib/                      # 工具函数 & API 客户端（含 platformPage.ts）
├── admin/                            # Vue 3 管理后台面板
├── mathviz-master/                   # 数学可视化实验静态构建产物
├── nginx/                            # Nginx 配置（服务器部署用）
├── docs/                             # 项目文档
└── README.md                         # 本文件
```

---

## 📚 API 端点概览

| 前缀 | 功能 | 说明 |
|------|------|------|
| `/api/auth` | 🔐 用户认证 | 注册、登录、JWT Token |
| `/api/subjects` | 📘 学科管理 | 学科列表、章节、切换学科 |
| `/api/courses` | 📚 班级课程 | 课程发布、章节学习 |
| `/api/interactive-classroom` | 🎬 互动课堂 | PPT 讲解、随堂测验、仿真实验 |
| `/api/assessment` | 🎯 水平评估 | 自适应评估题生成与分析 |
| `/api/practice` | 📝 练习系统 | 多题型练习、代码执行 |
| `/api/question-bank` | 📝 智能题库 | AI 组题、批量生成 |
| `/api/concept-learning` | 📖 概念学习 | 流式内容生成、AI 提问 |
| `/api/ai-learning-path` | 🛤️ AI 学习路线 | 个性化学习计划 |
| `/api/ai-tutor` | 🤖 AI 导师 | 苏格拉底式对话 |
| `/api/community` | 💬 学习社区 | 帖子、评论、点赞 |
| `/api/reporting` | 📈 学习报告 | 进度统计与分析 |
| `/api/teacher` | 👩‍🏫 教师端 | 班级洞察、学情统计 |
| `/api/user-memory` | 🧠 用户记忆 | 行为追踪与偏好 |
| `/api/llm-metrics` | 📊 LLM 指标 | 模型 / token / 耗时调用统计 |

> 完整 API 文档：`http://localhost:8010/docs`

---

## 🔧 开发指南

```bash
# 后端测试
cd backend && uv run pytest

# 前端测试
cd frontend && npm run test:run

# 代码格式化
cd backend && uv run black . && uv run isort .
cd frontend && npm run lint
```

> 📋 代码审查清单见 `docs/code-review.md`；LLM 集成、AI 助手平台认知与可观测性见 `docs/llm-integration.md`。

---

## 🛠️ 常见问题

<details>
<summary><b>Q: 后端/前端端口被占用？</b></summary>

后端端口由 `backend/config.toml`（或 `.env` 的 `BACKEND_PORT`）控制，默认 `8010`；前端由 `npm run dev -- --port` 指定。改完重启对应进程即可。
</details>

<details>
<summary><b>Q: AI 导师不直接给答案？</b></summary>

这是设计特性 — 采用苏格拉底式教学法。如需直接答案，设置 `{ "request_direct_answer": true }`。
</details>

<details>
<summary><b>Q: 如何切换 LLM 模型？</b></summary>

修改 `backend/config.toml` 的 `model` 字段，或通过 `http://localhost:8010/config` 切换。
</details>

<details>
<summary><b>Q: 启动后端报错连不上数据库？</b></summary>

确认本地 PostgreSQL 已启动，且 `backend/config.toml` 的 `[database].url` 与实际端口/账号一致（默认 `127.0.0.1:15432`）。
</details>

---

## 🤝 贡献

欢迎贡献！请阅读 [CONTRIBUTING.md](CONTRIBUTING.md) 了解详情。

[![Contributors](https://contrib.rocks/image?repo=boojacky/StuAI)](https://github.com/boojacky/StuAI/graphs/contributors)

---

## ⭐ Star History

如果觉得项目有帮助，请给一个 ⭐ 支持！

[![Star History Chart](https://api.star-history.com/svg?repos=boojacky/StuAI&type=Date)](https://star-history.com/#boojacky/StuAI&Date)

---

## 📖 参考文档

[FastAPI](https://fastapi.tiangolo.com/) · [SQLAlchemy](https://docs.sqlalchemy.org/) · [React](https://react.dev/) · [Vite](https://vitejs.dev/) · [Tailwind CSS](https://tailwindcss.com/) · [Vue 3](https://vuejs.org/) · [Three.js](https://threejs.org/)

---

## 📄 License

本项目采用 [MIT 许可证](LICENSE) 开源。

<div align="center">

**[⬆ 回到顶部](#stuai)**

Made with ❤️ by [StuAI](https://github.com/boojacky/StuAI)

</div>

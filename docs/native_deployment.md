# StuAI 本地原生部署（无 Docker · 仅本机运行）

> 本文档介绍如何在**本机**（Windows / macOS / Linux）直接运行 StuAI，**不使用 Docker**，也不涉及任何服务器部署。
> 前提：项目代码已在本机，路径为 `D:\StuAI\StuAI`。无需 `git clone`，无需上传服务器。

---

## 📋 运行总览

本机原生运行需要启动 **三个进程 + 一个数据库**：

| 组件 | 技术栈 | 本机地址 | 启动命令 |
|------|--------|---------|---------|
| 后端 | FastAPI (Python) | `http://localhost:8010` | `uv run python run.py` |
| 前端 | React 18 + Vite | `http://localhost:5173` | `npm run dev` |
| 后台管理 | Vue 3 + Vite | `http://localhost:5174/admin/` | `npm run dev` |
| 数据库 | PostgreSQL | `127.0.0.1:15432` | 本机 PostgreSQL 服务 |

三者关系：

```mermaid
flowchart LR
    Browser[浏览器] --> FE[前端 Vite :5173]
    Browser --> Admin[后台管理 Vite :5174]
    FE -->|/api /uploads 代理| BE[后端 FastAPI :8010]
    BE --> PG[(PostgreSQL :15432)]
    FE -. /mathviz 静态托管 .-> MV[mathviz 静态产物]
```

---

## ✅ 本机环境要求

| 依赖 | 版本 | 说明 |
|------|------|------|
| Python | **3.10+**（推荐 3.11 / 3.12） | 后端运行时 |
| [uv](https://docs.astral.sh/uv/) | 最新版 | Python 依赖与虚拟环境管理（推荐） |
| Node.js | **20+**（推荐 22 LTS） | 前端 Vite 5 需 18+，后台 Vite 8 需 20.19+ |
| npm | 随 Node 自带 | 前端 / 后台依赖 |
| PostgreSQL | **17**（15+ 也可） | 数据存储 |

> **Node 建议 20+**：后台 `admin/` 使用 Vite 8（`vite@^8.0.4`），要求 Node 20.19+；前端 `frontend/` 用 Vite 5，Node 18 即可。统一装 Node 22 LTS 最省心。

### 安装 uv

```bash
# Windows (PowerShell)
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"

# macOS / Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
```

---

## 一、目录说明

以下命令均假设从项目根目录 `D:\StuAI\StuAI` 开始：

```
D:\StuAI\StuAI\
├── backend/          # FastAPI 后端（含 config.toml、alembic、pyproject.toml）
├── frontend/         # React 前端（vite.config.ts 内置 mathviz 托管 + /api 代理）
├── admin/            # Vue 3 管理后台（base=/admin/）
├── mathviz-master/   # 数学可视化实验静态构建产物
└── .env.example      # 环境变量模板
```

---

## 二、准备 PostgreSQL（本机）

### 2.1 安装并启动

- **Windows**：从 [postgresql.org](https://www.postgresql.org/download/windows/) 安装（或用已装的 PostgreSQL 服务）。
- **macOS**：`brew install postgresql@17 && brew services start postgresql@17`
- **Linux (Debian/Ubuntu)**：
  ```bash
  sudo apt-get install -y postgresql postgresql-contrib
  sudo systemctl enable --now postgresql
  ```

### 2.2 创建用户与数据库

用 `psql`（或 pgAdmin）创建后端连接所需的账号与库：

```sql
CREATE USER ai_learning WITH PASSWORD 'dev_password_change_in_prod';
CREATE DATABASE learning_platform OWNER ai_learning;
```

> 账号 / 库名 / 密码需与下文「配置」里的 `DATABASE_URL` 一致（默认 `ai_learning` / `learning_platform`）。

### 2.3 （可选）启用扩展

`backend/init-scripts/01-init-extensions.sql` 会启用 `vector` / `pg_trgm` / `btree_gin` 扩展。

> ⚠️ **当前代码没有任何模型使用 pgvector 的 `Vector` 类型**，Alembic 迁移也不会创建这些扩展，**普通本机运行可跳过本步**。仅当启用向量检索时才需要安装 pgvector 扩展包并执行该 SQL。

---

## 三、配置

### 3.1 配置优先级

```
环境变量 (.env)  >  backend/config.toml  >  代码默认值
```

- **根目录 `.env`** 或 **`backend/.env`**：环境变量，优先级最高。
- **`backend/config.toml`**：应用默认配置。
- 后端读取顺序：从 `backend/` 运行时先读 `backend/.env`，再回退根目录 `.env`。

### 3.2 创建 `.env`（推荐）

在项目根目录执行：

```bash
cp .env.example .env
```

然后编辑 `.env`，关键项：

```ini
# 数据库连接（Windows 用 127.0.0.1，不要用 localhost，避免 IPv6 解析问题）
DATABASE_URL=postgresql+asyncpg://ai_learning:dev_password_change_in_prod@127.0.0.1:15432/learning_platform

# 后端端口
BACKEND_PORT=8010

# 前端代理目标（frontend/vite.config.ts 使用）
VITE_BACKEND_TARGET=http://localhost:8010

# 安全密钥（本机开发可用默认值；production 环境必须改）
JWT_SECRET=dev-secret-change-in-production
ENCRYPTION_KEY=dev-encryption-key-32-chars-xx

# 代码沙箱：无 Docker，禁用
SANDBOX_ENABLED=false

# 系统 LLM（DeepSeek，AI 功能必需）
DEEPSEEK_API_KEY=sk-你的-key
```

### 3.3 或直接改 `backend/config.toml`

不改 `.env` 的话，直接编辑 `backend/config.toml`：

```toml
[database]
url = "postgresql+asyncpg://ai_learning:dev_password_change_in_prod@127.0.0.1:15432/learning_platform"

[llm.system]
api_key = "sk-你的-key"      # 建议留空，改在 .env 里配 DEEPSEEK_API_KEY
base_url = "https://api.deepseek.com/v1"
model = "deepseek-chat"
enabled = true

[app]
environment = "development"   # 本机开发用 development / local
```

---

## 四、启动后端

在项目根目录执行：

```bash
cd backend

# 1. 安装 Python 依赖（uv 按 uv.lock 建 .venv）
uv sync
#   不用 uv 时：
#   pip install -r requirements.txt

# 2. 初始化数据库结构（Alembic 迁移，必须执行）
uv run alembic upgrade head
#   不用 uv 时：
#   alembic upgrade head

# 3. 启动 FastAPI（监听 127.0.0.1:8010，热重载）
uv run python run.py
```

- `run.py` 自动读取 `.env` 的 `BACKEND_PORT`（默认 8010），并在 Windows 下应用 `asyncio` 兼容补丁。
- 无需热重载时可改用：`uv run uvicorn app.main:app --port 8010`

### 数据库迁移说明

- `alembic/env.py` 会读取 `config.toml` / `.env` 里的 `database_url`，并自动：
  1. 把 `postgresql+asyncpg://` 换成同步驱动 `postgresql+psycopg2://`（Windows 兼容）；
  2. 把 `localhost` 换成 `127.0.0.1`（强制 IPv4）。
- 因此**迁移与后端共用同一套连接配置**，无需单独改 `alembic.ini`。

### Redis（可选，可忽略）

`redis` 是可选组件：启动时尝试连接 `redis://localhost:6379/0`，连不上只打印 `[ERROR]` 并继续运行，**不阻断启动**。本机无需安装 Redis。

---

## 五、启动前端（新开终端）

```bash
cd frontend

npm install        # 首次
npm run dev        # Vite，http://localhost:5173
```

说明：

- `vite.config.ts` 已内置：
  - **`/api`、`/uploads` 反向代理** → `VITE_BACKEND_TARGET`（默认 `http://localhost:8010`）；
  - **`/mathviz` 静态托管** → 直接读 `mathviz-master/mathviz-master/client/dist`，无需额外配置。
- 前端会从**项目根目录**（`envDir: ".."`）读取 `.env` 里的 `BACKEND_PORT` / `VITE_BACKEND_TARGET`。

---

## 六、启动后台管理系统（新开终端）

```bash
cd admin

npm install        # 首次
npm run dev        # Vite，http://localhost:5174/admin/
```

> ⚠️ **注意**：当前后台管理面板 `admin/` 主要使用**本地 mock 数据**（`src/mock/mockData.js`），未配置到后端的 API 代理；「系统设置」页的前后端地址也是写死的 `localhost:8010` / `localhost:5173`。它是演示/占位形态，接入真实数据需另行配置 API 地址与代理。

---

## 🎉 验证

| 地址 | 说明 |
|------|------|
| `http://localhost:5173` | 🌐 前端应用 |
| `http://localhost:5174/admin/` | 🏢 管理后台 |
| `http://localhost:8010/docs` | 📖 API 文档 (Swagger) |
| `http://localhost:8010/health` | ❤️ 健康检查 |
| `http://localhost:8010/config` | ⚙️ 可视化配置中心 |
| `http://localhost:8010/api/llm-metrics` | 📊 LLM 调用指标（进程内，重启清空） |

验证后端健康：

```bash
curl http://127.0.0.1:8010/health
# 期望返回 {"status":"healthy", ...}
```

---

## 🔧 日常运行

```bash
# ── 后端 ────────────────────────────
cd backend
uv run alembic upgrade head            # 代码更新后可能需要迁移
uv run python run.py                   # 启动（热重载）

# ── 数据库 ──────────────────────────
psql -U ai_learning -h 127.0.0.1 -p 15432 learning_platform   # 进入命令行
pg_dump -U ai_learning -h 127.0.0.1 -p 15432 learning_platform > backup.sql   # 备份
psql -U ai_learning -h 127.0.0.1 -p 15432 learning_platform < backup.sql       # 恢复

# ── 前端 / 后台 ─────────────────────
cd frontend && npm run dev
cd admin && npm run dev
```

> 后端端口如需调整，改 `.env` 的 `BACKEND_PORT`（或 `config.toml`），并同步确认前端 `VITE_BACKEND_TARGET` 指向一致。

---

## 🚨 常见问题

**Q：启动后端报「database connection failed」？**
确认本机 PostgreSQL 已启动，且 `DATABASE_URL` 的端口 / 账号 / 密码与 2.2 步创建的一致（默认 `127.0.0.1:15432`，账号 `ai_learning`）。Windows 上务必用 `127.0.0.1` 而非 `localhost`。

**Q：`alembic upgrade head` 连不上数据库？**
Alembic 会自动把 async 驱动换成同步 `psycopg2`。若报缺驱动，执行 `uv sync`（或 `pip install psycopg2-binary`）后再试。

**Q：忘了先跑迁移，能直接用吗？**
后端的 `create_all` 自动建表逻辑在当前代码中未接启动流程，**正式路径就是 `alembic upgrade head`**。请先执行迁移。

**Q：AI 功能不生效 / 主页提示「未找到可用 LLM 配置」？**
在 `.env` 配 `DEEPSEEK_API_KEY`，或改 `backend/config.toml` 的 `[llm.system]`；改完重启后端。

**Q：前端能开但 API 请求 404/502？**
确认后端已启动在 8010，且前端 `VITE_BACKEND_TARGET` 指向正确；检查浏览器控制台实际请求地址。

**Q：mathviz 实验 iframe 白屏？**
开发模式由 Vite 插件托管 `/mathviz/`，需保证 `mathviz-master/mathviz-master/client/dist` 目录存在。

**Q：Redis 报连接错误？**
正常现象，Redis 为可选项，连不上会自动跳过，不影响核心功能。

**Q：代码执行沙箱（在线运行代码）不可用？**
沙箱依赖 Docker。本机无 Docker 时 `SANDBOX_ENABLED=false`（默认），该功能关闭。

---

## 📊 启动检查清单

- [ ] Python 3.10+ / Node 20+ / PostgreSQL 已安装
- [ ] 已创建 `ai_learning` 账号与 `learning_platform` 数据库
- [ ] `.env` 或 `config.toml` 中 `DATABASE_URL` 指向正确
- [ ] 已执行 `uv run alembic upgrade head`
- [ ] 后端 `uv run python run.py` 正常启动
- [ ] 前端 `npm run dev`、后台 `npm run dev` 正常启动
- [ ] 浏览器可访问 `5173` / `5174/admin/` / `8010/docs`
- [ ] `DEEPSEEK_API_KEY` 已配置，AI 功能可用

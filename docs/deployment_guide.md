# StuAI 服务器部署指南（原生 · 无 Docker）

> **重要变更**：项目已从 Docker 迁移为**本地原生运行**，`docker-compose*.yml` / `deploy.sh` / `Dockerfile` 已全部移除。服务器部署同样采用原生方式：直接安装 Python + uv + Node.js + PostgreSQL，无需 Docker。本机开发请参阅 [`native_deployment.md`](native_deployment.md)。

> **服务器信息**：阿里云轻量应用服务器 · 华中1（武汉）· 4 vCPU / 8 GB · ESSD 云盘 70 GB

---

## 📋 部署总览

```mermaid
flowchart LR
    A[1. 连接服务器] --> B[2. 安装环境]
    B --> C[3. 拉取代码]
    C --> D[4. 配置环境]
    D --> E[5. 初始化数据库]
    E --> F[6. 启动后端]
    F --> G[7. 构建前端 + Nginx]
    G --> H[8. 配置防火墙/域名]
    H --> I[9. 验证上线]
```

预计耗时：**20-40 分钟**（首次安装依赖较慢）

---

## 从 GitHub 重新部署（替换旧版 A-track）

> 如果你之前已在服务器上部署过旧版，且浏览器仍显示旧首页，说明服务器代码未更新。
> **推送到 GitHub 不会自动更新服务器**，需要 SSH 登录后手动拉取并按原生方式重启。

### 快速步骤

```bash
# 1. SSH 登录服务器
ssh root@8.148.82.93

# 2. 备份旧配置（保留数据库与 API Key）
cd /opt/stuai 2>/dev/null || cd /opt
cp .env .env.backup.$(date +%Y%m%d) 2>/dev/null || true
cp backend/config.toml backend/config.toml.backup 2>/dev/null || true

# 3. 拉取最新代码
cd /opt/stuai && git pull origin main
# 或首次克隆（私有仓库二选一，见下方「私有仓库克隆说明」）：
# git clone https://github.com/boojacky/StuAI.git stuai

# 4. 安装/更新依赖
cd /opt/stuai/backend && uv sync
cd /opt/stuai/frontend && npm install
cd /opt/stuai/admin && npm install

# 5. 数据库迁移
cd /opt/stuai/backend && uv run alembic upgrade head

# 6. 重启后端（见「第六步」）与前端构建（见「第七步」）

# 7. 验证
curl -s http://127.0.0.1:8010/health
```

### 私有仓库克隆说明

仓库 `boojacky/StuAI` 为**私有**，服务器上需先配置访问权限：

| 方式 | 命令示例 |
|------|----------|
| **HTTPS + Token** | `git clone https://<GITHUB_TOKEN>@github.com/boojacky/StuAI.git stuai` |
| **SSH 密钥** | 在服务器执行 `ssh-keygen`，将公钥添加到 GitHub → Settings → SSH keys，然后 `git clone git@github.com:boojacky/StuAI.git stuai` |

> Token 需勾选 `repo` 权限。勿将 Token 写入 README 或提交到 Git。

### 更新成功的标志

在浏览器打开 `http://8.148.82.93`，应看到 **StuAI 登录页**（不再是「智辙 A-TRACK」营销首页）。

| 检查项 | 期望结果 |
|--------|----------|
| 首页 | StuAI 登录页，标题为「欢迎回来」 |
| `/health` | 返回健康状态 JSON |
| `/docs` | FastAPI 文档，标题含 StuAI |
| 管理后台 `/admin/` | 侧栏显示 StuAI |

---

## 第一步：连接服务器

### 1.1 获取服务器登录信息

在阿里云控制台 → 轻量应用服务器 → 你的实例 → **远程连接**：
- 记下**公网 IP 地址**（`8.148.82.93`）
- 如果尚未设置 root 密码，点击 **重置密码** 设置一个强密码

### 1.2 通过 SSH 连接

```powershell
ssh root@8.148.82.93
```

> 首次连接提示 `Are you sure you want to continue connecting (yes/no)?` 时输入 `yes`。

---

## 第二步：安装环境（无 Docker）

### 2.1 安装 Python 3.10+ 与 uv

```bash
# 安装 Python（Debian/Ubuntu）
apt-get update && apt-get install -y python3 python3-pip python3-venv

# 安装 uv（Python 依赖管理）
curl -LsSf https://astral.sh/uv/install.sh | sh
# 重新加载 shell 环境
source ~/.bashrc
uv --version
```

### 2.2 安装 Node.js 20+

```bash
# 使用 NodeSource 安装 Node 20 LTS
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs
node --version   # 期望 v20.x
npm --version
```

### 2.3 安装 PostgreSQL 17

```bash
apt-get install -y postgresql postgresql-contrib
systemctl enable --now postgresql
```

### 2.4 创建数据库用户与库

```bash
sudo -u postgres psql << 'EOF'
CREATE USER ai_learning WITH PASSWORD '<设置一个强密码>';
CREATE DATABASE learning_platform OWNER ai_learning;
EOF
```

> 账号 / 库名 / 密码需与 `.env` 的 `DATABASE_URL` 一致。

---

## 第三步：拉取项目代码

```bash
cd /opt
git clone https://github.com/boojacky/StuAI.git stuai
cd /opt/stuai
```

---

## 第四步：配置环境变量（⚠️ 关键步骤）

```bash
cd /opt/stuai
cp .env.example .env
vim .env    # 或用 nano .env
```

> [!CAUTION]
> 生产环境 **必须** 修改密码和密钥！使用默认值是严重的安全隐患。

```ini
# ── 环境 ──────────────────────────────────────
ENVIRONMENT=production
BACKEND_PORT=8010

# ── PostgreSQL ────────────────────────────────
POSTGRES_USER=ai_learning
POSTGRES_PASSWORD=<上面设置的强密码>
POSTGRES_DB=learning_platform
POSTGRES_PORT=5432

# ── 数据库连接（端口与 POSTGRES_PORT 一致）────
DATABASE_URL=postgresql+asyncpg://ai_learning:<密码>@127.0.0.1:5432/learning_platform

# ── 安全（必须修改！）──────────────────────────
JWT_SECRET=<生成的随机密钥>
ENCRYPTION_KEY=<生成的随机密钥>

# ── 代码沙箱（无 Docker 时禁用）──────────────
SANDBOX_ENABLED=false

# ── 系统 LLM ──────────────────────────────────
DEEPSEEK_API_KEY=sk-你的DeepSeek-API-Key
```

### 生成安全密钥

```bash
echo "JWT_SECRET=$(openssl rand -hex 32)"
echo "ENCRYPTION_KEY=$(python3 -c 'import secrets; print(secrets.token_hex(16))')"
```

### 配置 LLM API

编辑 `backend/config.toml` 的 `[llm.system]`（或直接在 `.env` 配 `DEEPSEEK_API_KEY`）：

```toml
[llm.system]
api_key = "sk-你的DeepSeek-API-Key"
base_url = "https://api.deepseek.com/v1"
model = "deepseek-chat"
enabled = true

[app]
environment = "production"
```

---

## 第五步：初始化数据库

```bash
cd /opt/stuai/backend

# 安装后端依赖
uv sync

# 应用数据库迁移
uv run alembic upgrade head

# 初始化学科数据（必须执行！否则学科切换、成就树等核心功能无法工作）
uv run python -m scripts.seed_subjects
```

---

## 第六步：启动后端

开发环境用热重载脚本 `uv run python run.py`；**生产环境推荐用 systemd 托管**，示例单元文件 `/etc/systemd/system/stuai-backend.service`：

```ini
[Unit]
Description=StuAI Backend (FastAPI)
After=network.target postgresql.service

[Service]
WorkingDirectory=/opt/stuai/backend
ExecStart=/opt/stuai/backend/.venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8010
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
```

```bash
systemctl daemon-reload
systemctl enable --now stuai-backend
systemctl status stuai-backend
```

验证后端：

```bash
curl -s http://127.0.0.1:8010/health
# 期望返回 {"status":"healthy", ...}
```

> 快速启动（不托管 systemd）：`cd /opt/stuai/backend && uv run uvicorn app.main:app --host 127.0.0.1 --port 8010`

---

## 第七步：构建前端 + Nginx

### 7.1 构建前端与管理后台

```bash
# 前端（React + Vite）
cd /opt/stuai/frontend
npm install
npm run build          # 产物输出到 frontend/dist

# 管理后台（Vue + Vite）
cd /opt/stuai/admin
npm install
npm run build          # 产物输出到 admin/dist（base=/admin/）
```

### 7.2 安装并配置 Nginx

```bash
apt-get install -y nginx
```

参考仓库内的 `nginx/nginx.conf` 编写站点配置（原生部署下把 `proxy_pass http://backend:8010` 改为 `http://127.0.0.1:8010`），核心是：

- 前端 SPA 静态托管（`frontend/dist`） + `/api/`、`/uploads/` 反向代理到 `127.0.0.1:8010`
- 后台 `/admin/` 静态托管（`admin/dist`）
- mathviz `/mathviz/` 静态托管
- `/api/` 关闭 proxy_buffering 以支持 SSE 流式输出（AI 对话、概念学习需要）

```bash
nginx -t                # 校验配置
systemctl reload nginx
```

---

## 第八步：配置防火墙 & 安全组

在阿里云轻量应用服务器控制台 → **防火墙** 页面，添加规则：

| 端口 | 协议 | 用途 | 是否必须 |
|------|------|------|----------|
| **80** | TCP | HTTP 前端访问 | ✅ 必须 |
| **443** | TCP | HTTPS（配置 SSL 后） | 推荐 |
| 22 | TCP | SSH 远程管理 | ✅ 必须 |

> [!WARNING]
> **不要**开放 5432（数据库）和 8010（后端 API）端口到公网！
> Nginx 已配置反向代理，外部通过 80/443 访问即可自动转发 API 请求。

### 验证外网访问

```
http://8.148.82.93
```

API 文档：`http://8.148.82.93/docs` · 健康检查：`http://8.148.82.93/health`

---

## 第八步（可选）：配置域名和 HTTPS

### 8.1 绑定域名

在域名服务商添加 **A 记录**，将域名指向服务器公网 IP `8.148.82.93`。

### 8.2 配置 SSL 证书（HTTPS）

```bash
apt-get update && apt-get install -y certbot python3-certbot-nginx

# 申请证书（替换 your-domain.com 为你的域名）
certbot --nginx -d your-domain.com -d www.your-domain.com
```

---

## 🔧 日常运维命令速查

### 服务管理

```bash
# 后端（systemd）
systemctl status stuai-backend
systemctl restart stuai-backend
journalctl -u stuai-backend -f

# Nginx
systemctl reload nginx
systemctl status nginx
```

### 数据库运维

```bash
# 进入数据库命令行（本机 PostgreSQL）
sudo -u postgres psql -d learning_platform
# 或
psql -U ai_learning -h 127.0.0.1 -d learning_platform

# 备份 / 恢复
pg_dump -U ai_learning -h 127.0.0.1 learning_platform > backup_$(date +%Y%m%d).sql
psql -U ai_learning -h 127.0.0.1 learning_platform < backup_20260411.sql
```

### 更新部署（代码有更新时）

```bash
cd /opt/stuai
git pull origin main

# 后端
cd backend && uv sync && uv run alembic upgrade head
systemctl restart stuai-backend

# 前端 + 后台
cd ../frontend && npm install && npm run build
cd ../admin && npm install && npm run build
```

---

## 🚨 常见问题排查

### Q: 后端启动失败，日志显示数据库连接错误

```bash
# 确认 PostgreSQL 已运行
systemctl status postgresql

# 测试连接（端口 / 账号 / 密码是否与 .env 一致）
psql -U ai_learning -h 127.0.0.1 -d learning_platform -c "SELECT 1"

# 查看后端日志
journalctl -u stuai-backend -n 50
```

### Q: 前端能打开但 API 报错 502

```bash
# 确认后端已启动在 8010
curl -s http://127.0.0.1:8010/health

# 确认 nginx 反向代理目标为 127.0.0.1:8010（而非 Docker 主机名 backend）
nginx -T | grep proxy_pass
```

### Q: 浏览器访问服务器 IP 超时

1. 检查阿里云**防火墙规则**是否开放了 **80 端口**
2. `curl http://127.0.0.1` 确认本机 Nginx 正常
3. `systemctl status nginx` 确认 Nginx 运行

### Q: AI 功能不生效 / 主页提示「未找到可用 LLM 配置」

在 `.env` 配 `DEEPSEEK_API_KEY`，或改 `backend/config.toml` 的 `[llm.system]`；改完重启后端。

### Q: 代码执行沙箱（在线运行代码）不可用

沙箱依赖 Docker。无 Docker 环境 `SANDBOX_ENABLED=false`（默认），该功能关闭。

---

## 📊 部署检查清单

- [ ] Python 3.10+ / Node 20+ / PostgreSQL 已安装
- [ ] 已创建 `ai_learning` 账号与 `learning_platform` 数据库
- [ ] `.env` 中密码和密钥已修改为强随机值
- [ ] `uv run alembic upgrade head` 迁移成功
- [ ] `uv run python -m scripts.seed_subjects` 已执行（学科数据）
- [ ] 后端 `curl http://127.0.0.1:8010/health` 返回 healthy
- [ ] 前端 / 后台已 `npm run build`，Nginx 正常代理
- [ ] 浏览器访问 `http://服务器IP` 能看到 StuAI 页面
- [ ] 阿里云防火墙仅开放 80、443、22 端口
- [ ] `DEEPSEEK_API_KEY` 已配置，AI 功能可用

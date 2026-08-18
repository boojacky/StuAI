# PostgreSQL 数据库管理与迁移指南（本机 · 无 Docker）

> 项目已从 Docker 迁移为本地原生运行，数据库直接使用本机 PostgreSQL（默认 `127.0.0.1:15432`）。本文档介绍如何初始化数据库、执行 Alembic 迁移与日常运维。

## 前置条件

- 本机 PostgreSQL 已安装并运行（15+，推荐 17）
- Python 3.10+ 与 uv 包管理器
- PostgreSQL 客户端工具（可选，用于手动检查）

## 1. 准备数据库

### 1.1 创建用户与数据库

用 `psql`（或 pgAdmin）创建后端连接所需的账号与库：

```sql
CREATE USER ai_learning WITH PASSWORD 'dev_password_change_in_prod';
CREATE DATABASE learning_platform OWNER ai_learning;
```

> 账号 / 库名 / 密码需与 `.env` 的 `DATABASE_URL` 一致（默认 `ai_learning` / `learning_platform`）。

### 1.2 （可选）启用扩展

`backend/init-scripts/01-init-extensions.sql` 会启用 `vector` / `pg_trgm` / `btree_gin` 扩展。

> ⚠️ 当前代码没有任何模型使用 pgvector 的 `Vector` 类型，Alembic 迁移也不会创建这些扩展，**普通运行可跳过本步**。

## 2. Alembic 迁移

### 2.1 安装依赖

```bash
cd backend
uv sync
uv run alembic --version
```

### 2.2 应用迁移

```bash
# 应用所有待处理的迁移
uv run alembic upgrade head

# 查看当前版本
uv run alembic current

# 查看迁移历史
uv run alembic history --verbose
```

> `alembic/env.py` 会自动读取 `config.toml` / `.env` 的 `database_url`，并把 `postgresql+asyncpg://` 换成同步驱动 `postgresql+psycopg2://`（Windows 兼容）、把 `localhost` 换成 `127.0.0.1`（强制 IPv4）。

### 2.3 常用命令

```bash
# 生成新迁移
uv run alembic revision --autogenerate -m "description"

# 应用迁移
uv run alembic upgrade head

# 回滚一个迁移
uv run alembic downgrade -1

# 回滚到特定版本
uv run alembic downgrade <revision_id>

# 标记迁移为完成（已手动应用时）
uv run alembic stamp head

# 生成 SQL 而不应用
uv run alembic upgrade head --sql
```

## 3. 数据库运维

```bash
# 进入命令行
psql -U ai_learning -h 127.0.0.1 -p 15432 learning_platform

# 列出所有表
\dt

# 列出索引
\di

# 列出扩展
\dx

# 备份
pg_dump -U ai_learning -h 127.0.0.1 -p 15432 learning_platform > backup.sql

# 恢复
psql -U ai_learning -h 127.0.0.1 -p 15432 learning_platform < backup.sql
```

## 4. 连接池监控

在 `app/routers/observability.py` 中可添加端点查看连接池状态：

```python
@router.get("/db-pool-status")
async def get_db_pool_status():
    """获取数据库连接池状态"""
    from app.core.db import engine
    pool = engine.pool
    return {
        "pool_size": pool.size(),
        "checked_in": pool.checkedin(),
        "checked_out": pool.checkedout(),
        "overflow": pool.overflow(),
        "total_connections": pool.size() + pool.overflow(),
    }
```

## 5. 故障排除

### 无法连接到 PostgreSQL

```bash
# 确认 PostgreSQL 已运行（Windows 服务 / Linux systemctl）
systemctl status postgresql          # Linux
netstat -ano | findstr 15432         # Windows 检查端口

# 验证连接
psql -U ai_learning -h 127.0.0.1 -p 15432 learning_platform -c "SELECT 1"
```

### Alembic 迁移失败

```bash
uv run alembic current                 # 检查当前状态
uv run alembic stamp head              # 标记为完成（已手动应用时）
uv run alembic downgrade -1            # 降级后重试
uv run alembic upgrade head
```

### 连接池耗尽

在 `config.toml` 中调整连接池大小：

```toml
[database]
pool_size = 30              # 从 20 增加
pool_max_overflow = 15      # 从 10 增加
```

## 6. 性能调优

```sql
-- 启用查询统计
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- 查看慢查询
SELECT query, calls, total_time, mean_time
FROM pg_stat_statements
ORDER BY mean_time DESC
LIMIT 10;

-- 查看索引使用情况
SELECT schemaname, tablename, indexname, idx_scan, idx_tup_read, idx_tup_fetch
FROM pg_stat_user_indexes
ORDER BY idx_scan ASC;
```

## 验证清单

- [ ] PostgreSQL 已启动，端口 15432 可达
- [ ] `ai_learning` 账号与 `learning_platform` 数据库已创建
- [ ] `uv run alembic upgrade head` 迁移成功
- [ ] `uv run alembic current` 显示 `(head)`
- [ ] 应用成功连接到 PostgreSQL
- [ ] API 健康检查通过

## 额外资源

- [Alembic 文档](https://alembic.sqlalchemy.org/)
- [PostgreSQL 文档](https://www.postgresql.org/docs/)
- [pgvector 文档](https://github.com/pgvector/pgvector)
- [AsyncPG 文档](https://magicstack.github.io/asyncpg/)

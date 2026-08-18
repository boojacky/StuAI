# Docker 数据备份（用于本地原生运行）

从 Docker 环境导出的数据，供脱离 Docker 后本地运行使用。

## 内容

| 路径 | 说明 |
|---|---|
| `database_*.sql` | PostgreSQL 全量备份（含 56 张表结构 + 数据），pg_dump 纯 SQL 格式 |
| `uploads/` | 上传文件（教材源 PDF 等），目录结构对应容器内 `/app/uploads` |

## 数据概要

- 1 门课程《义务教育教科书·数学三年级上册》
- 9 个章节、210 道练习、41 个教材 RAG 分块
- 2 个用户：`teacher@edu.com`（教师）、`student@edu.com`（学生）

## 恢复数据库

前置：本地已装 PostgreSQL（含 pgvector 扩展），并建好库。

```bash
# 1. 建库（如尚未创建）
createdb -U ai_learning learning_platform

# 2. 恢复（会自动建表 + 灌数据；dump 里已含 CREATE EXTENSION）
psql -U ai_learning -d learning_platform -f database_20260813_192608.sql
```

> 注意：恢复到**空库**即可，无需先跑 alembic（dump 已含完整 schema）。

## 恢复上传文件

把 `uploads/` 下的内容放到原生后端的上传目录（对应项目里 backend 的 `uploads/`，容器内为 `/app/uploads`）：

```bash
# 在 backend 目录下
cp -r ../backups/uploads/* uploads/
```

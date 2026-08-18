# LLM 集成、AI 助手平台认知与可观测性

本文记录 AI 对话链路中几个与 LLM 直接相关的机制，便于后续维护与扩展。

## 1. AI 助手「平台认知」：让 AI 认识自己与当前页面

悬浮 AI 助手（`frontend/src/components/ai-chat/UnifiedAIPanel.tsx`）发消息时，除了学习上下文（章节、题目、教材），还会带上 **`page_key`**——用户当前所在页面的标识。后端据此在 system prompt 里注入「平台介绍 + 当前页面说明」，使 AI 能回答「这个平台怎么用」「这个页面怎么用」这类问题。

### 数据流

```
前端 platformPage.ts（路由 → page_key）
   → 请求 context.page_key
   → 后端 ConversationContext.page_key
   → _build_llm_context 透传
   → llm_service._build_system_prompt
   → build_platform_context(page_key) 注入提示词
```

### 关键文件

| 文件 | 作用 |
|------|------|
| `backend/app/core/platform_guide.py` | 平台总览 `PLATFORM_GUIDE` + 页面目录 `PAGE_CATALOG` + `build_platform_context()` |
| `frontend/src/lib/platformPage.ts` | 路由 → `page_key` 的映射 `pageKeyForPath()` |
| `backend/app/schemas/conversation.py` | `ConversationContext.page_key` 字段 |

### 如何扩展

- **加平台整体使用说明** → 改 `platform_guide.py` 里的 `PLATFORM_GUIDE`（每次对话全量注入，注意控制篇幅）。
- **加/改某个页面的说明** → 改 `PAGE_CATALOG` 里对应 `page_key` 的 `label` / `description` / `tips`。
- **新增页面** → 同时做两件事：
  1. `platform_guide.py` 的 `PAGE_CATALOG` 加一个 key；
  2. `platformPage.ts` 的 `pageKeyForPath()` 加对应路由映射。

> ⚠️ `page_key` 是前后端约定，两边必须一致（文件头均有注释互相提醒）。

## 2. LLM 调用可观测性

所有 LLM 调用都汇聚在 `backend/app/services/llm_service.py` 的 `complete_disabling_thinking()`，统一记录调用指标。

### 记录内容

模型、用途（`purpose`，课堂生成会带 prompt 名）、耗时、prompt/completion/total tokens、`finish_reason`、重试次数、成功/失败。

### 关键文件

- `backend/app/core/llm_observability.py`：`record_llm_call()`（结构化日志 + 进程内环形缓冲）、`llm_metrics_summary()`、`reset_llm_metrics()`。
- `backend/app/routers/observability.py`：`GET /api/llm-metrics` 返回聚合指标。

### 查看方式

```bash
curl http://127.0.0.1:8010/api/llm-metrics
```

返回总量、按模型/按用途分组的 token 数、平均耗时与最近调用明细。指标在**进程内**，重启即清空；结构化日志（`logger "llm.observability"`，形如 `[LLM] model=... purpose=... tokens=...`）可持久化采集。

## 3. LLM JSON 输出的健壮性

结构化 JSON 生成（互动课堂大纲/场景等）通过两层保障降低解析失败：

1. **JSON 模式**：`complete_disabling_thinking(..., json_mode=True)` 请求 `response_format={"type":"json_object"}`，端点不支持时逐级降级（去 thinking / 去 json 模式）。
2. **解析修复**：`parse_json_object()`（`backend/app/services/interactive_classroom_service.py`）依次尝试原文、从首个 `{` 截取、转义字符串裸换行、补齐被 `max_tokens` 截断的字符串与括号。

对应测试：`tests/test_interactive_classroom_service.py`（截断修复、裸换行转义、单变量回显检测）、`tests/test_platform_guide.py`、`tests/test_llm_observability.py`。

## 4. 本地原生运行

项目已从 Docker 迁移为**本地原生运行**（无 `docker-compose.yml` / `deploy.ps1`）。详见 README「快速开始」：

```bash
cd backend  && uv sync && uv run python run.py   # 后端 8010
cd frontend && npm install && npm run dev        # 前端 5173
cd admin   && npm install && npm run dev         # 管理后台 5174
```

mathviz 可视化实验由前端 Vite 内置插件托管（`frontend/vite.config.ts` 的 `serveMathvizStatic()`），无需额外配置。

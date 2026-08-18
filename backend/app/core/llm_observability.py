"""LLM 调用可观测性：统一记录模型 / token 用量 / 耗时 / 重试，供成本核算与 prompt 调优。

进程内环形缓冲，重启即清空；同时写结构化日志便于持久化采集。
所有 LLM 调用都应经 `complete_disabling_thinking` / `_llm_json` 汇聚到这里。
"""
from __future__ import annotations

import logging
import threading
import time
from collections import defaultdict
from typing import Any, Dict, List, Optional

logger = logging.getLogger("llm.observability")

# 环形缓冲上限（进程内最近 N 条）
_MAX_RECORDS = 500

_lock = threading.Lock()
_records: List[Dict[str, Any]] = []


def record_llm_call(
    *,
    model: str,
    purpose: str,
    duration_ms: float,
    prompt_tokens: Optional[int],
    completion_tokens: Optional[int],
    total_tokens: Optional[int],
    finish_reason: Optional[str],
    retries: int,
    success: bool,
    error: str = "",
) -> None:
    """记录一次 LLM 调用。参数含义见函数签名；error 仅在失败时非空。"""
    record: Dict[str, Any] = {
        "ts": time.time(),
        "model": model,
        "purpose": purpose,
        "duration_ms": round(duration_ms, 2),
        "prompt_tokens": prompt_tokens,
        "completion_tokens": completion_tokens,
        "total_tokens": total_tokens,
        "finish_reason": finish_reason,
        "retries": retries,
        "success": success,
        "error": (error or "")[:200],
    }
    with _lock:
        _records.append(record)
        if len(_records) > _MAX_RECORDS:
            del _records[: len(_records) - _MAX_RECORDS]

    # 结构化日志：一条对应一次调用，便于 grep / 日志采集
    logger.info(
        "[LLM] model=%s purpose=%s total_tokens=%s prompt=%s completion=%s %.0fms retries=%d %s%s",
        model,
        purpose or "-",
        total_tokens,
        prompt_tokens,
        completion_tokens,
        duration_ms,
        retries,
        "OK" if success else "FAIL",
        f" error={error[:120]}" if error else "",
    )


def _sum_tokens(records: List[Dict[str, Any]]) -> int:
    return sum(r["total_tokens"] or 0 for r in records)


def llm_metrics_summary() -> Dict[str, Any]:
    """聚合指标：总量 + 按模型 / 按用途分组 + 最近调用明细。"""
    with _lock:
        records = list(_records)

    total_calls = len(records)
    failed = sum(1 for r in records if not r["success"])
    total_duration = sum(r["duration_ms"] for r in records)

    by_model: Dict[str, Dict[str, Any]] = defaultdict(lambda: {"calls": 0, "tokens": 0})
    by_purpose: Dict[str, Dict[str, Any]] = defaultdict(lambda: {"calls": 0, "tokens": 0})
    for r in records:
        m = by_model[r["model"]]
        m["calls"] += 1
        m["tokens"] += r["total_tokens"] or 0
        p = by_purpose[r["purpose"] or "-"]
        p["calls"] += 1
        p["tokens"] += r["total_tokens"] or 0

    return {
        "total_calls": total_calls,
        "failed_calls": failed,
        "total_tokens": _sum_tokens(records),
        "total_prompt_tokens": sum(r["prompt_tokens"] or 0 for r in records),
        "total_completion_tokens": sum(r["completion_tokens"] or 0 for r in records),
        "avg_duration_ms": round(total_duration / total_calls, 2) if total_calls else 0,
        "by_model": dict(by_model),
        "by_purpose": dict(by_purpose),
        "recent_calls": records[-50:],
    }


def reset_llm_metrics() -> None:
    """清空进程内缓冲（测试 / 手动重置用）。"""
    with _lock:
        _records.clear()

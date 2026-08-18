"""llm_observability 指标模块测试"""
from app.core.llm_observability import (
    llm_metrics_summary,
    record_llm_call,
    reset_llm_metrics,
)


def _record_success(model="deepseek-chat", purpose="p1", total=100, prompt=40, completion=60):
    record_llm_call(
        model=model,
        purpose=purpose,
        duration_ms=123.4,
        prompt_tokens=prompt,
        completion_tokens=completion,
        total_tokens=total,
        finish_reason="stop",
        retries=0,
        success=True,
    )


def test_metrics_summary_aggregates():
    reset_llm_metrics()
    _record_success(model="deepseek-chat", purpose="p1", total=100, prompt=40, completion=60)
    _record_success(model="deepseek-chat", purpose="p1", total=200, prompt=80, completion=120)
    _record_success(model="gpt-4o-mini", purpose="p2", total=50, prompt=20, completion=30)
    record_llm_call(
        model="deepseek-chat",
        purpose="p1",
        duration_ms=10.0,
        prompt_tokens=None,
        completion_tokens=None,
        total_tokens=None,
        finish_reason=None,
        retries=1,
        success=False,
        error="boom",
    )

    summary = llm_metrics_summary()
    assert summary["total_calls"] == 4
    assert summary["failed_calls"] == 1
    assert summary["total_tokens"] == 350
    assert summary["total_prompt_tokens"] == 40 + 80 + 20
    assert summary["total_completion_tokens"] == 60 + 120 + 30
    assert summary["by_model"]["deepseek-chat"]["calls"] == 3
    assert summary["by_model"]["deepseek-chat"]["tokens"] == 300
    assert summary["by_purpose"]["p1"]["calls"] == 3
    assert summary["by_purpose"]["p2"]["calls"] == 1
    assert len(summary["recent_calls"]) == 4


def test_metrics_empty_summary():
    reset_llm_metrics()
    summary = llm_metrics_summary()
    assert summary["total_calls"] == 0
    assert summary["total_tokens"] == 0
    assert summary["avg_duration_ms"] == 0
    assert summary["by_model"] == {}
    assert summary["recent_calls"] == []

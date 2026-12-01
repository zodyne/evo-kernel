---
id: hook-recall-empty-hit-still-injects-notice
type: lesson
status: candidate
scope: global
domain: agent-memory
tags: [evo-kernel, hook-recall, 空命中, injection, token-cost, recall]
triggers:
  - "统计/评估 evo 注入到 pi 上下文的 token 成本，或解释 recall.jsonl 的 calls/hits/chars 口径"
  - "默认 recall 空命中等于零输出、零成本"
  - "审计 hook-recall 在无词法命中时到底往模型上下文里放了什么"
  - "优化 recall 注入格式/降噪，需要把『命中注入』与『空命中提示』两种开销分开算"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b474-8207-71e5-a2e6-3b8569b3ae56
last_verified: 2026-09-18
superseded_by: null
schema_version: 1
related: [recall-dedup-only-after-injection, recall-failure-empty-vs-noise-taxonomy]
---

# evo hook-recall 空命中不是静默：仍注入一段固定提示（引导 evo candidates 自选）

## 主张
`evo hook-recall` 在无词法命中时**不是零输出**，stdout 仍会给出一段固定提示文本：
`[evo-recall · 无词法命中。若本话题确实与经验库相关（只是用词不同），可跑 evo candidates 浏览全量摘要自行挑选，再用 evo get --ids a,b 取全文]`。
因此每次 prompt 的空命中都有一份固定字符/token 成本（同时在 `recall.jsonl` 留一行 `hits: 0`）。统计注入开销时不能把空命中当零成本；审计“evo 对 pi 的负面增益”时，这份提示与库规模无关，是每次 miss 的固定支出。

## 为什么
成本侧很容易只按 `hits × 命中条目正文` 估算，而这条提示与命中无关、每次 miss 都发。它和“空命中该不该占用同 session 去重名额”是两个问题：后者已有结论（空命中不该占名额），**不占名额 ≠ 不注入**——提示照样进上下文。

## 证据（本会话命令 ↔ 结果）
- `bin/evo hook-recall <<< '{"session_id":"bench-miss-1","prompt":"帮我看看这个函数的返回值为什么是 None，…"}'` → stdout 恰为上面那句 `[evo-recall · 无词法命中。…]` 提示（无任何条目正文）。
- 同批探针在 `ops/log/recall.jsonl` 留下的行：`2026-09-18T12:24:33.274Z bench-x 0 …`（`hits: 0` 也写日志）。
- 诚实标注：本切片给的是提示原文与“miss 有输出”这一事实，**没有**对该提示做精确字符数/折算 token 的独立测量。

## 边界 / 反例
- 提示文本是当前版本的措辞，长度随版本变；本条主张的是“miss 仍有输出”这一行为，不是某个字符数。
- 这条提示有正向作用（引导模型用 `evo candidates` 自助挑选），本条不主张删除它，只主张把它计入固定成本。
- 不同 harness 的 hook 是否原样把该 stdout 注入模型上下文，本切片未逐 harness 验证（这里只验证了 hook-recall 的直接输出与日志）。

## 失败信号（未来命中即该想起本条）
- 报告/估算里出现“空命中 = 无注入、零成本”。
- 按 hits 数折算总注入成本，完全漏掉 miss 的提示文本。

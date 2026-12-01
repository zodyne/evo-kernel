---
id: recall-log-null-session-attribution-gap
type: lesson
status: candidate
scope: global
domain: observability
tags: [evo-kernel, recall.jsonl, session-null, attribution, telemetry]
triggers:
  - "按 session / harness / 渠道拆解 recall.jsonl 的调用数、命中率或注入成本"
  - "拆账结果里冒出一个巨大的 unknown 桶，怀疑归因口径（失败信号）"
  - "用了 jq '.session' group by 后第一名是 null"
  - "拿 recall.jsonl 的 per-session/per-harness 分布下结论之前"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b474-8207-71e5-a2e6-3b8569b3ae56
last_verified: 2026-09-18
superseded_by: null
schema_version: 1
related: [injection-precision-must-split-recall-vs-adoption, evo-kernel-concurrency-empirical-fact]
---

# recall.jsonl 有大量 `session: null` 行：按 session/harness 拆账前先把无法归因的行单列

## 主张
`ops/log/recall.jsonl` 中存在大量 `"session": null` 记录（本会话实测 257 行，同一时间点日志总量 1127 行）；这些行无法归属到任何 session，也就无法归到任何 harness/渠道。同一次审计里，把 recall / reconcile / agentic 三本日志 join session-refs 后，出现了一个 227 个 session 的 `unknown` 桶。做 per-session/per-harness 的精度或成本统计前，先数 null 占比、把无法归因的行单列，不要把它们摊进任何渠道再排序。

## 为什么
分母被无法归因的行撑大或稀释后，per-harness 的对比失去判读性。本会话的目的正是“评估 evo 对 pi 的增益”；若不先拆出 null/unknown，pi 侧的数字与“渠道精度对比”都会被这些行污染，甚至得出相反结论。

## 证据（本会话命令 ↔ 结果）
- `jq -r '.session' ops/log/recall.jsonl | sort | uniq -c | sort -rn | head` → 第一行 `257 null`（该命令同时显示总量 1127）。
- 同文件的 null 行样例：`{"ts":"2026-07-23T09:42:32.824Z","session":null,"task":"需求驱动从零重新设计系统框架 架构选型 build-vs-buy…"}`——null 行里 task 文本仍在，可用来判断这批行是旧格式/早期调用。
- 审计脚本（`/tmp/evo-pi-audit.mjs`）按 harness join 的输出 → `"unknown": { "sessions": 227, … }`。
- 每 session recall 调用数 top：`257 null` 居首，其次才是 8 次的真实 session。

## 边界 / 反例
- 本切片只证明 null 行与巨大 unknown 桶同时存在，**没有**逐行验证 227 个 unknown session 全部由 null 造成（unknown 也可能装 join 不到 session-refs 的真实会话），因果要再分桶确认。
- null 行不一定要丢弃：先看 task 文本能否补归属（回填 session/harness），不能补再单列过滤。
- 数量随时间和写入路径变化；本条给的是方法与一次实测值，不是固定阈值。

## 失败信号（未来命中即该想起本条）
- 拆账报告里 unknown/未归因占比大到盖过任何单渠道。
- 用 `.session` 直接 group by 后第一名是 null。

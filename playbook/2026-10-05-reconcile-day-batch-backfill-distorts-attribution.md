---
id: reconcile-day-batch-backfill-distorts-attribution
type: lesson
status: validated
scope: global
domain: evaluation
tags: [evo-kernel, reconcile, 按日归集, backfill, attribution]
triggers:
  - "按日期汇总 reconcile.jsonl 的 adopted/relevant-unused/irrelevant 对账结论"
  - "拿 reconcile 行的 ts 当注入发生日画趋势图（失败信号）"
  - "批量回溯/离线补写的对账记录与实时记录混在同一份日志"
  - "评估注入系统按日精度时，某天判定量异常集中"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a0b474-8207-71e5-a2e6-3b8569b3ae56
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [injection-precision-must-split-recall-vs-adoption]
---

# 注入对账按日归集要按“注入事件日”，不能按 reconcile 的判定写入日（批量回溯会打乱）

## 主张
统计注入精度/采纳率的按日趋势时，日期桶应由**注入日志（recall.jsonl）里那次注入的 ts** 决定；`reconcile.jsonl` 的 ts 只表示“判定何时写下”。因为对账结论常由 Reflector 事后批量回溯补写——一次跑批可以判定几天前的注入——用判定日聚合会把历史会话的结论堆到跑批当天，制造“某天突然出现大量 adopted/irrelevant”的假尖峰。

## 为什么
reconcile 是离线单点写、可回溯补录的（I4）；补录时刻与注入时刻天然不同。任何按日分析都要区分 event time 与 processing time，否则趋势图形状由跑批节奏决定，而不是由系统在真实使用中的表现决定。

## 证据
- 本会话修正统计脚本后，其输出表头明确写下改动的口径：`pi 侧按【注入日】归集（reconcile 判定日会被批量回溯打乱）`，其下才输出 day / calls / hits / chars / judged / adopted / rel / irr 的按日表。
- 同一次会话的改动落在 `/tmp/evo-pi-daily.mjs`（切片“写/改文件”清单：`/tmp/evo-pi-audit.mjs`、`/tmp/evo-pi-daily.mjs`），即把按（判定）日改为按注入日归集的实现。
- ⚠️ 诚实标注：本会话**没有**留下“判定日聚合 vs 注入日聚合”的前后对照输出；改口径的动机只体现在该表头与脚本替换，因此本条属方法论判断（verified_by: human），不是命令级对照。

## 边界 / 反例
- 只看累计口径的总精度时不需要按日归集，判定日/注入日都能算总数；本条针对的是按日趋势与“某日退化”的判断。
- 若 reconcile 记录今后补上“对应注入的 ts / id”，分析侧直接 join 即可，不必绕开判定日。
- 事件时间也可能被回填修正，但 event time 仍比 processing time 更接近因果自变量。

## 失败信号（未来命中即该想起本条）
- 按 reconcile.ts 分组后，某天的判定量是当天注入量的好几倍。
- 结论里出现“某天精度骤降”，但该天的 recall 注入量并无异常。

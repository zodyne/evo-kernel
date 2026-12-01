---
id: superset-by-design-recall-not-evidence
type: lesson
status: candidate
scope: global
domain: machine-learning-evaluation
tags: [evaluation-methodology, recall, threshold, matched-budget, ablation]
triggers:
  - "评估动态门限/新策略相对静态基线的『召回提升』（如『N/M 折为正』）"
  - "候选策略的输出集合按构造 ⊇ 基线集合，只能放宽不能收紧（失败信号）"
  - "想用召回/覆盖率上升证明模型或策略有效"
  - "对照实验两臂的放行量/预算没有对齐（失败信号：比较的不是同一工作点）"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:8ecff674-7d5c-4196-b551-ff911945a9ef
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [recalibrate-thresholds-before-comparing-sets, leakage-control-feature-set-auc-one, filter-relaxation-quantify-keep-increment]
---

# 输出集按构造包含基线时，召回提升不构成证据——要按同放行量对照

**主张**：评估"动态门限 vs 静态门限"这类策略时，若候选策略的门限只能在基线上单向放宽（网络只能把门限往下调），则动态 KEEP ⊇ 静态 KEEP，召回只升不降是设计本身决定的，不能当增益证据。可采信的证据来自**同预算对照**：在相同放行量下（本会话提到的口径为 999→1065），把基线静态门限也调到同一放行量，再比精度/杂波代价或其他独立指标；否则"6/7 折为正"只证明实现满足了自己的构造。

**证据（本会话末条 assistant 自述，判断来自代码语义分析，无命令佐证）**：

> 召回提升这个指标不能当证据。网络只能把门限往下调，所以动态 KEEP 一定包含闭式基线 KEEP，召回只会升不会降，"6/7 折为正"是设计本身决定的。真正要比的是：在同样放行量（999→1065）下，静态降门限能拿到多…

本会话读的是 `python/lib/closed_form_threshold_nn.py`、`sim/closed_form_threshold_loso.py`、`port/closed_form_threshold.*` 与 `results/closed_form_threshold_loso.json`（见切片"命令 ↔ 结果"），"单向放宽"是从网络结构读出的语义判断；会话结束时匹配预算的对照尚未跑出，故 `verified_by: human`，后续会话拿到同放行量实测应回填。

**边界 / 反例**：

- 若候选策略可双向调整门限（既可能收紧也可能放宽），召回变化不再由构造保证，但"匹配放行量再比"仍是必要口径。
- 同放行量对照只是必要条件：若静态基线在同一放行量下精度更高，增益即被证伪，不能退回"但召回更高"。
- 评价学习到的门限时还要排除特征泄漏（见 related），泄漏也会造出看似"设计保证之外"的增益。

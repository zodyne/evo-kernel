---
id: timing-claim-needs-pointwise-reconcile
type: lesson
status: validated
scope: global
domain: performance-measurement
tags: [benchmark, ns-per-point, reconcile, equivalence, max-abs-diff, float32]
triggers:
  - "给优化版/近似版（-DOPT、double→float、换 tanh 实现）报 ns/点 或加速比"
  - "手上只有计时，没有与参考实现的逐点差（失败信号：性能数字没绑定等价性）"
  - "性能结论要写进 README/汇报，读者会默认优化版判决与原版相同"
  - "对账里已经出现非零翻转（如 17 点）却准备只报耗时"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [cfar-vectorization-exact-equality-gate, closed-form-dense-p1-equivalence-stratify-by-snr, float-noise-near-tie-decision-flip]
---

# 报 ns/点 之前先给逐点对账：`max|Δ|` + 超阈值点数与计时同框

## 主张

优化版/近似版的性能数字，必须与它和参考实现的**逐点对账结果**一起给出（各字段 `max|Δ|`、`|Δ|>阈值` 的点数/翻转数）。否则「更快」可能只是「算的不是同一个东西」——而读者会把优化版当成原版的等价替身。

## 为什么

逐点代价基准（本会话 `cost.c`）的写法就是「先对账、再计时」：同一份输入分别喂参考实现和优化实现，打印逐字段最大差与超差点数，然后把 ns/点 紧跟其后。这样每一条性能结论自带等价性证据；对账不过（出现翻转）时，性能数字应当被降级成「仅参考」，而不是照报。

## 证据（命令 ↔ 结果）

- double 参考路径：`## double 对账 闭式解 max|Δ| p1 3.1e-15 flat 1.4e-15 resid 1.6e-14 clo 4.4e-16 u 4.4e-16 v 5.6e-16；|Δ|>1e-3 的点 0 / 200000`
- float + 优化（`cc -O2 -DOPT -DTANH_LUT` → `bin/cost_opt_lut`）：仍是先 `对账 闭式解 max|Δ| p1 1.6e-06 flat 5.1e-07 resid 6.8e-06 clo 3.7e-07 u...`，之后才给 ns/点
- 出现非零翻转的例子（同一会话的另一变体）：`br 对账 前向 max|Δlo| 4.5e-03 翻转 17；前向+EM max|Δlo| 3.5e-03 翻转 7，终值 ε 0.094217 (py 0.094217) γ₀ 0.376728 (py 0.376728)` —— 翻转数必须出现在性能结论旁边，而不是只留下 ns/点

## 边界

- 对账门槛按量级定：闭式解特征用 `|Δ|>1e-3` 计点，log-odds 这类对数域量用 `max|Δlo|` 加翻转数；阈值要让「差在最后几位」与「判决真的换了」分得开。
- 逐点对账只证明「在同一份输入上与参考一致」；性能数字仍要交代机器、编译选项与数据类型，否则换机器即失效。

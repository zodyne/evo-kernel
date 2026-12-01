---
id: metric-impossible-values-suspect-accounting
type: lesson
status: candidate
scope: global
domain: methodology
tags: [metric, oracle, recall, denominator, budget, sanity-check, evaluation]
triggers:
  - "评估脚本打出 >100% 的召回/精度，或'理论 oracle/上限'也超过 100%（失败信号：指标物理不可能）"
  - "号称的 oracle/上界显著低于现役方案，却被当作上界继续引用"
  - "同一结论在不同预算/分母下数字对不上，准备挑一个好看的报出去"
  - "自适应阈值/门限类实验准备声称'还能再省 X%'之前"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b50b7013-806a-4d2c-bcba-f585ac738de5
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
---

# 指标越过 oracle/100% 时先当口径 bug 查，不要当发现

## 主张

评估"上限/增益"之前先做指标自洽检查：召回率不可能超过 100%；oracle 上界不可能低于现役方案（低于就不叫上界）；同一 oracle 的放行预算必须与现役落在同一分母、同一约束下。一旦出现越界值，先停下核对点集/预算/分母口径，该数字连同基于它的结论一律不采信。

## 证据（本会话命令 ↔ 结果）

- 阈值层 oracle 首算越界：`阈值层标签 oracle 上限（逐窗最优分配放行预算，同总放行量）  000028 GT= 3911  现行召回 94.86%  阈值层 oracle 上限 956.41%  Δ=+861.54pp`——上限 >100%，物理不可能。
- 同一问题的"因果"复核再犯：`因果按率钉 s + flat门0.40  放行 1035  几何GT 495  召回 118.71%  Δ=+19.66pp`——召回 >100%，仍是口径错。
- 另一口径下 oracle 又反向越界：`阈值层 oracle 上限（按帧划分预算，同总放行量，flat 门固定） 19.84% Δ=-75.02pp`、`同预算 K≤322998 下 oracle 最好召回 = 20.07%`，远低于现役 94.86%，说明两边预算/点集没对齐。
- 把预算与分组约束改对后，同一问题落到自洽区间：`阈值层 oracle：同预算最好召回 99.85%  Δ=+4.99pp`。
- 会话自己把这条记为必记教训：`两个必须记住的坑（我自己各栽一次，且都产生了「超过 oracle」的…`。

## 边界 / 反例

- 不越界只是必要条件，不充分：oracle 上界还要检查是否用了未来信息（逐窗用真值标签分配预算会造出假增益）。
- 覆盖率/泛化率类指标没有 100% 硬上限，"越界检查"应换成"是否越过该指标的定义域"。
- 真正的新发现也可能带来反直觉数字；本条的触发是"算术上不可能"，不是"数字大"。

---
id: equal-operating-point-before-model-gain
type: lesson
status: candidate
scope: global
domain: machine-learning
tags: [evaluation, baseline, operating-point, false-alarm, recall, classifier]
triggers:
  - "比较学习分类器与固定规则的召回/虚警，准备直接并排报百分比"
  - "模型 AUC 更高，或固定规则和模型 KEEP 率不同，却要声称模型提升"
  - "模型指标变好但放行量/虚警率没有对齐（失败信号）"
  - "低 SNR 分桶差异很大，怀疑总体平均掩盖了工作点变化"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [calibration-set-not-validation-set, leakage-control-feature-set-auc-one, recalibrate-thresholds-before-comparing-sets]
---
注入对账：无注入，本会话无需裁决。

# 比学习模型和固定规则前，先对齐工作点：召回差异不能脱离虚警/放行率

## 主张

比较学习分类器与固定规则时，不能只把各自默认阈值下的召回或 AUC 并排；至少要在相同 false-keep/false-alarm 或相同放行量下比较，并同时报告 SNR/场景分桶结果。否则一个方法可能只是放行更多点，或在总体平均中掩盖低 SNR 的变化，不能据此声称判决质量提升。

## 为什么

本会话的实验同时出现了多个不同工作点：仿真验证报告有 `AUC MLP 0.9633` 对固定规则 `0.8484`，另一个等 false-keep 对照是固定规则 recall `0.635`、MLP recall `0.924`；真实场景 GT 对照还明确打印了固定 operating point、GT recall `97.7`、moving-negative keep `15.1`。这些数字的分母和工作点不同，不能把它们混成一个“MLP 提升了 X%”的结论。实验脚本的职责也明确包含“仓内六场景 + 只读 GT + 仿真 EM 自洽”，而不是只看单一总体分数。

## 证据

- 切片第 216 行：`仿真 1,600,000 + 400,000 点 ... AUC MLP 0.9633 | 固定规则 0.8484`。
- 切片第 301 行：`fixed: recall 0.635 false keep 0.125 ML @ equal false keep ... recall 0.924`，证明等 false-keep 是单独的比较口径。
- 切片第 374 行：真实 GT 输出包含 `fixed operating point: recall 97.7 movneg keep 15.1`，而不是只输出 recall。
- 切片第 279、289 行：评估脚本分别按六场景/静止运动和 GT 束输出 keep 比例与 recall，说明总体数需要分桶解释。

## 边界 / 反例

- AUC 是阈值无关的排序指标，适合另行报告，但不替代部署工作点上的 recall/false-keep 对照。
- 相同 false-keep 只解决一个工作点约束；若业务约束是固定吞吐、固定点数或不同代价，应明确采用对应约束，不能事后挑对模型有利的口径。
- 仍需防止特征泄漏和标定集复用，分别见 `leakage-control-feature-set-auc-one` 与 `calibration-set-not-validation-set`。

## 失败信号

- 报告只写“MLP AUC/召回更高”，没有同工作点的 false-keep、放行量或代价。
- 两个方法的 KEEP 百分比不同，却直接比较目标召回。
- 总体平均提升，分 SNR 或场景后低 SNR/运动目标反而退化，但报告没有分桶表。

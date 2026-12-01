---
id: two-dim-cfar-pfa-is-not-pfa-squared
type: lesson
status: candidate
scope: global
domain: radar-signal
tags: [cfar, pfa, 2d, 虚警率, radar]
triggers:
  - "给距离-多普勒二维 CFAR 选阈值或评估虚警率"
  - "打算用两个一维 Pfa 的乘积累加来预测二维虚警（失败信号）"
  - "一维 CFAR 已校准，要扩到二维检测"
  - "设计/文档里要写 2-D CFAR 的 Pfa 数值"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [cfar-window-sum-must-accumulate-double]
---

# 二维 CFAR 的 Pfa 不是两个一维 Pfa 的乘积，实测约为 0.315×一维

## 主张

两维各用同一门限的 2-D CA-CFAR，其 Pfa 不是两个 1-D Pfa 的乘积：设计 Pfa=1e-3 时实测 2-D Pfa=3.15e-4（≈0.315×1-D Pfa），而不是 1e-3 × 1e-3 = 1e-6——比乘积大 315 倍。

## 为什么

二维检测的参考窗与两个一维事件相关，且 2-D Pfa 是「两个方向都过门限」的联合概率，不能按独立相乘。按乘积估门限会让虚警率偏离设计值几个数量级，或把门限设得毫无必要地苛刻。

## 证据（切片命令 ↔ 结果）

- `python3 docs/probe/numeric/cfar_2d.py` 输出：
  - `1-D Pfa=1e-03 nv= 4: T= 7.12 -> 2-D Pfa=3.15e-04 = 315.5 x product, 0.315 x 1-D`
  - `1-D Pfa=1e-04 nv=12: T= 5.24 -> 2-D Pfa=3.11e-05 = 3107.4 x product, 0.311 x 1-D`
- 结论写入 `docs/07-log2-numerics.md` §7.7（2-D Pfa 一节），并给出二维 Pfa 到单维门限的换算表。

## 边界

- 数值来自该模型（CA、每侧 8 参考单元、TI dB 门限、连续分布、两维同一门限）；换窗长/分布/门限口径需重算。
- 「2-D Pfa ≠ Pfa₁·Pfa₂」的性质不随具体数值变；要做二维虚警预算时必须用联合分布或查表，不能乘。

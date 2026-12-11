---
id: permutation-search-single-direction-tie
type: lesson
status: validated
scope: global
domain: radar-doa
tags: [channel-order, permutation-search, identifiability, degenerate-optimum, doa]
triggers:
  - "用快拍相位差穷举 TX/RX 排列（8!=40320）判断通道序"
  - "手上只有一个方向的目标数据，想据此确认阵列通道排序是否正确"
  - "全排列打分里图纸顺序排第一，准备据此宣布通道序已验证（失败信号：40320/40320 并列 1.0）"
  - "打分最大值恰好是 1.0 满分，怀疑这个度量对排列根本不敏感"
  - "镜像/共轭排列与图纸排列同分，需要额外证据破除歧义"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25516-54ca-74ae-b37a-c95c0d9187a3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [mimo-channel-order-phase-diff-exhaustive-search, doa-steering-convention-roundtrip-check, known-angle-holdout-validates-doa-geometry]
---

# 单一方向数据上穷举排列打分是结构性退化：8 通道 40320 个排列全部并列 1.0，「正确答案排第一」零信息

## 主张

在**只有单一目标方向**、且逐通道相位未知的快拍上，用 FFT `score()` 穷举 8 通道的 8! = 40320 种排列，**所有排列并列得 1.0 分**（可见输出：`max 1.0 equally best 40320 / 40320 best expected True and mirror True`）。此时「图纸顺序排第一 / best expected True」不构成任何证据，判据必须同时报**并列最优解数**；要辨识排列，数据里必须有 **≥2 个不同方向**的观测（逐通道相位差随方向如何变化才带信息）。

## 为什么

这是可辨识性问题，不是噪声问题：切片明确注明该实验跑在 **noiseless 8 通道合成数据、逐通道相位未知且固定**上。单一方向下，任何排列都能被"逐通道未知复相位"吸收——重排通道等价于给每个通道换一个相位标签，度量对此完全不敏感，于是似然面是平的（40320 个假设同分）。所以「正确答案得票第一」在这种数据上是空断言：它只是在 40320 个并列第一里挑了一个。

## 证据（本会话命令 ↔ 结果）

- `$ python3 - <<'PY'` … `# Exercise the actual FFT score() on noiseless 8-channel data with unknown, fixed channel phases.` … `import ast, itertools` → 结果打印：
  `same direction max 1.0 equally best 40320 / 40320 best expected True and mirror True distinct directions max 1.0 equally`
- 同会话另一条统计把数据规模钉住：`total, frames, strong, static, moving, guards: 2592 66 1014 681 333 0`（即该批数据并非只有单一方向可用，退化是"选了单方向子集来测"造成的）。

## 边界 / 反例

- 切片把 `distinct directions` 分支的输出截断在 `max 1.0 equally` 之后，**不能据此断言多方向后并列消失**；同理可见的 `mirror True` 出现在单一方向分支内，镜像/共轭解是否在多方向下仍满分，本切片不足以判定——不要拿这条去替"镜像歧义已解决"。
- 反过来也成立：`best expected True` 与 `mirror True` 同时为真，说明「排第一」和「可分辨」是两件事；验收报告只写排第一者（不写并列数与次优分差）时，无法区分"判据有效"和"判据恒真"。
- 若逐通道相位已在硬件/暗室标定下发（不是未知量），退化条件不成立，本条不适用。

## 证据缺口

- 打分函数本身在真实快拍上做过三式对拍（`24 real RX snapshots, 3 candidates: max |FFT score - direct phase sum| = 1.1102230246251565e-16`），故"score 实现有 bug 导致全体 1.0"这一解释已被排除；但切片未给出每个排列的分数分布，只有 max/并列数。

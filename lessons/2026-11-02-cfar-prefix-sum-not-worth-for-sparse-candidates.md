---
id: cfar-prefix-sum-not-worth-for-sparse-candidates
type: lesson
status: candidate
scope: global
domain: radar-dsp
tags: [cfar, 前缀和, 滑窗求和, 复杂度, 设计取舍, 噪声估计]
triggers:
  - "给 CFAR 噪声估计选实现：整行/整帧前缀和（任意窗口 O(1)）还是候选单元处直接求和"
  - "设计稿里写上「前缀和把任意窗口和降到 O(1)」，准备据此实现"
  - "要在每行 N 个单元上预处理、但真正需要窗口和的只有稀疏候选点"
  - "评审滑窗类算法（CFAR/局部均值/纹理）的复杂度论证，怀疑预处理被算漏了"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:1740d764-15ad-4a03-8df0-f6490be3fb0a
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [cfar-window-sum-must-accumulate-double]
---

# CFAR 噪声和别默认用前缀和：候选稀疏时直接求和更省

## 主张

CFAR 只在**已经过门限筛选的稀疏候选单元**上算参考窗噪声和时，整行前缀和是负优化：前缀和要先对 N 个单元做一遍 O(N) 预处理，而直接求和只需「候选数 × 每维 2W 次加法」。只有当需要枚举/查询**大量**窗口（密集滑窗、整图局部均值）时，前缀和的 O(1) 任意窗口才划算。设计稿 v0.1 的「前缀和 + S[b]-S[a]」方案在对照参考实现后已被改成候选单元直接求和。

## 证据（session 1740d764 切片，命令 ↔ 结果）

- 设计章里对这次改写的记录（`rg` 命中原文）：
  `$ cd libmmw && rg -n '前缀和|Prefix|O\(1\)' docs/design/chapters/*.tex`
  ↳ `ch05_l2_detect.tex:57: 噪声和在候选单元处对参考窗口\textbf{直接求和}（每维 $2W$ 次加法）。v0.1 初稿曾建议用前缀和 $S[i]=\sum_{j<i}P[j]$ 以 $S[b]-S[a]$ 求任意窗口和 ...`
- 同一次改动落在提交里：
  ↳ `11abfbd docs: 吸收 algommw/core 参考设计；CFAR 改为候选单元直接求和；插值与 TDM 小数补偿 ...`

（本条是设计取舍记录，不是 benchmark：切片里没有两种实现的实测耗时对比，故 `verified_by: human`。代价对比来自上面原文给出的算式：直接求和每维 2W 次加法 × 候选数，前缀和是对全行 N 个单元的一次预处理。）

## 为什么

前缀和把「重复查询同一数组的不同区间」的代价摊到预处理上，收益随查询数增长；CFAR 的候选点通常在千分之一量级（Pfa 决定），一次扫描里查询数远小于 N，预处理成本收不回来，还多占一行/一帧的临时缓冲和一次写回。直接求和的代价有明确上界（候选稀疏），且天然局部、可向量化、不需要额外内存。

## 边界 / 反例

- 候选密集（低门限、强杂波区、或门限前就要整图噪声图）时，查询数接近 N·窗口数，前缀和重新占优。
- 需要**任意**区间和（窗口长度可变、二维矩形和不规则邻域）时，没有直接求和的替代，前缀和/积分图仍是唯一选择。
- 二维情况要按维分别评估：range 维 2W、doppler 维 2W 的成本不同，混算时按最贵的一维定。
- 数值上两种方案都要用 double 累加（见 `cfar-window-sum-must-accumulate-double`），别把精度问题误归因成本条的性能取舍。

---
id: oracle-diff-must-assert-shape-not-just-maxdiff
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [对拍, numpy, shape, broadcast, 真值, pytest, oracle]
triggers:
  - "拿 MATLAB .mat 真值逐值对拍移植实现，判据只写了 max(abs(a-b)) < tol"
  - "对拍输出 max 0.0 就准备宣布等价（失败信号：形状其实不同）"
  - "移植函数返回 (1,N) 而真值是 (N,)，下游取 result[0] / len() 行为变了"
  - "写 oracle 对拍脚本/回归断言，要决定断言里要不要带 shape"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5ee5-73b6-b1a4-41763f6e520e
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, dual-impl-cross-check-tolerance-grid-anchored]
---

# 对拍真值必须同时断言 shape：形状不同时 `max|Δ|` 仍可能是 0.0

## 主张

用 `.mat` 真值逐值对拍移植实现时，断言里要**同时**比较形状与数值，
（`assert a.shape == e.shape` 后，或至少 `if a.shape != e.shape: fail`）并且把 `a.shape / e.shape`
和 `max|Δ|` 一起打印。只写 `max(np.abs(a - b)) < tol` 会在形状不一致时静默通过。

## 为什么

`(1, N)` 与 `(N,)` 在减法时被 numpy 广播成 `(1, N)`，值相等时 `max|Δ|` 恰好是 `0.0`——
数值判据全绿，但返回的是二维行向量。下游 `result[0]`、`len(result)`、`for x in result`
的行为都会变（少一层/多一层索引），而测试说"等价"。

本次会话实测到的就是这种组合：`ddm_band1 actual (1, 9) expected (9,) max 0.0`、
`ddm_band2 actual (1, 9) expected (9,) max 0.0`——只有因为脚本顺手打印了形状，维度差一才暴露。

## 边界 / 反例

- 反过来，形状不同也可能造出**假失败**：`(N, 1)` 减 `(N,)` 广播成 `(N, N)`，max 差被放大到无意义的大数，
  此时容易误判成算法错（本次另一例 `ddm_seam shapes (2, 9) (2, 9) max 1200000.0` 是真差异，
  判断依据是形状相同、max 差巨大）。
- 形状对齐后仍要分开看数值：`clip8_mode1 shapes (490, 9) (490, 9) max 2.842e-14` 才是"形状对 + 机器精度内相等"。
- 输出是**检测点列表**且顺序不保证时，形状+逐值比较不成立，要按行集合对账（本次用
  `(86, 9) (86, 9) extras set() missing set()`）；这是另一条判据，不能和逐值对拍混用。

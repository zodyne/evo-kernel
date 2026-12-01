---
id: cfar-window-sum-must-accumulate-double
type: lesson
status: candidate
scope: global
domain: dsp
tags: [cfar, float, double, 数值精度, dsp, 前缀和]
triggers:
  - "写 CFAR/滑窗噪声估计的求和或前缀和"
  - "强目标旁边的虚警/漏检，想归因到算法而不是数值精度（失败信号）"
  - "在 float 数据上用前缀和/累积和实现滑动窗口"
  - "为 DSP 内核选累加器类型（float vs double vs 整数）"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [two-dim-cfar-pfa-is-not-pfa-squared]
---

# CA-CFAR 的窗口和用 float 累加会被强目标吃掉，必须用 double

## 主张

强目标（如 1e14 量级）之后，用 float 前缀和算出的 8 单元窗口和相对误差实测为 100%（float=1，double=5.83e-09）；CFAR 的参考单元求和/前缀和一律用 double（定点链用整数）累加，float 只用来存数据。

## 为什么

float 只有约 7 位十进制有效数字，前缀和在大数上加小数会直接丢掉低位；强目标附近几个单元的噪声估计被污染，门限随之为错，产生虚警/漏检。改成 double 后同一探针的相对误差回到 5.8e-9 量级。

## 证据（切片命令 ↔ 结果）

- 探针 `docs/probe/numeric/prefix_cancel.cpp`（「CA-CFAR noise estimate via prefix sums: float vs double accumulation next to a strong target」）输出：`max relative error of 8-cell window sum after a 1e14 target: float=1 double=5.83e-09`。
- 结论写入 `docs/02-cpp17-for-dsp.md` §3.3 与 §0：「实测：强目标之后，float 前缀和算出的 8 单元窗口和，相对误差是 100%。CFAR 的累加一律用 double。」

## 边界

- 若数据本身是定点整数（如本次 log2 Q8 检测链），累加在整数域做即可，不需要 double；本条针对浮点数据链的滑窗/前缀和。
- 误差量级取决于目标动态范围；1e14 是本次探针的极端值，「float 会丢窗口和」的性质不随数值改变。

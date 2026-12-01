---
id: performance-fixed-vs-perpoint-by-mode-subtraction
type: lesson
status: candidate
scope: global
domain: performance-profiling
tags: [benchmark, fixed-overhead, per-point-cost, subtraction, memset, embedded]
triggers:
  - "嵌入式算法的帧耗时随输入点数变化，想拆固定开销和每点开销"
  - "只有整帧 benchmark，不知道时间花在点云生成还是后续跟踪（失败信号）"
  - "怀疑每帧 memset/清表是瓶颈，准备凭代码大小直接下结论"
  - "需要区分空帧、非空帧和完整处理路径的固定成本"
  - "优化后要报告固定项与每点斜率，而不是只报平均耗时"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [ablation-replace-to-measure-function-share, timing-claim-needs-pointwise-reconcile]
---

# 用同一批帧的“只跑点云”和“完整路径”相减，再单独测清表，才能定位固定开销

## 主张

要拆嵌入式逐帧耗时，先对同一批输入分别跑只到点云生成的模式和完整模式，对每帧对齐后用 `full - cloud` 得到后续阶段（例如跟踪）的代价；再单独测可疑的固定操作（例如 `memset`），不要把回归截距直接当成某个函数的耗时。这样既能得到固定项/每点斜率，也能验证固定项的来源。

## 证据（会话切片中的命令 ↔ 结果）

- `radar_sim` 对 8,957 帧、50,005 输入点做线性拟合：新库 cloud 为 `1054.6 µs 固定 + 13.8 µs × 输入点数`，新库 full 为 `1167.4 µs 固定 + 36.4 µs × 输入点数`。
- 同批帧逐帧相减：`full−cloud` 平均 239 µs；点云非空 5,852 帧平均 360 µs，点云为空 3,105 帧平均 12 µs；这把跟踪实际执行与跳过的情况分开了。
- 独立板上探针测 2 MiB `memset` 平均 1,053 µs、只清 16 项 0.043 µs；它与 cloud 回归固定项 1,054.6 µs 吻合，支持固定项归因。

## 边界

- 两种模式必须使用同一帧序和同一输入；不同数据集的平均值相减不能归因到某个阶段。
- 回归截距只是待验证的线索，仍需单独探针或源码路径核对；空帧、缓存、调度和频率变化可能让截距不稳定。
- `full−cloud` 只能表示两模式间新增路径的代价，不等于其中任意单个函数的精确成本。

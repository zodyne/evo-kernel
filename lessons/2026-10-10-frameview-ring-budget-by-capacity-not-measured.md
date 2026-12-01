---
id: frameview-ring-budget-by-capacity-not-measured
type: lesson
status: candidate
scope: global
domain: memory-budget
tags: [radar-viz, frame-cache, memory-budget, capacity-limits, replay]
triggers:
  - "给雷达/信号回放工作台设计 N 帧（如 2000 帧）环形缓存，要报内存预算"
  - "按当前实测数据集规模估算帧缓存内存，准备写进方案（失败信号：没按编译期 MAX 容量算）"
  - "方案里沿用旧实现的『cache 每帧约 XX KB』注释外推总内存"
  - "核算 afm761 / sr61 的 FrameView 或 DVR 回放预算，只报按实测规模缩水后的数字（失败信号）"
  - "评审回放工作台方案时发现帧缓存预算与结构体逐字段求和的量级对不上（失败信号）"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-df87-7184-a4b7-4bc770f4e7ca
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [lesson-2026-09-18-frame-scrub-bounded-cache-plus-live-edge, cache-estimate-vs-measured-rss-tolerance]
---

# FrameView 环形缓存预算：按编译期 MAX 容量逐字段求和，不能按实测规模外推

## 主张

雷达回放工作台的帧缓存环（FrameView，`_CACHE_FRAMES = 2000`）内存预算必须按**编译期 MAX 容量**逐字段求和报上界：afm761 为 276,256 B/帧（269.8 KiB）× 2000 = 552.5 MB（526.9 MiB），sr61 为 214.4 MiB；即使按实测数据规模（N=48、M=8、nr=384、nd=128）全 f32 也有 211,680 B/帧 × 2000 = 403.7 MiB。只报按实测规模缩水后的数字，会漏配约 120 MiB。

## 为什么

运行期帧尺寸可以在编译期上限内浮动，按"当前采集件刚好多大"算得到的是下界；2000 帧把每帧的差放大 2000 倍，且这还没算旧实现注释口径与 FrameView 内容集不同的风险。预算进入方案（PLAN §12.2 这类章节）后会被当作分配依据，少算的部分不会有人事后补。

## 证据（切片命令 ↔ 结果）

- `radar_viz/ui/workbench.py`：`57:_CACHE_FRAMES = 2000`；`436: # …cache 每帧约 40KB(RD 图占大头)`。
- 按 MAX 容量逐字段求和（det/fld/vel/trk/rd/sp 各自 `N×元素宽`）↳ `afm761 max per-frame 276,256 B = 269.8 KiB ; x2000 = 552.5 MB ( 526.9 MiB)`。
- 按实测规模（N=48, M=8, nr=384, nd=128）另一口径 ↳ `full f32 211,680 B/frame x2000 = 403.7 MiB`。
- 末条 assistant：`The 2000-frame FrameView ring is 526.9 MiB on afm761 (214.4 MiB on sr61) at hard capacities — and ~400 MiB even sized to measured data.`

## 边界 / 反例

- 旧 Python 工作台注释的 `40 KB/帧` 与本条 FrameView 容量口径**不是同一对象/内容集**（本条含 det/fld/vel/trk/rd/sp 全量数组），不能拿它换算或外推；它只能提醒"别沿用旧注释"。
- 本条只锚定 full-f32 与 MAX 两个数字；切片截断了 `RD i8, spectra f32` 分支的精确值，不引用。
- 若运行期能硬保证某维度永不超过更小的配置，按该配置算才对——判据是"这个维度运行期能否到达 MAX"。
- 本条只给预算口径与量级，未证明 PLAN §12.2 原预算数字是多少（不在切片内）。

## 失败信号（未来命中即该想起本条）

- 回放缓存预算 = 实测均值 × 帧数，没有列出编译期 MAX 的逐字段求和。
- 预算里出现旧实现注释的"每帧约 XX KB"，且没有与新口径的每帧量级做对照。
- 方案写 2000 帧缓存"几十 MB"，而结构体逐字段求和是几百 MB。

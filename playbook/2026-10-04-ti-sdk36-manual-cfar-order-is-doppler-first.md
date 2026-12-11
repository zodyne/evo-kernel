---
id: ti-sdk36-manual-cfar-order-is-doppler-first
type: lesson
status: validated
scope: global
domain: radar-signal
tags: [ti, mmwave-sdk, cfar, 手册勘误, doppler]
triggers:
  - "按 TI mmWave SDK 3.6 算法手册实现/核对二维 CFAR 的处理顺序"
  - "设计 CFAR 流水线时决定先 range 维还是先 doppler 维"
  - "手册描述与实际源码/实机行为不一致（失败信号）"
  - "移植 cfarCadB_SOGO / cfarcaprocdsp 调用链"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
---

# TI SDK 3.6 手册写 CFAR「先 range 维」，实际 cfarcaprocdsp.c 是 doppler 域先行

## 主张

TI mmWave SDK 3.6 算法手册在 CFAR 章节写「先对每条 Doppler 线做 range 维 CFAR，再对每个 range bin 做 Doppler 维」，但 `cfarcaprocdsp.c` 实际是 doppler 域 CFAR 先行（逐 range 线处理）；照手册挂维度顺序会把两维修正挂反。

## 为什么

手册正文与 SDK 源码不一致属于勘误级事实（该手册自己的勘误表 E1 也列了这条）。二维顺序影响门限、聚峰与后续检测矩阵的形状，实现前必须以源码为准，手册只作导读。

## 证据（切片命令 ↔ 结果）

- 手册 `04_CFAR恒虚警检测.md:6948` 勘误表 E1：「『先对每条 Doppler 线做 range 维 CFAR…再对每个 range bin 做 Doppler 维 CFAR』… **实际顺序相反**：①doppler 域 CFAR 先行——逐 range…」。
- 会话内直接读手册引用的源码段 `cfarcaprocdsp.c:665-784、802-943`，确认该顺序后写进 `docs/07-log2-numerics.md`（文件头「手册有三处不准确」）。
- 同章另一处勘误：`04:6983` 说明这套配置下聚峰只在多普勒方向做 1×3 修剪（不是手册正文暗示的 3×3）。

## 边界

- 本条只钉「维度顺序」这一条勘误；同一手册还有门限换算（E5）、聚峰方案分派（E7）等其它勘误，按需逐条对源码。
- 结论针对 SDK <ip>-LTS 的「纯软件版」算法手册快照；换 SDK 版本需重新核对。

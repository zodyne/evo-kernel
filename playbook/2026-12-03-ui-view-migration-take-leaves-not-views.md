---
id: ui-view-migration-take-leaves-not-views
type: lesson
status: validated
scope: project:algommw
domain: ui-migration
tags: [ui-migration, reuse-boundary, code-recon, algommw]
triggers:
  - "被要求列出 algommw 里『可独立迁移到 AFM761 实时串口查看器』的视图/UI 候选（无航迹、无 ADC/raw-FFT、无处理链）"
  - "打算把 PointCloudView / ProjectionView 整类复制到新宿主查看器"
  - "评估某个 UI 视图能否 standalone 复用，手上只有类名、文件位置和体量"
  - "拷完视图才发现要连带搬数据源/历史/选中态/主题资源（失败信号：新宿主里 import 一串宿主侧模块才跑得起来）"
  - "需要给出『窄复用面』清单：主题、资源文件、小控件"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a239ec-989d-7040-bfb4-b83b68b56e94
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [algommw-viz-frame-pure-data-model, qt-ui-readonly-recon-anchored-grep, algommw-ui-probes-offscreen-sentinel]
---

# 搬 algommw 的 UI：可复用单元是主题 + 小控件，两个大视图都不是 standalone

## 主张

在「把 algommw 的部分视图/UI 迁到 AFM761 实时串口查看器」这类任务里，最像成品的两个候选——`PointCloudView` 与 `ProjectionView`——**都不是 standalone 的**，不能整类拷走；可复用的面收在**主题与资源 + 小控件**，大视图只能**抽取其中的雷达帧渲染与历史逻辑**，在新宿主里重写。报价迁移方案时若把这两个类当成可复制单元，方案的第一版就是错的。

## 为什么

「standalone」是**依赖面**判定，不是文件/类的形状判定：类名独立、文件独立、体量合适都不说明它能脱离原宿主的数据供给与状态（历史散点、选中态、主题/QSS、数据源句柄）。大视图恰恰是把这些跨层依赖都堆在一起的那一层，所以越是「完整的视图」，越不可复制；可复制的反而是无状态叶子——主题、资源、小控件。

## 证据（本会话，强度有限）

- 首条 user 的任务范围：「Medium read-only in explicitly referenced /Users/zodyne/Dev/algommw only. Locate current standalone candidates for view/UI migration to AFM761 live serial viewer … Identify narrow reuse choices and their imports; concrete paths and line anchors.」（切片截断）
- 末条 assistant 的结论：「**Recommended migration: take the theme and small controls, then extract the radar-frame rendering and history logic.** Neither `PointCloudView` nor `ProjectionView` is standalone as written. I inspec…」（切片截断）
- 该结论来自对被审仓库源码的检视，但切片里**没有**支撑它的命令/输出（切片内只有两条 `git -C /Users/zodyne/Dev/algommw status/log` 的基线命令，与视图依赖无关），故 `verified_by: human`。补强时应在提案/条目里贴出两个视图类的 import 与构造函数依赖。

## 反例 / 边界

- 若某视图只依赖 `python/viz/frame.py` 那种纯数据模型（见 `algommw-viz-frame-pure-data-model`），它就是可整类搬的；判据是**依赖集是否全在纯数据侧**，不是视图大小。
- 「抽取渲染 + 历史逻辑」不等于「先拷过去再删」：拷进新宿主后要删的引用比要写的重接代码多，等于重写两遍。
- 本条只覆盖 algommw → 新查看器的只读评估场景；未见迁移实施结果，无法断言抽取后的工作量估计。

## 失败信号（未来命中即该想起本条）

- 迁移方案里写着「复制 PointCloudView.py / ProjectionView.py 到新仓」，没有对应的依赖清单。
- 被要求给「窄复用面」清单时，列出来的是视图类而不是主题/资源/小控件。
- 拷完视图后第一件事是给新宿主补一堆原仓的模块路径。

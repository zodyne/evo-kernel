---
id: algommw-viz-frame-pure-data-model
type: fact
status: validated
scope: project:algommw
domain: codebase-map
tags: [python, viz, frame, data-model, dependency-direction]
triggers:
  - "给 algommw 的 python/viz/frame.py 加字段或改数据模型，想确认谁依赖它"
  - "改 pipeline/saver/ui 的数据口径，考虑把线程/队列/Qt 相关逻辑放进 frame.py（失败信号：破坏共享数据模型边界）"
  - "找一帧数据在产出/显示/落盘三方之间的共同口径定义在哪"
  - "给显示或落盘新写一个消费方，不想各自复制一份帧字段定义"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4f8f7e80-e05d-40fa-a485-de6f7a83aa55
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
---

# python/viz/frame.py 是处理/显示/落盘共享的纯数据模型：只放数据与纯换算，不碰线程/队列/Qt

## 主张（一句话）

`python/viz/frame.py` 是处理线程产出、显示与落盘线程消费的帧数据模型；约定只放数据与纯换算、不碰线程/队列/Qt，`pipeline`（生产）、`saver`（落盘）与 `ui/`（显示）都依赖它，它不依赖它们。

## 为什么

把共同口径收在依赖图底层（纯数据 + 纯换算），生产/落盘/显示三方才能各自独立演进，且处理与落盘线程不被 Qt/线程依赖污染；若把线程/队列/Qt 塞进 frame.py，依赖方向反转、可复用性被破坏。

## 证据（切片命令 ↔ 结果）

- `cat python/viz/frame.py` 输出模块 docstring：`一帧的数据模型 —— 处理线程产出、显示与落盘线程消费的共同口径。 只放数据与纯换算,不碰线程/队列/Qt:pipeline(生产)、saver(落盘)与 ui/(显示) 都依赖它,它不依赖它们。`

## 边界 / 反例

- 该约定来自模块 docstring 自述（同次侦察还读了 `python/binding/paths.py`、`ingest.py`、`dtypes.py`）；本次会话未对依赖方向做编译/运行验证，改代码前仍应实际核对 import 关系。
- 「只放数据与纯换算」不代表可以随意膨胀字段：新增字段前先确认它确实是三方共享口径，而非某一消费方的私有派生量。

---
id: docs-code-blocks-verbatim-vs-compiled-sketch
type: lesson
status: candidate
scope: global
domain: docs
tags: [docs, code-excerpt, verification, sketch, drift]
triggers:
  - "设计文档里嵌大段 C++ 代码片段，要保证与实现一致"
  - "改了可编译草图或文档其中一边（失败信号：核对脚本报 NOT FOUND）"
  - "要审阅文档里的接口是否真的能编译"
  - "搭建文档代码与实现同步的检查脚本"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
---

# 文档代码块要与可编译草图逐字一致，并用脚本核对

## 主张

文档里的 C++ 片段要与一份可编译草图逐字一致，并用脚本（verify_excerpts.py）核对；草图或文档任一改动后不重跑核对，片段就会漂移。核对失败会直接报 `NOT FOUND` 并给出首个不一致位置。

## 为什么

「能编译」与「和文档一致」是两件事：check.sh 保证草图本身可编译可运行，verify_excerpts.py 保证文档里的每个代码块都能在草图中逐字找到。任一侧改动后不同步，文档就悄悄过期；逐字核对把漂移变成一条明确报错。

## 证据（切片命令 ↔ 结果）

- `python3 docs/sketch/verify_excerpts.py` 在草图改动后输出：`block 1: NOT FOUND ('MMW_NODISCARD inline status cfar_q8_1d(span<const log2_q8> x,')   first diff at sketch line 257: ...`。
- 用 resync 脚本把文档块替换为草图原文后重跑：`block 0: 16 lines verbatim at 75-90  block 1: 40 lines verbatim at 248-287  block 2: 23 lines verbatim at 613-635 ...`，全部通过。
- 同日 `docs/sketch/check.sh` 保证草图在 host + 容器四个工具链下 build/run 通过（host c++17 build/run OK、A/B/T 交叉编译 OK）。

## 边界

- 适用于「文档片段来自一份集中草图」的写法；片段分散、无法对应单一可编译文件时，需要另设锚点（本项目的 04 §15 有「概念与草图行号对照」表作为补充）。
- 核对脚本只保证逐字一致，不保证片段自身语义正确；语义仍靠草图的自检与测试。

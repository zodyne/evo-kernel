---
id: tracker-stale-output-on-empty-frames
type: lesson
status: candidate
scope: global
domain: radar-tracking
tags: [tracker, empty-frame, stale-output, integration, point-cloud]
triggers:
  - "点云帧大量为空时，用跟踪库输出统计航迹数/航迹寿命/存活帧数"
  - "空点云帧上跟踪输出没有变化，航迹位置与 age 跟上一帧完全相同（失败信号：把复制品当新结果）"
  - "集成只在非空输入推进的黑盒跟踪器，要决定空帧是否必须步进"
  - "跟踪输出没有 stale 标记，下游把上一帧结果当成当前航迹"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [cross-environment-reconcile-by-output-layer, suc221-marginal-points-support-track-continuity]
---

# 空点云帧上的跟踪输出是上一帧的复本，统计前必须排除 stale 帧

## 主张

当输入点云存在大量空帧、而跟踪库只在非空帧推进时，空帧仍会返回上一非空帧的航迹结果（ID、位置、age 全部不变）。这些帧是复制品，不是当前时刻的观测；必须在输出里标 stale 并让下游统计排除，或者让跟踪器对每个输入帧都推进一次。否则航迹帧数、寿命、存在率都会被空帧灌水。

## 为什么

空帧不代表目标消失，但如果跟踪器对空输入没有「不更新」契约，它会继续把旧航迹原样递出。下游若按「有航迹输出的帧就是有效观测」统计，会把同一帧结果重复计数。本次数据里空帧占三分之一，重复量级足以改变航迹寿命和存在率的结论。

## 证据（会话切片中的命令 ↔ 结果）

- 代码注释（`radar_sim.c:29`）：`IALG_getOrionOutput 给出的还是上一个非空帧的结果。这种帧在 tracks.csv 里标 stale = 1，别当成当前航迹。`
- 0914 录制（8,957 帧）分析输出：`== 当前(空帧不推进) 航迹ID数 27 有航迹的帧 7894 空点云帧 3105（其中有航迹输出 2298） 空点云帧里与上一帧同ID航迹：位置变了 0，位置没变 3001；age 增长 0，不变 3001`。
- 同录制的旧库统计：`空点云帧 3105（34.7%）；过期帧(航迹 id/age 与上一帧完全相同) 2298`，对应 run 头部 `跟踪过期帧 2298`。
- 换用每帧步进的跟踪库（1.0.12，提交信息 `每帧步进跟踪器、滤波器预热`）后，同一录制与另一段 2,504 帧录制的 run 头部均为 `跟踪过期帧 0`。

## 边界

- 这条只说明「空帧输出不可当新观测」；它不判断跟踪器该在空帧推进还是没有更新的语义，选择哪种要对齐下游契约。
- 换成每帧推进后 stale 归零，但航迹段长、ID 分配和滤波预热行为会变，需要重新做跨环境/逐帧对账，不能只看 stale 计数。
- 空帧比例、航迹输出是否为空因数据集而异；统计脚本应对 `stale` 列显式过滤，而不是以「点云空」推断。

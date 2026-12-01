---
id: moving-target-range-at-frame-reference-time
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-simulation
tags: [radar, simulation, truth-alignment, reference-time, validation]
triggers:
  - "多 chirp/多帧仿真里用真值距离校验运动目标的测距精度"
  - "运动目标 r_est 与真值差 v·Δt 量级的固定偏差（失败信号：偏差随速度线性增长、静止目标却对得上）"
  - "定义帧参考时刻，或写距离-速度观测方程时 R 取哪一时刻"
  - "场景真值表导出时要把目标位置换算到 t_ref"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:644ccb0a-4a5b-4a9f-893b-5eac3339d697
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [lesson-2026-09-26-ccm-coupling-doc-repro]
---

# 多 chirp 帧运动目标测距要在帧参考时刻 t_ref 对齐

## 主张

多 chirp 一帧内目标在动，R 必须定义在帧参考时刻 t_ref（估计器、真值表、观测方程同一口径）。拿 chirp 0 时刻的距离当真值会引入 v·ref_offset 的系统偏差：本波形 ref_offset≈0.01075 s，v=33 m/s 时 truth@t_ref=80.3549 m 而 r@t0=80.0 m（差 0.355 m ≈ v·ref_offset），带 v·ref_offset 项的解算值 80.3319 m 才与真值同量级。

## 证据（命令 ↔ 结果）

- 探针：`ref_offset_s 0.010754516666666667 -> v*ref_offset coeff 0.0108 v33: r_est 80.3319 truth@t_ref 80.3549 r@t0 80.0`。
- `ccm_radar.processing.ccm_decouple` 的观测方程注明「R 取帧参考时刻的距离」，`scene.py` 的目标/真值接口按同一口径取值。
- 改动后回归：`python3 -m pytest -q tests test_ccm_ddm_sim.py` → 35 passed。

## 反例 / 边界

- 静态目标（v=0）永远对得上，不能用它证明口径正确。
- 若真值与估计都以 t0 对齐，则不会出现该偏差；问题只在两端口径不一致时。
- 偏差随速度线性变化、随 ref_offset（约半帧）变化；帧周期改了要重算。

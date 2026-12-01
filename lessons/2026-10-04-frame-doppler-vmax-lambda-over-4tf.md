---
id: frame-doppler-vmax-lambda-over-4tf
type: lesson
status: candidate
scope: global
domain: radar-signal
tags: [doppler, vmax, 无模糊速度, 帧周期, fmcw, 水位雷达, 速度模糊]
triggers:
  - "给毫米波雷达选测速的时间基线（帧内 chirp 间 vs 帧间/帧周期），或评估 500ms 级长帧间隔能否用于测速"
  - "要算某条时间基线的最大不模糊速度 v_max，准备写 λ/(4T) 类公式"
  - "为慢速目标（水位/液位/表面微动）设计帧结构，想拉长帧间隔（失败信号：没先算该基线的 v_max 天花板）"
  - "实测速度与预期差整数倍或出现折叠，怀疑时间基线选错"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c4e93125-bd1c-4c7c-bcb2-bd4ec9e2edfb
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [doppler-velocity-sign-receding-negative, bpm-vmax-folding-window-lambda-over-2tc, fmcw-interframe-phase-absolute-time-axis]
---

# 帧间相位差测速的无模糊上限是 λ/(4·Tf)，与时间基线成反比

## 主张

用相位差测速时，无模糊速度上限 `v_max = λ/(4·T)`，T 是参与差分的时间基线。60.18 GHz（λ=4.9851 mm）本次速算：帧内 chirp 间（Tc=102.4 µs）`v_max=12.171 m/s`；帧间（Tf=500 ms）只剩 `2.4925 mm/s` —— 基线拉长约 4883×，无模糊范围同比例缩小。选帧结构/测速基线前，必须先把该基线的 v_max 算出来。

## 为什么

拉长帧间隔常被当成「慢目标测得更稳」的手段，但相位的无模糊窗口随基线拉长而塌缩：一旦目标真实径向速度超出该窗口就会折叠（这正是 v_max 的含义），长基线的读数并不可信。需要覆盖更大速度范围时，应改用毫秒级的帧内 chirp 间基线，而不是百毫秒级的帧间基线。

## 证据（切片命令 ↔ 结果）

- 命令（WTR10 仓库内 python3 速算）：`c=3e8; fc=60.1798e9; lam=c/fc; Tc=102.4e-6; Tf=0.5`，打印 `lambda` 与两条 `v_max`。
- 结果：`lambda = 4.9851 mm`；`v_max(chirp-to-chirp, Tc=102.4us) = 12.171 m/s`；`v_max(frame-to-frame, 500ms) = 2.4925 mm/s`（原输出该行后带 `<--` 标注）。
- 数值自洽：λ/4 = 1.2463 mm，分别除以 Tc=102.4 µs / Tf=0.5 s 得 12.171 m/s / 2.4925 mm/s。

## 边界

- 本条只给「相位差测速」的无模糊上限公式与这两个数值；未做端到端实测，也未验证该 60GHz/500ms 波形是否真的用于测速链路（该评估是本会话的任务背景）。
- 与 BPM 的折叠窗口不是一回事：BPM 的折叠/解模糊窗口是 `2·v_max = λ/(2·Tc)`（见 related `bpm-vmax-folding-window-lambda-over-2tc`）；本条讲的是把 Tf 当基线时的 λ/(4·Tf) 口径。
- 参数取自本会话 WTR10 速算（fc=60.1798 GHz、Tc=102.4 µs、Tf=0.5 s），换波形只换数值，公式不变。

---
id: ccm-chirp-mode-decoding-mismatch
type: bullet
status: validated
scope: global
domain: radar-ccm
tags: [ccm, 解调, chirp_mode, 代码坑]
triggers:
  - "CCM 仿真的速度解出来明显偏大（v=3 解成 27.2 m/s 这类）"
  - "改了 chirp_mode 只有 doa 生效，处理链其它段没跟着改"
  - "B 帧定载频但解调仍按 Δf 走（失败信号：只有静止目标对得上）"
  - "怀疑某段处理没读 chirp_mode"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-07-17-37-774-lp8n
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [awr2x44p-ccm-firmware-constraints, ccm-velocity-range-equivalence-and-low-speed-blindzone]
---

# CCM 代码坑：RadarConfig.chirp_mode!=0 时仿真 B 帧按定载频发，但 process_frame/解耦仍按 Δf 解，速度直接解错

ccm 代码坑：RadarConfig.chirp_mode!=0 时仿真 B 帧定载频，但 process_frame/解耦仍按 Δf 解（v=3→解成 27.2 m/s）；只有 doa 认 chirp_mode。

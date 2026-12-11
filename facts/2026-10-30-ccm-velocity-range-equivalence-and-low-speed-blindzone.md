---
id: ccm-velocity-range-equivalence-and-low-speed-blindzone
type: fact
status: validated
scope: global
domain: radar-ccm
tags: [ccm, 步进载频, 低速盲区, 距离速度耦合]
triggers:
  - "评估 CCM / 步进载频体制的低速盲区"
  - "运动目标与静止点落在同一距离列（失败信号：把静止杂波当目标）"
  - "想用换 PRF 解决 CCM 的距离-速度耦合"
  - "算 CCM 的 v 与 R 换算系数 s"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-07-17-37-737-a8mh
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [ccm-static-moving-separation-by-reverse-step-cancel, ccm-range-resolution-measurement-protocol]
---

# CCM 单帧慢时间里速度与距离等价：s=Δf·PRF/fc≈0.4535 (m/s)/m，低速盲区约为 FMCW 的 5 倍

ccm/CCM：单帧 CCM 慢时间里 v 与距离等价，s=Δf·PRF/fc=0.4535 (m/s)/m；运动目标(R,v)与 R+v/s 处静止点同列，仅隔粗距离→低速盲区约 5 倍于 FMCW（仿真 SCR：0.3 m/s 时 CCM 5 dB vs FMCW 69 dB）。A/B 帧取 Δf_B=0 可解；换 PRF 只改 s 的 12.5%，不解决。

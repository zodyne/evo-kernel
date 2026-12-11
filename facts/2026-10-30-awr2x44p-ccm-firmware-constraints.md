---
id: awr2x44p-ccm-firmware-constraints
type: fact
status: validated
scope: global
domain: radar-ccm
tags: [awr2x44p, ccm, 固件约束, advchirp, ddma]
triggers:
  - "在 AWR2x44P 上配置逐 chirp 步进载频（CCM）"
  - "768 chirp 的 Δf 取值算到了 450 MHz 窗口之外"
  - "打开 advChirp 之后 DDMA 相位码怎么下（失败信号：还在用 rlRfSetPhaseShiftConfig）"
  - "纠结要不要在解调前逐距离 bin 补偿 CCM 的整体频移 αR"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-08-55-12-385-2e6c
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [ccm-chirp-mode-decoding-mismatch, ccm-static-moving-separation-by-reverse-step-cancel]
---

# AWR2x44P 做 CCM 的三条固件约束：450 MHz 起始频率窗口、advChirp 后禁用旧相移配置、6 子带 absorb 掉 αR

AWR2x44P CCM：①起始频率逐 chirp 抖动（delta+LUT 累加）超过 450 MHz 或为负时，固件会改写 profile 起始频率、且需丢 burst 首 chirp（ICD p.198/204），768 chirp 要留在 450 MHz 内 Δf≤0.585 MHz；②高级 chirp 打开后禁用旧的 rlRfSetPhaseShiftConfig，DDMA 相位码须改走 advChirp TX0-3 phase LUT；③6 子带（4TX+2 空带）循环度量的 DDMA 解调会把 CCM 的整体频移 αR 吸收进 maxSubBand，不需要在解调前逐距离 bin 补偿（固件 CCM 设计 v0.2 §3.2 的结论不成立）。车载方案：SF0 不步进 FMCW 管动目标，SF1 步进 CCM 管静止场景 + 快慢 PRI 点级 CRT。

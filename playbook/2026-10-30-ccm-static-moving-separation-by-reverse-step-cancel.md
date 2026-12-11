---
id: ccm-static-moving-separation-by-reverse-step-cancel
type: bullet
status: validated
scope: global
domain: radar-ccm
tags: [ccm, 静动分离, 倒序步进, ddma]
triggers:
  - "CCM 静止杂波压不下去，或对消后速度响应出现梳状凹口"
  - "想提高 CCM 静/动分离的 SCR，但线性步进重访间隔太短"
  - "同序对消后某些速度掉 10 dB 以上"
  - "动目标在对消后出现 ±v 两份副本，需要定符号"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-08-14-52-529-hkl1
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [ccm-velocity-range-equivalence-and-low-speed-blindzone, ccm-velocity-error-is-pure-shift-not-defocus]
---

# CCM 静/动分离靠「同一频点在不同时刻的重访」：雷达静止时用倒序步进逐频点对消 A−rev(B)，可避免梳状盲速

CCM 静/动分离的本质：静止回波只依赖瞬时载频 f=fc+mΔf+k·t，分辨静/动靠同一频点在不同时刻的重访；线性步进每个频点只被连续 B_FMCW/Δf≈153 个 chirp（4.3 ms）覆盖→λ/(2T)=0.45 m/s=s·ΔR_coarse。雷达静止时 B 帧用倒序步进（同一频点集合，DDMA 符号取反）逐频点对消 A−rev(B)：重访间隔 48.5–91.5 ms 且随频率变化，无梳状盲速（同序对消 10% 速度掉 10 dB 以上），SCR≈A 单帧+(−20lg|帧间漂移|)；代价是动目标出现 ±v 两份副本需定符号。仿真脚本 scratchpad probe_ab_better*.py（2026-10-30）。

---
id: ccm-velocity-error-is-pure-shift-not-defocus
type: bullet
status: validated
scope: global
domain: radar-ccm
tags: [ccm, 自聚焦, 速度误差, 耦合像]
triggers:
  - "用锐度/对比度自聚焦判断 CCM 速度补偿对不对（失败信号：一直「收敛」但距离偏）"
  - "CCM 细距离像里出现同 range bin 不同速度的耦合像"
  - "要补偿速度误差 δv，想知道会造成什么形状的失真"
  - "κ=f·PRI/Δf 该取多少"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-16-59-51-416-4eh1
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [ccm-static-moving-separation-by-reverse-step-cancel]
---

# 步进载频（CCM）的补偿速度误差只产生纯平移 δR=κ·δv，不散焦 —— 锐度自聚焦看不出，耦合像要显式判别

步进载频（CCM）细距离：补偿速度误差 δv 只产生纯平移 δR=κ·δv（κ=f·PRI/Δf，1.5GHz/384chirp/32µs 时 0.635 m 每 m/s），不散焦——锐度自聚焦看不出；同 range bin 不同速度的散射体在彼此种子里出现满强度的耦合像，需显式判别（ccm/processing/hybrid.py _coupling_ghosts）

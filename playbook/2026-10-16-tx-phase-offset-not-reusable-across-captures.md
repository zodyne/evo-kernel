---
id: tx-phase-offset-not-reusable-across-captures
type: bullet
status: validated
scope: global
domain: radar-calibration
tags: [ddma, 相位校准, 可复现性, afm761]
triggers:
  - "把上一次采集的自校准系数直接套到新采集，相干度反而下降"
  - "TX2/TX3 的相位偏差两次测出来差上百十度"
  - "想确认某次校准是否可复用（失败信号：只验证了当次采集）"
  - "上电相位初始化与校准参数的关系不明"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-12-32-24-320-243g
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [ddma-tx-row-residual-phase-calibration]
---

# 跨 TX 相位偏差在不同采集之间不稳定：旧校准系数套到新采集会变差，不能跨采集复用

AFM761 实测：TX2/TX3 跨 TX 相位偏差在不同采集间不稳定（ccm0831 TX2≈-166°/TX3≈-5°；1016 楼下 TX2≈-37°/TX3≈-136°；与俯仰零点无关的 a3+3a2 差约 117°，各自集中度>0.9），TX1 与采集内稳定（两半帧差 1~3°）。旧系数套到新采集反而变差（相干度 0.69→0.59）。校准不能跨采集复用，需逐次自标定或查上电相位初始化。

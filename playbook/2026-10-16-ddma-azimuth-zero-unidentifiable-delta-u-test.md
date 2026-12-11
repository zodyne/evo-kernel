---
id: ddma-azimuth-zero-unidentifiable-delta-u-test
type: bullet
status: validated
scope: global
domain: radar-calibration
tags: [ddma, 方位零点, 不可辨识, 自校准]
triggers:
  - "DDMA / 稀疏阵要把目标方位对到绝对角度"
  - "怀疑方位整体平移是通道线性相位造成的，还是雷达被转动了"
  - "跨采集对比同距离稳定目标，Δu 忽大忽小"
  - "想从数据里反解方位零点（失败信号：无参考目标）"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-12-52-53-931-uubw
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [ddma-tx-row-residual-phase-calibration]
---

# DDMA 自标定的方位零点不可辨识：用跨采集同距离稳定目标的 Δu 是否为常数，区分「通道线性相位」与「雷达转动」

DDMA 自标定的方位零点同样不可辨识：通道相位里与阵元 x 成线性的部分等价于全部目标 u=sin(方位) 整体平移。跨采集对比同距离稳定目标时，看 Δu 是否为常数（mod 2，阵元为 0.5λ 整数倍）区分『通道线性相位』与『雷达转动』（转动时 Δu 随方位变）。ccm 1016 vs fmcw 1016 六个目标 Δu 全在 −0.52~−0.57。

---
id: ddma-tx-row-residual-phase-calibration
type: bullet
status: validated
scope: global
domain: radar-calibration
tags: [ddma, mimo, 相位校准, 稀疏阵, afm761]
triggers:
  - "DDMA / MIMO 稀疏阵俯仰贴扫描边界，校正后仍压不下来"
  - "怀疑某个 TX 通道有固定相位偏差，但不知道该拿什么当基准"
  - "全量自校准从 g=1 起步，指标只动了一点点（失败信号：陷入局部解）"
  - "俯仰零点与 TX 偏差同时未知，想一次解出来"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-09-49-02-851-ruoi
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [tx-phase-offset-not-reusable-across-captures, ddma-azimuth-zero-unidentifiable-delta-u-test]
---

# DDMA 稀疏阵的 TX 相位偏差用 z=0 行做方位拟合后的残余相位来定：残余成常数即该 TX 的固定偏差

DDMA/MIMO 稀疏阵实测俯仰贴扫描边界：先用 z=0 的 TX 行做一维方位拟合，再看其余 TX 行相对方位预测的残余相位；残余集中成常数=该 TX 固定相位偏差（ccm AFM761 实测 TX2≈-165°，校正后贴边 55%→1.5%）。俯仰零点与 TX 偏差不可分，需已知高度的参考目标。全量自校准从 g=1 起步会陷入局部解（0.58→0.62），分步估计才有效。

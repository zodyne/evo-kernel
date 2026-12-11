---
id: elevation-legs-disagree-near-range
type: lesson
status: validated
scope: project:afm761-dev
domain: radar-doa-diagnosis
tags: [elevation, calibration, range-bin, outbound-return, repeatability, afm761]
triggers:
  - "想用实测点云拟合『距离→俯仰偏置』曲线（LUT/多项式）做俯仰补偿"
  - "同一目标去程与回程的俯仰估计对不上（失败信号：同一距离 bin 中位数差 6°）"
  - "俯仰偏置按距离 bin 中位数建表，准备直接烧进配置"
  - "近距（<10 m）俯仰估计忽高忽低，没先去程/回程分段就归因算法"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23b9e-c400-71ba-872d-f259eac330c2
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [afm761-tx-row-residual-phase-pitch-edge, target-split-check-per-dimension-spread]
---

# 同一目标两趟的逐距离 bin 俯仰曲线不可复现（corr 0.102）而全局均值一致 → 只能补常数偏置

## 主张

同一次采集里，同一行人"去程"与"回程"的俯仰估计：全局均值几乎一致（`mean out 4.49` vs `mean back 4.75`），但按距离 bin 排列的两条曲线相关系数只有 **0.102**（34 个共同 bin），近距 0–5 m 的中位数差到 **5.9°**（`+0.58` vs `+6.46`）。结论：这份数据里可复现的只有那个约 +4.6° 的**常数**俯仰偏置，逐 bin 的距离-俯仰关系不可复现——别拿单程（或两程混算）的逐 bin 中位数去拟合俯仰补偿表；要补就先只补常数项，逐 bin 项必须先在多趟/多目标上验证重合。

## 为什么

逐 bin 中位数是"把每个 bin 里所有点取中位"得到的量，它同时吸收了目标视角、近场/多径、bin 内位置等因素。去程/回程在相同距离 bin 上对应的是完全不同的几何（目标朝向、相对阵列的横向偏移都变了），两条曲线一旦不相关，说明 bin 内中位数主要反映这些时变因素，而不是一个稳定的"距离→俯仰"器件特性。把它烧成 LUT 等于把噪声固化：在拟合数据上偏置被"消掉"，换一趟就变成新的系统性偏差，而且因为曲线已经"补偿过"，后续排查会先怀疑别处。

## 证据（切片）

- `$ ... cat > /tmp/afm761_an/legs.py ...` ↳ `outbound n 290  return n 280  rbin  out_el  out_n   back_el  back_n   0-  5   +0.58    26    +6.46    64   5- 10   +4.99 ...`
- `$ ... cat > /tmp/afm761_an/corr.py ...` ↳ `common bins 34 corr 0.102 mean out 4.49 mean back 4.75   r   out   back   2.0  +0.58  +3.69   3.0  +4.28  +6.47   4.0  +4.69 ...`
- 同会话的单趟航迹统计也给出同一量级的常数偏置：`$ ... tracker.py ...` ↳ `tracks>=6: 20 total: 183  n= 36 f4526-4602 az -0.7 (min -15.8 max +0.9)  r 0.9-> 19.9  x med -0.1  z +0.62  v +3.4`

## 边界 / 反例

- 只有一次 52 s 往返（654 帧、本文件内 outbound 290 点 / return 280 点），"复现性"只在这两趟之间判过；多目标、多天数据未验。
- 相关 0.102 是"按距离 bin 的俯仰中位数"序列算的，bin 宽与配对方式（34 个共同 bin）由会话内脚本决定，换 bin 宽可能改变数值——但"近距两程差数度"这条在 2.0/3.0 m 的具体 bin 上也直接看得到。
- 去程/回程不一致的**原因**（近场、多径、目标朝向、俯仰多峰任一点被选中）在本会话没有定论，本条不主张根因，只主张"逐 bin 曲线不可当标定用"。
- 若目标是静止/角反这类几何稳定的参考物，逐 bin 曲线可能确实可复现；本条结论来自非刚体运动目标，不要套到标定件上。

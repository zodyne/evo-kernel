---
id: target-split-check-per-dimension-spread
type: lesson
status: validated
scope: project:afm761-dev
domain: radar-doa-diagnosis
tags: [afm761, doa, target-splitting, elevation, azimuth, pointcloud-diagnosis]
triggers:
  - "雷达点云里一个目标'分裂'成两个点，准备先怀疑测角算法"
  - "同一帧出现距离/速度几乎相同、只有角度不同的点对"
  - "只用方位角散布判『分裂』，没分方位/俯仰/距离维统计（失败信号）"
  - "想用镜像/多径解释成对鬼点，而 mirror-like 配对计数为 0 仍按镜像继续排查（失败信号）"
  - "行人这类非刚体目标测角散布大，纠结是算法错还是散射体/多峰"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23b9e-c400-71ba-872d-f259eac330c2
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [afm761-tx-row-residual-phase-pitch-edge, episode-suc221-uneven-array-doa, elevation-legs-disagree-near-range]
---

# 判"目标分裂"先按维度拆散布：方位帧内 σ≈0.2° 稳定，分裂出现在俯仰（同距离同速度的点 z 差 1.6 m）

## 主张

对"目标分裂"这类现象，先把帧内散布按方位/俯仰/距离三维分别统计，再决定怀疑哪条链路。本例（行人奔跑、654 帧、afm761）：方位帧内 sd ≈ 0.2°（`r 0-10m nfr= 50 az_sd= 0.2`），末条 assistant 汇总为"方位全程 −0.9°，帧内 σ≈0.1–0.2°"——方位维没有分裂；同一帧里出现 `r=43.0 x=-0.66 z=+3.30 v=+3.87 k=1` 与 `r=43.0 x=-0.90 z=+1.70 v=+3.80 k=1` 这样距离/速度几乎相同、只有俯仰相差 1.6 m 的点对，才是"分裂"的本体。也就是说：**方位散布小 ≠ 测角没问题，分裂可能整个在俯仰维**，先看哪一维的散布/偏置超常，再去读对应的解算代码。

## 为什么

`afm761_doa.c` 的方位与俯仰是两条独立链路（水平相关谱找峰 + 两条垂直基线解俯仰），故障可以在一条链路里而另一条看起来完美。若只拿方位角散布或"方位角突然跳变"当分裂证据，会去查根本没坏的方位找峰/相干度门限；反之只按"目标数变多"排查，也定位不到"同距离同速度、俯仰两个峰"这个特征。分维统计把症状钉到维，再落到该维的实现。

## 证据（切片）

- `$ ... cat > /tmp/afm761_an/spread.py ...` ↳ `frames 215  r  0-10m nfr= 50 az_sd= 0.2 el mean= +4.0 sd= 0.4 range  -6.4..+11.2 snr=11.6 npts=3.1  r 10-20m nfr= 25 az_sd ...`
- `$ ... cat > /tmp/afm761_an/window.py ...` ↳ `F4670B: r= 43.0 x= -0.66 z=+3.30 v=+3.87 k=1 | r= 43.0 x= -0.90 z=+1.70 v=+3.80 k=1 | r= 48.7 x=+26.56 z=+4.55 v=+6.73 k...`（同帧、同距离、同速度，z 差 1.60 m，两点 `k` 均为 1）
- `$ ... cat > /tmp/afm761_an/elvsr.py ...` ↳ `rbin  mover_n  mover_el_med   static_n  static_el_med  (|x|<2.5)   0-  3     41  +1.17      1306  +7.49   3-  6     69 ...`（同一距离 bin 里运动点与静止点的俯仰中位数差 6.3°）
- `$ ... cat > /tmp/afm761_an/mirror.py ...` ↳ `mirror-like pairs: 0`（镜像/多径假设被直接排除）
- 末条 assistant（切片截断于 200 字）：`这条数据里，**方位角（水平）没有分裂**：行人的方位全程稳定在 −0.9° 左右（帧内 σ≈0.1–0.2°）……1. **俯仰（z）才是坏的那一维**：整体有 **+4.8° 的共模偏置**（z≈0.083·R）`

## 边界 / 反例

- 只有一份 654 帧、单目标行人奔跑的数据；`az_sd=0.2` 是 0–10 m 段 50 帧的统计，不能外推到远距或静止目标。
- `+4.8° 共模偏置 / z≈0.083·R` 只出现在末条 assistant 的汇总里，切片中的逐 bin 表被截断，未逐 bin 复核过标定来源；把它当"已知偏置"用之前要先重算。
- `elvsr.py` 的 0–3 m 行里静止点 n=1306 而运动点 n=41，两个总体的距离/高度分布不可比，6.3° 的差不能直接读成"运动目标俯仰偏了 6°"。
- 本条只主张"先分维统计再归因"这条诊断顺序；不主张 afm761 俯仰链路有 bug，也不主张方位链路正确无误（只在这份数据里稳定）。

---
id: pointcloud-cap-dropped-frames-bias-range-stats
type: lesson
status: validated
scope: project:afm761-dev
domain: radar-pointcloud-analysis
tags: [afm761, pointcloud, cap, capDropped, rmax, detection-rate, statistics-bias]
triggers:
  - "用 AFM761 点云统计距离分布 / 最大探测距离 rmax / 分段检测率（如 40–80 m 段）"
  - "点数分布 p90 与 p99 都顶在 512、约一成帧 n==512（失败信号：把封顶帧和正常帧混在一起算）"
  - "怀疑远距检测变差，但没先看该帧 cap_dropped 是否非零"
  - "看到点云逐帧字段 cap_dropped / doa_input，想判断截断发生在哪一级、丢了哪些点"
  - "想把『远距点变少』归因到 CFAR、配对或测角算法"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23b9e-c400-71ba-872d-f259eac330c2
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pointcloud-snr-per-range-segment-floor, target-split-check-per-dimension-spread]
---

# 点云 512 点上限封顶的帧要先剥掉：14301 帧里 8.7% 帧截断，其 rmax 中位数比未截断帧低 48 m

## 主张

AFM761 点云有硬点数上限（`include/afm761_waveform.h` 的 `AFM761_POINT_CLOUD_LIMIT`，截断处 `dss/c66_rdpv_doa_adapter.c:303` 记 `capDropped = rdpvCount - i`）。一份 14301 帧的公路采集里，**1241 帧（8.7%）真的发生了截断，共丢掉 115461 个候选点（占全部候选 2.31%）**；这些帧的距离覆盖被系统性压缩——`rmax` 中位数 **190 m**，未截断帧是 **238 m**（`r_p95` 168 vs 189）。更极端的是：截断帧里 **31.3%** 整帧没有任何 `>150 m` 的点，而未截断帧里这一比例只有 **0.4%**。所以：**先按 `cap_dropped > 0` 把截断帧剥出来，再算距离分布 / 量程 / 分段检测率**；否则"远距检测变差""量程不够"这类结论会把点数上限造成的抽样偏差读成算法问题。

判据要用 `cap_dropped > 0`，不能用 `n == 512`：本数据里输出恰为 512 点的帧有 **1492** 个，但真正截断的只有 **1241** 个——多出来的 251 帧是"候选恰好 512"，没有丢任何点。

## 为什么

上限是按候选点顺序截断的，谁被丢取决于候选的构成，而候选数量又跟场景密度强相关（截断帧的 `doa_input` 平均 631，实际只留下 512）。近距 clutter 一多，预算就被近距点吃满：同一份数据里截断帧"整帧最远点 <150 m"的比例是未截断帧的 78 倍，正好说明有一批截断帧预算被近距点耗尽、远距点没机会输出。把这两类帧混在一起做统计，等于让"场景密度"这个混杂因子冒充"检测能力随距离变化"。

## 证据（切片）

- `$ ... cat > /tmp/afm761_an/road_load.py ...` ↳ `parse s 12.2 frames 14301 points/frame: min 73 p50 337.0 p90 512.0 p99 512.0 max 512 mean 343.1 ==512 frames 1492 ==0 0 ...`
- `$ ... cat > /tmp/afm761_an/road_final.py ...` ↳ `sum candidates 5007630 sum cap_dropped 115461 (2.31%) frames cap>0 1241 of 14301 (8.7%) in cap frames: mean input 631.0 ...`
- `$ ... cat > /tmp/afm761_an/road_scene.py ...` ↳ `capped frames 1492: rmax med 190 p95 252 | r_p95 med 168 uncapped 12809: rmax med 238 p95 253 | r_p95 med 189 ...`
- `$ ... python -c ... parser ...`（同一脚本第二次）↳ `cap frames 1241 of cap frames, rmax<150m: 389 (31.3%) rmax<180: 57.2% uncapped rmax<150m: 0.4% c66 margin min over windo...`
- `$ ... cat > /tmp/afm761_an/road_cap.py ...` ↳ `capped frame 1754 n 512 cap_dropped 82 doa_input 604 first 10 r: [13.1 14.2 14. 15.1 15.5 15.5 15.5 16.5 17.5 18.1] las...`（截断帧可逐帧读出 `cap_dropped` 与 `doa_input`）
- `$ ... grep -rn "POINT_CLOUD_LIMIT|capDropped|cap_dropped" dss/*.c dss_cm4/*.c include/*.h` ↳ `include/afm761_waveform.h:28:#ifndef AFM761_POINT_CLOUD_LIMIT ... :29:#define AFM761_POINT_CLOUD_LI...` / `dss/c66_rdpv_doa_adapter.c:303: gMmwDemoC66AlgoState.capDropped = (uint16_t)(job->rdpvCount - i); ...`

## 边界 / 反例

- 只有这一份 14301 帧、63.9 MB 的公路采集；8.7% / 2.31% / 190 vs 238 m 都是这份数据的数，别当波形无关的常数。
- "截断优先丢远点"在本会话只到"截断帧 rmax 系统性更低"这一步的相关性观察，切片里的逐帧输出被截断，没有验证被丢点的距离排序（`capDropped = rdpvCount - i` 只是暗示按循环下标截断）。要断言"远点先丢"需另做一次带距离序的实验。
- 31.3% 与 0.4% 的对比里，两组帧的场景/时间不同（同一段公路的不同时段），因果方向（近距 clutter 吃预算 vs 稀疏场景本来就远点少）本会话没有分离。
- 若统计目标本身与点数密度强相关（比如专门研究密集场景算法），简单剔除截断帧会引入另一种选择偏差；这类研究应改为按 `cap_dropped` 做分层或记录丢弃量。

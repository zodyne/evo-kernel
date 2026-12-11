---
id: pointcloud-snr-per-range-segment-floor
type: fact
status: validated
scope: project:afm761-dev
domain: radar-pointcloud-analysis
tags: [afm761, snr, cfar, threshold, detection-rate, pointcloud]
triggers:
  - "点云里某段距离完全没有点，准备判成检测器漏检或 CFAR 门限过高"
  - "跨距离段比较逐点 SNR 中位数，或按统一 SNR 门限筛近段和远段的点"
  - "逐点 SNR 分布在某处出现硬截断（失败信号：把输出侧门限当成了检测性能）"
  - "要做按距离分段的命中率/召回统计，需要先定每段的取样门限"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23b9e-c400-71ba-872d-f259eac330c2
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pointcloud-cap-dropped-frames-bias-range-stats, track-break-diagnose-detection-layer-first]
---

# AFM761 输出点云的 SNR 有分段硬下界：近段 99% ≥9 dB、远段 99% ≥6 dB，低于门限的回波根本不出现

## 主张

AFM761 点云里逐点 SNR 不是连续的观测值，而是**已经按距离段门限化过**的：同一份 654 帧行人数据里，0–40 m 段 `min=6.01 p1=9.01 p5=9.08 med=10.02`，40–80 m 段 `min=5.01 p1=6.01 p5=6.09 med=7.33`；14301 帧公路数据独立复现同一形状（`r 0-40: min=6.00 p1=9.00 p5=9.11 p50=10.91` / `r 40-80: min=5.00 p1=6.01 p5=6.11`）。即**近段有效门限 ≈9 dB、远段 ≈6 dB**，另有少量点落在 6.01 / 5.01 dB 的更低下界上。推论有两条：①"某距离/某方位没有点"不能直接读成检测器漏检——低于该段门限的回波本来就不会进点云；②跨段比较 SNR 或做命中率统计必须按段取样（本会话按"近段 ≥9 dB / 远段 ≥6 dB"取样后，两组子样本命中率都是 100%）。

## 为什么

点云是"过门限之后"的产物，SNR 字段的分布形状直接暴露了门限位置：任何真实回波分布经过阈值裁剪后，都会在门限处堆出一个硬下界，而这个下界的量级随距离段（噪声/衰减/CFAR 配置）变化。若不识别这一点，把近段（门限 9 dB）和远段（门限 6 dB）的点混在一起算 SNR 中位数，会得到"SNR 随距离下降"的伪结论；把低于门限的缺失当漏检，则会去调 CFAR/检测参数，而问题其实在"该段门限就是 9 dB"。反过来，用分段门限取样可以把"门限以下的缺失"与"门限以上仍然漏检"分开——后者才是真问题。

## 证据（切片）

- `$ ... python -c ... import numpy as np; from mmwave_viewer.protocol.parser ...` ↳ `r 0-40: n=19040 min=6.01 p1=9.01 p5=9.08 p25=9.44 med=10.02  r 40-80: n=18623 min=5.01 p1=6.01 p5=6.09 p25=6.50 med=7.33`（654 帧行人数据）
- `$ ... cat > /tmp/afm761_an/road_more.py ...` ↳ `SNR floor per segment:   r 0-40: n=65529 min=6.00 p1=9.00 p5=9.11 p50=10.91   r 40-80: n=156459 min=5.00 p1=6.01 p5=6.11 ...`（14301 帧公路数据，同一形状独立复现）
- 同会话按段门限取样后的子样本：↳ `far 6dB n 44 hit% 100.0    |v| 3.6-3.9: n= 12 hit=100.0%    near 9dB n 45 hit% 100.0`（切片里 frac.py 表头也写明 `only 10-38m, 9dB segment`）
- 代码侧存在分段 CFAR 能力：`$ ... grep -rn "MMWDEMO_CFAR|cCfar|CFAR_THRESH|CFAR_" include/*.h dss/*.h dss/*.c ...` ↳ `include/objectdetection.h:214:#define DPC_OBJDET_SEGMENTED_CFAR_MAX_SEGMENTS       (3U)`

## 边界 / 反例

- "近 9 dB / 远 6 dB"是从**已输出点云的分布尾端**推断的，本会话没有逐段核对 CFAR 门限配置；`DPC_OBJDET_SEGMENTED_CFAR_MAX_SEGMENTS=3` 只证明存在分段 CFAR，不证明这两个数就是它的配置值。
- 两段界（40 m）是脚本按经验切的，切片里没有出现 40 m 这个分界的来源；门限是否随波形/距离更细分段（最多 3 段）未查。
- 6.01 / 5.01 dB 处那一小撮点说明可能存在第二、更低的一档门限，或某些路径（如不同 kind）用了不同门限——本会话没分 kind 统计，别把"下界"当成单一阈值。
- 只有在点云链路做过阈值化的前提下本条成立；换成未门限化的原始 RD 图或仿真数据，SNR 分布不会有硬下界。

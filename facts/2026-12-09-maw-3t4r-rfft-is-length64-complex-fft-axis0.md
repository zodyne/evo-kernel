---
id: maw-3t4r-rfft-is-length64-complex-fft-axis0
type: fact
status: validated
scope: project:maw
domain: radar-signal
tags: [maw, 3t4r, rfft, fft, axis, matlab-numpy]
triggers:
  - "在 maw 3T4R 链路里看到 rfft，准备直接调用 numpy.fft.rfft（失败信号：输出点数只有输入的一半左右）"
  - "复刻 3T4R RFFT，不确定 FFT 沿哪一维、点数取多少"
  - "MATLAB dim=1 的 FFT 移植到 numpy，axis 映射错导致输出形状/元素数对不上"
  - "rfft_mref_tmp 是复数数组，纠结该用 fft 还是 rfft 复现"
  - "3T4R 对拍元素数算不拢（49,152 个复数元素），怀疑 FFT 语义选错"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23602-7e28-73b6-b1a4-416e1143a93b
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [maw-3t4r-rfft-16bit-div4-round-half-away-saturate, matlab-fixed-fft-int64-accumulator, matlab-hanning-classic-definition, cfar-clip-range-length-vs-rfft-len]
---

# 3T4R 的 “rfft” 是沿第 0 轴、长度 64 的完整复数 FFT，不是 numpy.fft.rfft

## 主张

这份 3T4R 参考里，`rfft` 阶段的名字不代表“实输入 FFT”：它是沿**第 0 轴**（MATLAB 第 1 维）做的**长度 64 的完整复数 FFT**，输出与变换长度同为 64 点复数；`rfft_mref_tmp` 是整数值**复数**数组。它不等价于 `numpy.fft.rfft`（后者只返回非负频率的半谱）。

## 为什么

若按名字把 `rfft` 映射成 `numpy.fft.rfft`，输出点数会减半、且只覆盖非负频率，无法与参考的 **49,152 个复数元素**逐元素对齐；本次能够做到 `complex matches 49152 components 98304 max 0.0`，前提是按完整 64 点复数 FFT 处理。

## 证据（切片命令 ↔ 结果，逐字）

- 配置里长度就是 64（`sample_num`）：
  → `00_config.mat pre_propcess_cfg {'dc_rm_en': 0, 'chirp_num': 64, 'channel_num': 12, 'sample_num': 64} rfft_cfg {'rfft_l...`
- 参考数组是复数（实部/虚部成对出现）：
  → `... sample [ 11452. +5770.j   6723.-12577.j  -9355. -8596.j -1...`
- 逐元素对齐的规模是 49,152 个复数 / 98,304 个分量：
  → `saturation components 1423 1439 away complex matches 49152 components 98304 max 0.0 floor complex matches 20205 componen...`
- 末条 assistant 原文：
  「这份 3T4R 参考中，RFFT 是沿**第 0 轴、长度 64 的复数 FFT**；`rfft_mref_tmp` 是整数值复数数组……」

## 边界

- 切片**没有打印数组 shape/dtype**；“沿第 0 轴”来自末条 assistant 的归纳，命令输出直接证明的是 49,152 个复数分量逐元素相等。
- 49,152 = 64×12×64，与 `chirp_num/channel_num/sample_num` 三个 64/12/64 一致；但 64×64×12 同样等于 49,152，**不能只凭乘法反推轴序**。
- 输入是否为实数，切片未确认；本条只主张“完整长度复数 FFT”，不主张输入 dtype。
- `rfft_cfg` 改动（不同 `sample_num`）后，FFT 长度与轴序要重新确认。
- 本条只讲 FFT 语义；tmp→`rfft_mref_16bit` 的除 4/舍入/饱和见 `maw-3t4r-rfft-16bit-div4-round-half-away-saturate`。

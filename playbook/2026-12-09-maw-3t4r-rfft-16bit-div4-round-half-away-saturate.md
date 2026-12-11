---
id: maw-3t4r-rfft-16bit-div4-round-half-away-saturate
type: fact
status: validated
scope: project:maw
domain: matlab-python-migration
tags: [maw, 3t4r, rfft, int16, fixed-point, rounding, saturation]
triggers:
  - "复刻 maw 3T4R 的 rfft_mref_16bit，输出与参考差 1~几个 LSB"
  - "把 rfft_mref_tmp 转 int16 时直接用 astype/截断，与参考对不上（失败信号）"
  - "要确认 3T4R RFFT 定点缩放的除数与舍入/饱和语义"
  - "定点对拍 exact 命中率低，怀疑除以 4 后的取整方式（半数远离零 vs 其他舍入）"
  - "参考 .mat 里同时有 rfft_mref_tmp 与 rfft_mref_16bit，要确定两者的换算关系"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23602-7e28-73b6-b1a4-416e1143a93b
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [matlab-fixed-fft-int64-accumulator, fft-butterfly-split-shift-per-stage, bfp-mantissa-quantize-signed-saturate, matlab-hanning-classic-definition]
---

# 3T4R 的 rfft_mref_16bit = 对 rfft_mref_tmp 除 4、半数远离零舍入、再饱和到 int16

## 主张

3T4R 参考里的 `rfft_mref_16bit` 不是独立算出来的，而是由 `rfft_mref_tmp`（整数值复数数组）逐元素导出：

1. 实部、虚部分别 **除以 4**；
2. 按 **半数远离零**（half away from zero）舍入；
3. **饱和**到 int16 范围。

按此路径与参考 **49,152/49,152 个复数元素完全一致**（`complex matches 49152 ... max 0.0`）。

## 为什么

`rfft_mref_tmp` 的数值域比 int16 宽，从 tmp 落到 16bit 不是简单的 dtype 转换：

- 除以 4 后结果带小数，取整方向会决定 ±1 LSB；切片里是逐元素对齐到 `max 0.0` 才收口的。
- 切片对 **saturation 分量单独计数**（`saturation components 1423 1439 away`），说明饱和是这条转换链的显式一步，不能只比最终数组。
- 切片里浮点 baseline 仍与参考有非零误差（`mae 5.285... max 63.0`、另一组 `mae 24.008... max 253.567...`），所以不能靠“浮点算完再四舍五入”替代 tmp→int16 的整数路径。

## 证据（切片命令 ↔ 结果，逐字）

- 参考文件格式与配置：
  `$ file .../reference/3t4r/*.mat`
  → `Matlab v5 mat-file (little endian) version 0x100`
  `$ python3 -c 'import scipy.io as s, numpy as np; ...'`
  → `00_config.mat pre_propcess_cfg {'dc_rm_en': 0, 'chirp_num': 64, 'channel_num': 12, 'sample_num': 64} rfft_cfg {'rfft_l...`
- 转换探针输出（决定性命中数）：
  → `saturation components 1423 1439 away complex matches 49152 components 98304 max 0.0 floor complex matches 20205 componen...`
  （49,152 个复数 = 98,304 个实/虚分量；`max 0.0` 表示该候选逐元素相等。）
- 末条 assistant 原文：
  「`rfft_mref_16bit` 可由前者**除以 4、实虚部分别按半数远离零舍入，再饱和到 int16 范围**，与参考的 **49,152/49,152 个复数元素完全一致**。」
- 浮点 baseline 的反面对照：
  → `baseline mae max 24.008379682947027 253.5674063587728 z exact 9952 mae 5.285437857805914 max 63.0 window q first [ 76 ...`

## 边界

- 该 49,152 只在本次参考与配置（`dc_rm_en: 0`、`chirp_num: 64`、`channel_num: 12`、`sample_num: 64`）下取到；换配置/换文件要重新反解除数与舍入。
- 切片只保留了探针输出，**没有保留探针源码**；“除 4 / half-away / 饱和”来自末条 assistant 的归纳，命令输出直接佐证的是 `49152/98304` 个分量 `max 0.0`。要升到更强证据，需把探针源码与命令一起固化。
- 饱和端点（−32768 还是 −32767）以及“先舍入后饱和”在边界值上的差异未单独验证；这些只影响极少数越界分量，但会让逐位对拍留尾差。
- 本条只讲 tmp→int16 的换算；FFT 的轴/长度语义见 `maw-3t4r-rfft-is-length64-complex-fft-axis0`。

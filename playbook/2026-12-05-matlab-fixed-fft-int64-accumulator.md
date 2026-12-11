---
id: matlab-fixed-fft-int64-accumulator
type: fact
status: validated
scope: global
domain: matlab-porting
tags: [fixed-point, fft, int64, overflow, matlab, 定点, 位宽]
triggers:
  - "复刻 MATLAB 定点 FFT / CORDIC，Python 侧按 int32 建模导致大输入结果完全对不上"
  - "真值里输入量级已到 2^31，输出却是 1e11 量级，怀疑是回绕还是内部位宽更宽"
  - "准备给定点蝶形加 int32 饱和/回绕，需要先确认 MATLAB 内部累加位宽"
  - "定点链对拍在小信号上全对、大信号上系统性偏小（失败信号）"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235ea-e83d-73b6-b1a4-4169b02460d8
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [fft-butterfly-split-shift-per-stage, numpy-int-dtype-wraps-with-runtime-warning-only, adc-wraparound-silent-unlike-saturation-clip]
---

# MATLAB 定点 FFT 的中间量按 ≥int64 累加：2^31 输入经 64 点变换输出 137438953408，按 int32 回绕/饱和建模必错

## 主张

MATLAB 侧 CORDIC/蝶形的中间累加**不是 int32 回绕，也不在 int32 饱和**：探针喂入接近 `±2^31` 的整数输入，`maw_fft_core`/`_radix2_cordic_model` 的真值输出是 `137438953408-137438953472j`（≈1.374e11 ≈ 64×2^31，即 64 点变换的 DC 增益），远超 int32。移植时累加器要用 int64（并在超出安全范围时显式报错），不要用 int32 饱和/回绕去"模拟"MATLAB。

## 为什么

定点移植最常见的错误假设是「DSP 定点 = int32」。这里输入已在 int32 边界，若真按 int32 累加，64 点 DC 会回绕成一个小数或饱和在 2^31−1，与真值差 64 倍以上——这种偏差在小信号语料上看不出来（不会溢出），只在大信号/边界 case 上才暴露，正好是最容易被对拍漏掉的一类。用 int64 建模后，同一批 core 探针（32 次调用 × 6 例）误差为 0。

## 证据（切片命令 ↔ 结果，逐字）

- 边界输入的真值：`loadmat('reference/probes/...')` + `_radix2_cordic_model` → `input [2.1474836e+09-2.1474836e+09j 2.1474836e+09-2.1474836e+09j  2.1474836e+09-2.1474836e+09j] MAT [1.37438953e+11-1.37...`；同类输出 `(2.1474836e+09-2.1474836e+09j) (2.1474836e+09-2.1474836e+09j) (137438953408-137438953472j) (137438953408-137438953472j)`（后两项即 MAT 真值与模型值一致）。
- 用 int64 建模后对 core 探针：`core max 0.0 Counter({(0, 'calls'): 32, (1, 'calls'): 32, (2, 'calls'): 32, ...`——所有调用误差 0。
- 溢出防护是显式的：`_cordic_rotate_i64(np.uint64(2**64-1))` → `NotImplementedError CORDIC component outside safe int64 range`（另一例 `np.int64(-9223372036854775...`）；即实现选择「超出 int64 就报错」而不是静默回绕。
- 反面对照：早期按 32 位/窄整数路径写的探针在对拍时直接抛 `OverflowError: Python integer 8192 out ...`（见 related 条目），说明这条链上窄类型根本装不下中间量。

## 边界 / 反例

- 本条只证明**该 FFT core 的累加位宽 ≥ 64 位**（由 2^31 输入 × 64 增益推出），不证明所有 stage/所有 bit-width 配置都是 int64；`scale_data`、`nfft`、`ite_num` 变了要重新用探针反证。
- 真值输出 `137438953408` 比精确值 `137438953472` 少 64，说明仍有取整/移位细节；int64 位宽只解决"装得下"，不解决逐位等价。
- 不要据此认为 MATLAB 所有整数路径都宽：同项目的打包/量化路径确实会在窄 dtype 上饱和（见 related `adc-wraparound-silent-unlike-saturation-clip`、`numpy-int-dtype-wraps-with-runtime-warning-only`），位宽假设要按模块取证。

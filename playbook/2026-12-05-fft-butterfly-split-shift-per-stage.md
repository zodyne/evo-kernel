---
id: fft-butterfly-split-shift-per-stage
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [fixed-point, fft, cordic, shift, 定点, 对拍, matlab-python]
triggers:
  - "把 MATLAB 定点 FFT（CORDIC 蝶形）复刻成 Python，随机语料上大批单元差 1~6 个 LSB"
  - "准备把各级蝶形的移位/缩放合并到链末一次性做，认为数学上等价"
  - "定点链改完某个 stage 后 mismatch 计数只降一半，怀疑移位取整的位置而不是公式"
  - "对拍输出形如 random R 32 0 16916 6.40 0.54（失配数/最大误差/平均误差），要判断下一步改哪里"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235ea-e83d-73b6-b1a4-4169b02460d8
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, dual-impl-cross-check-tolerance-grid-anchored, matlab-fixed-fft-int64-accumulator]
---

# 定点 FFT 的移位/缩放在链末合并一次做，与逐级分别做**不等价**：改成 split shifts 后同一语料失配 16916→9

## 主张

定点蝶形链里，「各级增益/移位先累加、最后一次性移位取整」和「每一级各自移位并取整」不是等价变换——后者会多出若干次截断/舍入。本项目把 FFT 缓冲的移位处理改成 split shifts 后，同一批随机输入上的失配从 **16916 降到 9**，最大误差从 **6.40 降到 1.00**。所以复刻定点 FFT 时，先假设移位是逐级应用的，并用对拍计数验证；不要因为「数学上等价」就把移位提到链末。

## 为什么

定点链的每一次右移都会丢低位；合并后只丢一次，逐级则丢多次，误差随级数累积且方向与取整规则相关。单看几个样本时两种写法都能"看起来对"（误差 1~2 LSB），只有拿随机语料统计失配数才会暴露数量级差异——本例差 3 个数量级，说明这不是舍入噪声而是结构性语义不同。

## 证据（切片命令 ↔ 结果，逐字）

- 改动前基线与配置无关：`python3 -c "... rfft_process ..."` → `random R 32 0 16916 6.4031242374328485 0.5436283700856713 6.324555320336759 0.545014336244286 random R 32 2 16916 6.4031...`（shift 0 与 shift 2 都是 16916 失配、最大 6.40）。
- 打补丁后同一探针：`old=f._fft_buffer; def buf(w,n,axis): ...` → `R 0 (np.int64(16916), np.float64(6.4031242374328485), np.float64(0.5436283700856713)) (np.int64(9), np.float64(1.0), np...`（旧 16916/6.40/0.54 → 新 9/1.00）。
- 产物按该语义命名并入库：`cp /tmp/maw_7t16r_compare_split_shifts.json reference/7t16r/comparison_split_shifts.json`、`... isolated_split_shifts.json`；整链跑 `python3 -m maw_adk_py run ... /tmp/maw_7t16r_python_split_shifts.mat`。
- 收敛后仍留尾差、可继续按同样口径量化：`3t16 max 1.0 mean 0.0020955403645833335 count 103 3ttmp max 1.4142135623730951 mean 0.008399015851333541 count 412`。

## 边界 / 反例

- 切片只保留了 patch 前后的计数与产物名（`comparison_split_shifts` / `isolated_split_shifts`），**没有保留 patch 源码**；具体拆分粒度（每级 vs 每两步）要用 `reference/probes/fft_reverse_*` 逐级反解确认，别把本条当成「每级都移位」的证明。
- 该结论只在 `fft_cordic_en=1` 的定点路径上取过证；浮点/定点混用或不同 `scale_data` 配置下，合并移位可能真是等价的。
- 失配数下降不等于逐位等价：改完仍是 `max 1.0`、`count 103/412`，还有别的语义没对齐，不要据此宣布等价。

---
id: doa-el-scan-step-bounds-elevation-error
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-simulation
tags: [ccm, doa, elevation, el-scan, grid-step, angle-error]
triggers:
  - "调 radar/dsp/doa.py 的 CoarrayDoa 俯仰估计（el_scan 步长），要定精度指标"
  - "俯仰误差中位数约 0.1° 而方位误差只有 0.002°（失败信号：量级差约 50 倍）"
  - "测角验收里俯仰精度不达标，准备怀疑算法而不是角度栅格"
  - "要在俯仰扫描步长与耗时之间取舍（0.5° vs 0.1°）"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f2f8911a-7432-4ac8-a0bc-e679b1d7e919
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [algommw-doa-angle-candidates-fixed-grid]
---

# 俯仰误差量级由 `el_scan` 网格步长决定：0.5°→中位 0.12°，0.1°→中位 0.02°

**主张**：这套共阵列测角里俯仰是行相位在 `el_scan` 网格上扫描取峰（`class CoarrayDoa … __init__(self, array, az_fft_len=256, el_scan=(-30.0, 30.0, …`），俯仰误差下限直接随网格步长缩放。同一批数据把 el 步长从 0.5° 细化到 0.1°：俯仰误差中位 **0.123°→0.022°**、最大 **0.249°→0.050°**（约 5 倍改善）；而方位（共阵列 FFT，`az_fft_len=256`）误差中位只有 **0.0020°** 量级，比俯仰小约两个数量级。俯仰精度不达标时，先查 el 栅格步长，别直接归因算法。

**证据（切片命令 ↔ 结果）**
- 定位实现：`grep -n "el_scan\|argmax\|refine\|def " radar/dsp/doa.py` → `class CoarrayDoa: 共阵列方位 + 行相位俯仰的运行期缓存与估计。 def __init__(self, array, az_fft_len=256, el_scan=(-30.0, 30.0, …`。
- 步长对照实验（`$S/el_grid.py`，同批数据扫两档步长）→ 切片原文：`step 0.5 el err med 0.123 max 0.249 | az err med 0.0020 max 0.0218 step 0.1 el err med 0.022 max 0.050 | az err med 0.00…`（0.1° 一档的方位数字在切片处被截断）。

**边界 / 未验证**
- 单次仿真对照（真值样本数、帧数、耗时均未在切片显示）；0.5° vs 0.1° 的耗时代价未量化（0.1° 的网格点数是 0.5° 的 5 倍）。
- 切片里该实现另有 `refine_peak_quadratic(power, peak_idx, axis_values)`（二次插值）可用，但本对照是否启用、能否替代细网格，切片没有记录。

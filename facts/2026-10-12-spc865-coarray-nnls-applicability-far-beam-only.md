---
id: spc865-coarray-nnls-applicability-far-beam-only
type: fact
status: validated
scope: project:spc865
domain: radar-doa
tags: [spc865, 差分共阵, nnls, 补零fft, 适用范围, 次级簇, 波束]
triggers:
  - '决定 SPC865 是否启用/推广差分共阵 NNLS 测角，或想放宽 coarray_applicable 的波束范围'
  - '问共阵 NNLS 相对板端补零 FFT 在 SPC865 上哪里有效、值不值得移植'
  - '中/近波束测角读数被劈成多簇、出现大量 ≥ −10 dB 次级簇（失败信号：把 NNLS 用到中/近波束）'
  - '想用共阵 NNLS 提升单目标精度或点云稳定性（失败信号：没有提升）'
  - '远波束同一距离-多普勒单元内窄角差双目标分辨（1.5–3°）'
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:7809be6a-97c1-4812-9e8c-a25816e72a23
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [spc865-four-element-subarray-ambiguity, spc865-dbf-peak-count-not-target-count]
---

# SPC865 差分共阵 NNLS 的有效范围只有远波束同单元窄角差双目标

**主张**：在 SPC865 QD-6 真实数据上，差分共阵 NNLS 相对板端补零 FFT（256 点 + 插值）的增益只在远波束、同一距离-多普勒单元内窄角差双目标（文档口径 1.5–3°）上出现；单目标精度无提升（相对精细 DBF 的 |Δ| p90：补零 FFT 0.023° → NNLS 0.031°），中/近波束因 ≥ −10 dB 次级簇占 56% / 86% 不适用。代码里的结论就是 `coarray_applicable` 只放行远波束。

**为什么**：中/近波束阵列短（实测虚拟阵位置 `[0.0, 7.0, 12.0, 17.0]`），滞后集/字典分辨率不足以支撑稀疏拟合，一个目标会被劈成多个近等高的次级簇；远波束是 8 元虚拟阵 `[0, 7, 12, 14, 17, 21, 26, 31]`，NNLS 主簇与 DBF 峰值角差中位只有 −0.003°，≥ −10 dB 次级簇仅 5.2%，所以稀疏拟合只在远波束可信。窄角差双目标上补零 FFT 分辨不动，NNLS 才有空间。

**证据（切片命令 ↔ 结果）**
- `spc865/coarray.py` docstring：`远波束 NNLS 主簇与 DBF 峰值角差中位 −0.003°，≥ −10 dB 的次级簇 5.2%；中/近波束次级簇 56% / 86%。判据与实测一致，故 :func:`coarray_applicable` 只放行远波束。`
- 会话记忆/文档结论：`所以插值这个杠杆已用掉；NNLS 只在远波束、同单元 1.5–3° 双目标上有效；中/近波束不适用。` 以及 `与板端基线的对比结论见 §14：单目标精度和点云稳定性都无提升；只在远波束、同单元 1.5–3° 双目标上有效`。
- 单目标表（文档 §14）：`相对精细 DBF 的 |Δ| p90 | 0.023°（补零 FFT 256+插值） | 0.031°（差分共阵 NNLS）`。
- 双目标成功率（文档 §14 口径）：`已知 2 源时 65 / 74 / 99% 对 1 / 15 / 51%，虚假分裂不增加。≥ 4° 补零 FFT 自己就能分开`（切片未展开这三档对应的分离度）。
- 中波束诊断：`中波束: positions [0.0, 7.0, 12.0, 17.0]  FoV ±15.0° tracks (2763, 8, 4) frames 22104 outlier(>2deg) share 0.91%`。

**边界 / 反例**
- 数字都来自 QD-6 数据集（SPC865 80 GHz 三波束）与会话内自建的 benchmark/统计口径，不是外部独立复现；换数据集、波形或标定状态要重测。
- 「1.5–3°」「65/74/99 对 1/15/51」引自会话文档 §14 的表述（会话反复对过账），但切片没有展开每档分离度与样本量，移植前应重新扫分离度确认边界值。
- 这只限制「用 NNLS 做测角」；补零 FFT/DBF 的传统路径不受影响。

**失败信号（未来命中即该想起本条）**
- 有人提议把共阵 NNLS 推广到中/近波束，或看到中/近波束一个目标被稀疏拟合劈成多个 ≥ −10 dB 簇。
- 期待 NNLS 改善单目标读数精度或点云稳定性（参见 `spc865-coarray-nnls-pointcloud-stability-no-gain`）。

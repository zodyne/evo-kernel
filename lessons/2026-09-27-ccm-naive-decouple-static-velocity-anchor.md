---
id: ccm-naive-decouple-static-velocity-anchor
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-signal-processing
tags: [ccm, range-doppler-coupling, decoupling, regression, validation]
triggers:
  - "改/审 CCM 距速联合解耦链路后要定回归判据"
  - "静止目标的 naive 速度接近 0 或异常偏离 30 m/s 量级（失败信号：解耦被旁路或参数错）"
  - "解释为什么步进频必须联合解耦、不能套普通 FMCW 的单点公式"
  - "给 CCM 点云链路写量级断言"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:644ccb0a-4a5b-4a9f-893b-5eac3339d697
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [fmcw-range-doppler-coupling-bias-moving-target, lesson-2026-09-26-ccm-coupling-doc-repro]
---

# CCM 解耦回归的数量级锚点：naive 静止目标视在速度可达 33 m/s

## 主张

本 CCM 波形距速耦合的量级锚点：不做联合解耦（naive 通道）时，静止距离扫描目标的视在速度最大 33.06 m/s，耦合系数 v_per_m≈0.4504 (m/s)/m；同一仿真的联合解算残差 std dr≈1.02 cm、std dv≈5.00 mm/s。评审与回归用这对量级判断解耦是否真的生效：naive 指标不为 0 是预期，联合残差落在 cm / mm·s⁻¹ 量级才说明解耦在干活。

## 证据（命令 ↔ 结果）

- `python3 -m ccm_radar coupling ...` 汇总 JSON：`'ccm': {'n_detected': 14, 'n_truth': 14, 'n_points': 14, 'naive_v_static_max_abs': 33.05915022119322, ...}`。
- 参数探针：`v_per_m 0.45039235742693`。
- `targets_ccm.csv` 残差统计：`ccm ... std dr cm 1.0231087892332977 std dv mm/s 4.996623031284377`。

## 反例 / 边界

- naive_v_static_max_abs 随场景中最远静止目标的距离线性增长；换场景后同阶但数值会变。
- 改波形（freq_step / slope / PRF）后两个锚点都要重测，不能沿用旧值。
- naive 指标变 0 不是改进，而是 naive 路径被旁路/失效的信号。

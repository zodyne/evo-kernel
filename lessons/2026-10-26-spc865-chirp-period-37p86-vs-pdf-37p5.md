---
id: spc865-chirp-period-37p86-vs-pdf-37p5
type: lesson
status: candidate
scope: project:spc865
domain: radar-signal-processing
tags: [spc865, chirp, timing, t-timing, pdf, parameter-reconciliation]
triggers:
  - "从 SPC865 PDF 抄 chirp 周期/斜率/带宽，发现 37.5 µs 与 idle+ramp 对不上"
  - "写雷达波形参数表时，标称周期与分项（idle/ramp）不一致"
  - "SPC865 派生斜率/带宽/中心频率与 PDF 数值差约 1%（失败信号）"
  - "要给 SPC865 规格表填 T_timing / chirp 周期"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd8eaae9-6e4c-46f2-bd90-40ab490ef27c
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [spc865-chirp-center-frequency-adc-window]
---

# SPC865 chirp 周期：37.5 µs 与 37.86 µs 不能混用

**主张**：SPC865 资料里同时出现 chirp 周期 `37.5 µs`（脚本里的 `Tpdf`）与 `37.86 µs`（`t_idle=3 µs` + `t_ramp=34.86 µs` 的分项和）。写规格/派生参数时必须选定一个口径并注明来源；本会话规格表取 `37.86 µs`，标为计算值 `C`（`t_idle + t_ramp`），没有把 37.5 µs 直接当 `T_timing`。

**为什么**：两者相差约 0.96%，而斜率、带宽、中心频率都由 `S` 和 `T` 共同决定。若周期用一个值、斜率/带宽用另一个值，派生量之间会互相矛盾；读者也无法判断表里的 `37.5` 是周期、采样窗还是别的配置。

**证据（本会话命令 ↔ 结果）**
- 本会话脚本输出：`Tnom=37.860 us, Tpdf=37.500 us`（`Tnom=idle+ramp`，`idle=3e-6`、`ramp=34.86e-6`）。
- 规格表行：``| 标称 chirp 周期 `T_timing` | 37.86 µs | C | `t_idle + t_ramp` |``。
- 同一份文档的来源表把该行标为 `C`（计算值），与 PDF 原始值分开。

**边界 / 反例**
- 37.5 µs 可能对应另一份波形配置或另一个时间口径（如 ADC 窗），不能仅凭数值差断言 PDF 写错；应先核对来源表和配置。
- 如果板端实测/配置使用 37.5 µs，应以实测为准并在文档中改口径，而不是坚持 37.86。
- 本条只约束 `T_timing` 的表达；斜率/带宽的具体数值仍需按对应 `S` 与周期重算。

**失败信号**
- 同一张表里 `T_timing=37.5 µs`，但 `S`/`B` 是用 37.86 µs 算出来的。
- 派生中心频率/带宽与 PDF 差约 1%，却找不到周期口径差异。
- 文档只写“37.5 µs”或“37.86 µs”，没有说明来源/计算方式。

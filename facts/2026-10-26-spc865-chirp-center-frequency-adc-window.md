---
id: spc865-chirp-center-frequency-adc-window
type: fact
status: validated
scope: project:spc865
domain: radar-signal-processing
tags: [spc865, fmcw, chirp, center-frequency, adc-window, waveform]
triggers:
  - "给 SPC865 写/审测距、测速、测角公式，需要确定载频 f_c"
  - "看到 SPC865 资料里的 80.061235/80.174703/80.350314 GHz 或标称 80 GHz，不确定该用哪个"
  - "SPC865 相位/速度换算结果与参考实现差一个与载频成比例的系数（失败信号）"
  - "从两份 SPC865 PDF 整理波形参数表，要填 chirp 中心频率"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd8eaae9-6e4c-46f2-bd90-40ab490ef27c
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [radar-derived-param-mhz-hz-unit-slip]
---

# SPC865 的 chirp 中心频率是 ADC 窗中心值，不是标称 80 GHz

**主张**：SPC865 三个波束的 chirp 中心频率 `f_c` 分别为 `80.061235` / `80.174703` / `80.350314` GHz，而不是标称起始频率 `80 GHz`；它们对应 ADC 采样窗中心，满足 `f_c = f0 + S·(t_adc + Ns/(2·fs))`。写测距、测速、测角公式时应使用 `f_c`。

**为什么**：FMCW 的相位/多普勒换算用的是 chirp 实际中心频率。若把 `f0=80 GHz` 当载频，波长会偏大，速度/相位类派生量按同一比例偏小；三个波束的偏差还不同（约 61/175/350 MHz），不能用一个全局修正。

**证据（本会话命令 ↔ 结果）**
- 本会话复算输出：`S=3283.023925781 GHz/s`、`fc_adc=80.061238893 GHz`、`fc_chirp=80.0...`；PDF 侧取值为 `[80.061235e9, 80.174703e9, 80.350314e9]`。
- 规格文档 §2 写明：“为什么 `f_c` 用 ADC 窗中心：两份 PDF 的 `80.061235/80.174703/80.350314 GHz` 精确等于 `f0 + S·(t_adc + Ns...`”。
- 用 `f0=80e9`、`S=3283.023925781 GHz/s`、`t_adc=5e-6`、`Ns=1024`、`fs=37.5e6` 复算：`80e9 + S·(5e-6 + 1024/(2·37.5e6)) = 80.061235 GHz`，与 PDF 值一致。

**边界 / 反例**
- 这三个值对应 SPC865 当前 PDF 波形配置；若板端实际 `S`/`t_adc`/`Ns`/`fs` 不同，应按实际配置重算，不能直接套用。
- `f_c` 是 chirp 中心频率，不是 80 GHz 起始频率，也不是 ADC 采样率；不要和 `f0` 混用。
- PDF 值只到 6 位小数，复算会有几 kHz 的打印舍入差。

**失败信号**
- 代码/文档里速度或相位换算用 `80e9` 作为载频。
- 三个波束的相位/速度结果出现与 `80.061/80.175/80.350` 比例一致的固定偏差。
- 波形参数表只填了 `f0=80 GHz`，没有 `f_c` 行。

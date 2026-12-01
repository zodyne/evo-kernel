---
id: awr2x44p-freqslope-code-quantized
type: lesson
status: candidate
scope: project:afm761-dev
domain: radar-waveform
tags: [awr2x44p, freqslope, profilecfg, quantization, register-code]
triggers:
  - "写/改 awr2e44p 的 profileCfg，把目标斜率（MHz/us）直接当实际斜率用"
  - "算 rampEndTime / 带宽 / 距离刻度时只有 target 没有 actual（失败信号：与实测或手册差一点）"
  - "要确认 TI mmWave 的 freqSlopeConst 是不是 1:1 的 MHz/us"
  - "换 profile 后距离维刻度整体偏，却查不出哪一步算错"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:df649cc6-6b1e-4706-bdee-d4085761b62f
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [radar-derived-param-mhz-hz-unit-slip, spc865-chirp-period-37p86-vs-pdf-37p5]
---

# profileCfg 的 freqSlopeConst 是离散码字：请求斜率会被吸附，必须用 actual 反算带宽/时序

**主张**：TI mmWave 的 `profileCfg` 收的是 **freqSlopeConst 码字**，不是 MHz/us 实数；目标斜率换算出的 ideal code 可能不合法，会被吸附到最近的合法码，实际斜率因此偏离请求值。后处理（rampEndTime、带宽、距离刻度）必须用**码字反算出的 actual 斜率**，不能沿用 target。

**为什么**：码字是定值量化，且合法码在码空间里不连续——ideal code 落在空档时只能取邻近合法码，偏差不会报错、也不会被 CLI 拒绝，只会静静进到波形里。只把 target 写进计算链，误差就跟着 rampEndTime/带宽一路传到距离标定，事后极难归因。

**证据（切片命令 ↔ 结果）**

- `mss/cli_mmwave.c:192` 的用法串是 `<profileId> <startFreq> <idleTime> <adcStartTime> <rampEndTime> <txOutPower> <txPhaseShifter> <freqSlopeConst…>` —— 该字段是码，不是物理斜率。
- 第一段 python 探针（`python3 -I - <<'PY'`，脚本先枚举一批 excluded 码、再对每个目标斜率求 nearest valid）输出：
  `target 250.30 MHz/us -> ideal code 5184, nearest valid 5184, actual 250.278 MHz/us (factor 5184)`，紧接 `target 266.00 MHz/…`。
- 第二段同一思路的探针输出成对四元组：`225 4660 4672 225.563…`，即**目标 225 MHz/us → ideal code 4660 不合法 → nearest valid 4672 → 实际 225.563 MHz/us**（+0.25%）；同批 `248.737 5152 5152 248.7373…`、`250.282 5184 5184 250.2…` 是 ideal 正好合法的对照。
- 随后一张派生表以 `S_actual` 为列头：`R_target S_actual T_adc N B_actual ramp_end T_chirp R_if R_fft sweep`，首行 `12.0 250.278 4.00 …` —— 会话正是用 actual 斜率往下算，而不是 target。

**边界 / 反例**

- 两个偏差量级差很多：250.30→250.278 只有 0.009%，225→225.563 是 0.25%；不能因为看到过前者就认为量化误差可忽略。
- 切片只保留了探针输出，**没有保留合法码表的出处**；换 DFP/ICD 版本或换器件（AWR2944 / AWR2x44P）前要重新确认码表，不要把这组码值当跨型号常量。
- 本条只主张「用 actual 算派生量」，不主张某个具体斜率/码字对应关系；复用前重跑探针。

**失败信号（未来命中即该想起本条）**

- 报告/代码里只有 target slope，rampEndTime 或带宽是按 target 反算的。
- 换 profile 后距离刻度整体偏一个固定比例，但 FFT/CFAR 代码看不出问题。
- 认为 `freqSlopeConst` 写多少 MHz/us 芯片就跑多少。

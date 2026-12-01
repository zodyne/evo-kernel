---
id: awr2x44p-min-chirp-cycle-13p5us
type: fact
status: validated
scope: project:afm761-dev
domain: radar-waveform
tags: [awr2x44p, chirp-timing, dataset, frame-budget, duty-cycle]
triggers:
  - "算 AWR2x44P 帧时间/占空比，需要单 chirp 的时间下限"
  - "按 1 GHz 带宽排 chirp 时序，怀疑 rampEnd/idle 已压到芯片下限"
  - "看到 Minimum chirp cycle time 表，要确认 AFM761 当前 legacy chirp API 的取值"
  - "想把 chirp 压到 10 µs 以内来提高帧率"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:df649cc6-6b1e-4706-bdee-d4085761b62f
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [spc865-chirp-period-37p86-vs-pdf-37p5, radar-derived-param-mhz-hz-unit-slip]
---

# 1 GHz 带宽 + legacy chirp 配置下，xWR2x4xP 最小 chirp cycle 是 13.5 µs

**主张**：xWR2x4xP（AFM761 所用器件）在 **1 GHz 采样带宽、legacy chirp 配置**（AFM761 当前使用的 API）下，最小 chirp cycle 为 **13.5 µs**。排帧时间时这是单 chirp 的硬下限：chirp 数 × 13.5 µs 就是帧内不可压缩的波形时间，任何 rampEnd/idle/adcStart 的组合都不能把它压得更短。

**为什么**：帧时间预算（如 67 ms 量级）里最容易出错的是把「按斜率算出的 ramp 时间」当成 chirp 周期，忽略了芯片对 chirp cycle 的下限；一旦 chirp 数多，13.5 µs 的地板会直接吃掉预算，参数再优化也救不回来。把这条当下限写进计算，才能在改 chirp 数/带宽前就知道可行域。

**证据（切片命令 ↔ 结果）**

- 表位置（宿主 DFP <ip>）：`rg -n "Minimum chirp cycle time|Typical chirp…" …/mmwave_dfp_02_04_17_00/…/rl_sensor.h` → `7327:<caption id="chirpCycleTime">Minimum chirp cycle time for xWR2x4xP devices </caption>`、`7329:<tr><td>Typical chirps<…`。同一张表在编译镜像的 <ip> 里位于 `rl_sensor.h:7351`。
- 会话内的子代理报告与交叉核对：`===== CROSSCHECK ===== - [confirmed] 1 GHz 带宽 chirp 的最小 chirp cycle（legacy chirp 配置，AFM761 当前使用的 API） value: 13.5 us`；对应单份报告里为 `[likely] (结论) 1 GHz 带宽下最小 chirp 时间 value: 芯片最小 chirp cycle 为 13.5 us（legacy chirp 配置；advanced…`。

**边界 / 反例**

- 数值来自会话内对 `rl_sensor.h` 表的抽取与交叉核对，切片只保留结论行，**没有保留表体**；正式引用前回查该表（注意 DFP 版本）。
- 仅对 **legacy chirp 配置**成立；切片里 `advanced chirp` 那一支被截断，本条目不给 advanced 配置的数值，也不假设它更小或更大。
- 13.5 µs 是 **chirp cycle**（周期）下限，不是 ramp/ADC 采样窗口下限；不能直接拿它当有效采样时长。
- 不同带宽档位（非 1 GHz）另有取值，本条不外推。

**失败信号（未来命中即该想起本条）**

- 帧时间表里单 chirp 时间小于 13.5 µs，却没有任何「advanced chirp / 特殊模式」的依据。
- 讨论「提高帧率」时只调 idleTime/rampEndTime，没先检查是否已撞 chirp cycle 下限。

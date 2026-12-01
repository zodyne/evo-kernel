---
id: range-walk-limits-two-target-resolution
type: lesson
status: candidate
scope: global
domain: radar-dsp
tags: [fmcw, range-resolution, range-walk, two-target, cfar, moving-target]
triggers:
  - "用 c/2B 理论分辨率宣称 FMCW 能分辨 0.3 m 双目标，准备写进报告"
  - "双目标距离分辨实验里峰数=1、ΔR=NaN、谷深=0 dB（失败信号）"
  - "50 km/h 运动目标做近距离双目标分辨，帧内距离游走接近或超过目标间距"
  - "理论分辨率 0.1875 m，实测却分不开相距 0.3 m 的两个目标"
  - "对比静止与运动场景的双目标分辨结果，结论不一致"
created: 2026-11-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6df003af-5899-4fb6-ae0a-a9239915fabb
last_verified: 2026-11-04
superseded_by: null
schema_version: 1
related: [range-walk-peak-loss-db-anchor, cross-frame-range-gate-must-track-target]
---

# 帧内距离游走大于目标间距时，理论分辨率再高也会并峰

**主张**：FMCW 双目标距离分辨不能只用 `c/(2B)` 下结论；先算帧内距离游走 `v·T_frame`，当游走接近或大于目标间距时，运动会把两个目标抹成一个峰。本例 50 km/h、0.3 m 间距下距离游走 0.48 m，实测峰数=1、ΔR=NaN、谷深=0.00 dB，尽管理论单 chirp 分辨率是 0.1875 m。

**为什么**：`c/(2B)` 假设目标在相干处理时间内静止。运动目标在帧内跨距离 bin，两个相近目标的回波会重叠/展宽，峰值检测或 CFAR 只看到一个峰；此时再高的理论分辨率也不能保证实测可分辨。先把游走补偿掉，或把速度降到 `v·T_frame` 远小于间距，才谈得上验证 0.1875 m 的分辨能力。

**证据（切片命令 ↔ 结果）**：

- 设计核算：`frame1: Ts=21.333us K=3.7500e+13 realB=800.0MHz res=0.1875m ...`。
- 双目标实验：`对照(50 km/h, 0.3 m): 峰数=1, 测得ΔR=NaN m, 谷深=0.00 dB, 距离游走=0.48 m`。
- 同一轮检测矩阵在更近间距下也是单检测：`0.10 1 NaN 0.00 融合`、`0.15 1 NaN 0.00 融合`（与 0.3 m 的单峰结果同向）。

**边界 / 反例**：

- 本例是 50 km/h 运动目标；静止双目标在同一处理链下可能分辨，不能把 0.3 m 失败外推到静止场景。
- 0.48 m 是本次帧参数下的游走；换 T_frame/速度要重算，不能直接引用。
- 峰数=1/ΔR=NaN/谷深=0 dB 也可能来自 CFAR 门限、窗函数或两目标幅度差；先排除这些，再归因走动。本条只证明“游走大于间距时不能拿理论分辨率下结论”。

**失败信号**：

- 报告写“理论分辨率 0.1875 m，因此可分辨 0.3 m”，但实验只有单峰/ΔR=NaN。
- 双目标实验只报检测数，不报峰数、谷深、ΔR 和距离游走。
- 静止场景通过，就直接外推到运动场景。

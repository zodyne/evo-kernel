---
id: ccm-frame-freq-drift-4vb-not-2vb
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-signal-processing
tags: [ccm, stepped-frequency, phase, doppler, simulation, validation]
triggers:
  - "写/审 CCM 步进频的帧内瞬时频率漂移或慢时间二次相位公式"
  - "文档里出现 2v·B_CCM/c 或『22 m/s 时约 2.4 bin』的说法（失败信号：与时域仿真实测差 2 倍）"
  - "想知道步进频帧内频率漂移会不会导致谱峰展宽、量级多少"
  - "用 tx_phase_cycles 对雷达仿真相位模型做数值求导核验"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:644ccb0a-4a5b-4a9f-893b-5eac3339d697
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [lesson-2026-09-26-ccm-coupling-doc-repro]
---

# CCM 帧内瞬时频率漂移是 4v·B_CCM/c，写成 2v·B_CCM/c 差 2 倍

## 主张

CCM（步进频）体制里被忽略的 m·Δf × 运动项会产生慢时间二次相位，使帧内瞬时频率发生漂移。按 2v·B_CCM/c 估算会小一半：时域仿真对 `tx_phase_cycles` 数值求导，v=22 m/s 时实测漂移 219.7 Hz（4.725 个慢时间 bin），与 4v·B_CCM/c（220.0 Hz）、bin 域 4ΔfvTcN²/c（4.737 bin）一致；2v·B_CCM/c 只有 110.0 Hz（≈2.4 bin）。v=30 m/s 实测 6.443 bin。文档/推导里出现 2vB/c 或 2.4 bin 即旧的错误结论。

## 证据（命令 ↔ 结果）

- `python3` 导入 `ccm_radar.frontend.tx_phase_cycles` 做数值求导：`v=22.0: 实测瞬时频率扫过 4.725 bin = 219.7 Hz；4ΔfvTcN²/c = 4.737 bin；2vB/c = 110.0 Hz, 4vB/c = 220.0 Hz`；`v=30.0: 实测瞬时频率扫过 6.443 bin`。
- 修正前 `信号处理流程重构说明.md` 写的是「瞬时频率在一帧内漂移 2v·B_CCM/c（22 m/s 时约 110 Hz ≈ 2.4 bin），导致谱峰展宽」，随后用脚本替换。
- 替换后回归：`python3 -m pytest -q tests test_ccm_ddm_sim.py` → 35 passed。

## 反例 / 边界

- 漂移 ∝ v，静止目标（v=0）看不出来；只用静止用例自检相位模型不会暴露这个因子错误。
- 探针测的是仿真器自己的相位模型：若仿真器漏项，探针会与错误理论“自洽”。本例实测 4.725 bin 与闭式 4.737 bin 相差 <0.3% 才算互证。
- 这条只约束“帧内瞬时频率漂移”这一项；测距-测速联合解耦的观测方程另算。

---
id: coupling-theory-needs-delta-f-control-group
type: lesson
status: candidate
scope: project:ccm_sim
domain: simulation-validation
tags: [ccm, fmcw, control-group, theory-vs-measured, validation]
triggers:
  - "给步进频/CCM 距速耦合的解析推论做仿真验证，要在结论里写『已验证』"
  - "想区分耦合效应与实现 bug，却只有一个数据集（失败信号：对不上时无法归因）"
  - "设计普通 FMCW 与 CCM 的对照实验"
  - "实测斜率与闭式理论对不上，要判断是模型错还是数值/场景问题"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:644ccb0a-4a5b-4a9f-893b-5eac3339d697
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [lesson-2026-09-26-ccm-coupling-doc-repro]
---

# CCM 耦合推论验证要带 Δf=1 Hz 的 FMCW 对照组

## 主张

验证步进频/CCM 距速耦合的每条解析推论时，对照组只改一个参数——同一 profile 把 Δf 设成 1 Hz（普通 FMCW；本次 profile 实测 ccm freq_step=977159.25 Hz vs 对照 1.0 Hz）——并对每条推论做实测-理论对拍。没有对照组，实测与期望对不上时无法区分“耦合效应 / 实现 bug / 场景问题”。例：慢时间相位斜率实测 0.130372、0.260755 cyc/chirp，理论 0.130378、0.260756（20 m / 40 m），差 <1e-5。

## 证据（命令 ↔ 结果）

- `python3 -m ccm_radar coupling ...` 输出：`"ccm_20m": {"slope_cyc_per_chirp": 0.1303719312264031, "theory": 0.1303780964797914}`（40 m 同结构）。
- `coupling_summary.json`：`ccm_20.0m 0.130372 0.130378 ...`、`ccm_40.0m 0.260755 0.260756 ...`。
- 两份 capture.json 的 profile 对照：`/profile/freq_step 977159.2503259452 1.0`。
- `docs/ccm_coupling/ccm_coupling.tex` 写明：每个推论都用时域仿真验证，对照组是其余参数完全相同、只把 Δf 设为 1 Hz 的“普通 FMCW”。

## 反例 / 边界

- Δf=1 Hz 是“近似 0”而非 0；要严格的零耦合对照需按 Δf=0 解析外推。
- 斜率对拍只覆盖线性项；二阶项与速度模糊项要另设探针，不能由斜率对拍代偿。

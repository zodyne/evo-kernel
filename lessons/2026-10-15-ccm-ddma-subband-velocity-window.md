---
id: ccm-ddma-subband-velocity-window
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-simulation
tags: [ccm, ddma, subband, velocity-ambiguity, prf, simulation, k4]
triggers:
  - "用 ccm_sim 的 DDMA 子带解调去解速度模糊，目标 |v| 接近或超过 11.5 m/s（失败信号：K4 正确率从 6/6 掉到 2/6）"
  - "评估 ccm_sim 的 K4 / 大斜率方案的解速度模糊范围"
  - "看到『DDMA 子带 PRF/6 = 5952.4 Hz → 速度 11.52 m/s』这组设计数字，要判断速度边界在哪"
  - "vwindow 扫描里 |v| 从 11→12 m/s 正确率断崖式下跌，要区分是子带窗口还是算法退化"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e4dfee51-d62d-4013-b7bf-31d5a58dbcd6
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [ddm-max-radial-vel-missing-subband-factor, ccm-frame-freq-drift-4vb-not-2vb, ccm-caso-default-dense-target-loss]
---

# ccm_sim 的 DDMA 子带速度窗口 = PRF/6 ≈ 11.52 m/s：K4 在 11 m/s 内 6/6，12 m/s 掉到 2/6

**主张**：在 ccm_sim 的 DDMA 子带解调设计里，子带带宽 PRF/6 = 5952.4 Hz 对应速度不模糊窗口 11.52 m/s；vwindow 扫描实测 K4 方案在 |v| = 5/10/11 m/s 时解模糊正确 6/6，|v| = 12/15 m/s 时掉到 2/6——跨过子带窗口即失效，这是设计边界而不是算法退化。

**为什么**：DDMA 把各 TX 调制到互不重叠的多普勒子带，子带宽度只有 PRF/6，单个子带能表示的速度范围随之缩到 λ/2 × PRF/6；目标真速度超出该窗口后子带判决无法对上，正确率断崖。本会话用这组边界解释「两种模糊能同时解开、但可解范围有总量上限」，并据此给 K4/大斜率配置标定适用范围。

**证据（切片命令 ↔ 结果）**
- `python3 docs/bandwidth/q2_design.py` → `DDMA 子带 PRF/6 = 5952.4 Hz → 速度 11.52 m/s，CCM 距离项 25.57 m K=1 Δf=977.2 kHz：快时间折叠 (513.63 m, -231.34 m/s)，PRF 折叠 (-0.611 m…`（子带窗口的设计值）。
- scratchpad ddma 探针 → `DDMA band = PRF/6 = 5952.4 Hz -> velocity 11.52 m/s, CCM range-term 25.57 m`（同一数字，独立脚本复现）。
- `time python3 docs/bandwidth/q2_ddma.py vwindow 2>&1 | tail -8` → `K4 |v|= 5 m/s：正确 6/6  K4 |v|= 10 m/s：正确 6/6  K4 |v|= 11 m/s：正确 6/6  K4 |v|= 12 m/s：正确 2/6  K4 |v|= 15 m/s：正确 2/6 …`（实测窗口内侧全对、外侧崩）。

**边界 / 反例**
- 每个速度点只有 6 次试验、单一场景/单次会话；2/6 的残余不是 0，不能当作「12 m/s 完全不可用」的统计结论。
- 窗口值随波形参数变：PRF 改成别的值、子带数不是 6，11.52 m/s 这个数要重算。
- 本条只记录 vwindow 指标下跌的位置；「具体是哪个子带判决先错、错成哪个基带」切片里没有拆解。
- 会话里另有 K1/K2 解模糊正确 60/60、密集场景 199/200 的结果，属于其它配置，不能拿来外推本条窗口。

**失败信号（未来命中即该想起本条）**
- 用子带解调方案评估 |v| ≥ 12 m/s 的目标，正确率突然只剩零头。
- 有人把 PRF/6 的子带宽度当成整个 PRF 的速度窗口来报（速度报告量级差 num_subbands 倍）。
- K4/大斜率方案验收指标只报窗口内点位，没标 |v| 覆盖范围。

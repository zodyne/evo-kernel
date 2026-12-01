---
id: task-supplied-criterion-inequality-direction-error
type: lesson
status: candidate
scope: global
domain: agent-workflow
tags: [task-intake, criterion, inequality, verification, subagent]
triggers:
  - '拿到带『关键判据 / 验收阈值 / 不等式』的分析或几何任务，准备直接按判据推导'
  - '子代理汇报『核验先行发现任务给出的判据不等号方向写反』'
  - '按任务给出的判据算出的结论与仓库代码口径相反（失败信号），或按判据筛出来的集合为空/全集'
  - '派发/转述一道带明确数学判据的几何或算法研究任务'
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:0b7fb0ab-87c6-462b-ad4d-82107d25accc
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [check-expected-state-must-flip-with-design-decision, design-review-cross-check-implementation]
---

# 任务给出的关键判据本身可能写反（本次不等号方向反了）：先按仓库口径核验判据再解题

**主张**：接到带明确数学判据（不等式/阈值）的任务时，先按仓库代码口径核验判据本身是否正确，再按它推导。本次一个下游几何任务（`compute-next-revision-geometry`）给出的关键判据不等号方向与仓库口径相反；子代理的『核验先行』在解题前把它拦了下来，否则整轮研究会朝反方向得出结论。

**为什么**：判据在任务转述/派发链里经过多手，方向（≥ / ≤）很容易被抄反；按错误判据做题会得到貌似自洽但结论相反的结果，而且错误在结果层很难暴露（推断链条本身是自洽的）。仓库里的参考实现（本次口径为 `spc865/grating.py:79-88` 与 `docs/SPC865_COARRAY_DOA`）是判据的权威来源，核验成本通常只有一条边界值/单调性对照。

**证据（切片）**
- 子代理输出 JSON 中的摘要原文（切片里该行已被截断）：`### compute-next-revision-geometry [SUMMARY] 核验先行：任务给出的关键判据不等号方向写反了——按仓库口径（spc865/grating.py:79-88；docs/SPC865_COARRAY_D…`。
- 会话末条 assistant：`核实完毕，全部成立。以下是结论。` —— 顶层 agent 复核后确认该发现成立。
- 注意：切片中没有直接展示「被写反的那条不等式 vs 代码」对照的命令+结果，因此本条 `verified_by` 标 `human`（判断级证据），不是 `command`。

**边界 / 反例**
- 本条的教训是『先核验判据本身』，不针对某条具体不等式；切片未给出被写反判据的完整内容，不要据此引用具体不等式。
- 判据即使由用户当场口述/手写（而非多手转述）也可能写反；对照仓库口径仍值得先做。
- 若判据完全来自仓库内既有测试/常量（无外部转述），风险低，可跳过此核验。

**失败信号（未来命中即该想起本条）**
- 按任务判据推出来的结论与仓库代码/文档口径相反，或按该判据筛出的集合为空/全集。
- 任务里写『关键判据：X ≥ Y』却没给任何出处（文件:行号）。

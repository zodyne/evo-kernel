---
id: sil-reference-mode-test-side-independent
type: lesson
status: candidate
scope: global
domain: verification
tags: [sil, reference-mode, test-oracle, golden-reference, independence]
triggers:
  - "给场景级 SIL 或端到端回归设计参考模式（参考实现）"
  - "设计说明书要求用库自身的策略组合复现参考实现的行为"
  - "SIL 逐格比对结果恒等，想据此宣布整链正确（失败信号：参考与被测同源）"
  - "决定参考模式放测试侧独立实现，还是做成库里的一个配置/策略组合"
  - "新增或修改 SIL 黄金参考链，担心它和被测链路共享同一份缺陷"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:ba506484-4a08-4a57-8ae7-72030f4d5ec6
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
related: [fft-memcmp-self-consistency-no-golden-binding]
---

# 参考模式必须在测试侧独立复现，不能由库自身的策略组合拼出来

**主张**：SIL 的「参考模式」若是用被测库自己的策略组合搭出来的，它就是自证循环——参考与被测共享同一批缺陷，差分恒为空也说明不了正确性。参考实现要在**测试侧独立写一份**（float64、不做任何优化的直接实现），作为黄金链与被测链路逐格比对。本会话把这个裁决落成 ADR 0007，并改掉了设计说明书原来的写法。

**为什么**：SIL 唯一的价值是「独立口径」。一旦参考模式的每一级都调用库的 stage/trait，库在某一级的偏差会同时出现在参考侧，差分被抵消；此时测试通过只证明「库和自己一致」。独立复现才有独立的算错方式，逐格差异才能定位到具体一级。

**证据（切片命令 ↔ 结果）**：
- `cat > docs/adr/0007-reference-mode-in-sil-test-side.md`，标题即结论「参考模式在 SIL 测试侧独立复现，不作为库的策略组合」，正文首句为「设计说明书原写『参考模式以策略组合复现参考实现的行动…』」——说明这是对原设计的**推翻**，不是补充。
- `tests/sil/sil_refmode.h` 头注释：「在测试侧独立复现参考实现的处理行为」。
- `tests/sil/sil_golden.h` 头注释：「场景级 SIL 的黄金参考链（配置 WS）：float64、不做任何优化的直接实现」。
- 同一目标里两个 TU 并存：CMakeLists 第 150 行 `add_executable( mmw_sil_tests tests/sil/test_sil_platform.cpp tests/sil/test_sil_refmode.cpp )`。
- 收尾取证命令结果：`evidence/sil-refmode/run.txt:[ PASSED ] 3 tests. evidence/sil-platform/run.txt:[ PASSED ] 7 tests. == 校验通过 == ci rc=0`。

**边界 / 反例**：
- 独立复现的代价是两份代码要同步演进：库行为**有意**变更时，参考链必须同步改，否则会得到大量「合理差异」。ADR 把边界定成「参考模式留在测试侧、不进库」，正是为了不让它变成库的第二实现。
- 逐格比对恒等**不足以**单独证明正确；它只证明两边一致。要防「两边一起错」，仍需外部锚点（实录数据、手算样例、上游参考文档）。
- 该裁决来自本项目（配置 WS、场景级 SIL）；换项目时「测试侧独立实现」未必是唯一解，但「参考不得由被测物拼成」是可迁移的判据。

**失败信号**：任务书或设计文档写「参考模式以策略组合复现参考实现的行为」；或者 SIL 差异为零被当作链路正确的充分证据，而参考侧拿不出任何库外口径。

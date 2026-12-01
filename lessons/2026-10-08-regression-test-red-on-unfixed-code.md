---
id: regression-test-red-on-unfixed-code
type: lesson
status: candidate
scope: global
domain: testing
tags: [regression-test, red-green, reverse-control, bug-fix]
triggers:
  - "给已定位的 bug 补回归测试，准备改完代码再一起跑测试"
  - "新写好的测试第一次运行就全绿，从没在未修复代码上失败过（失败信号）"
  - "修复提交里同时含代码改动与新测试，却拿不出新测试曾失败的证据"
  - "新增的计数 / 集合类断言不确定有没有判别力"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:56a5d599-ed79-46bb-9192-d0243f2ff58e
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [mutation-testing-verifies-tests-catch-bugs]
---

# 给 bug 补回归测试：先在未修复代码上跑红（反向对照），再落修复转绿

**主张**：新增一条抓已定位 bug 的回归测试后，第一步不是修代码，而是在**未修复的代码上运行它**，确认它以预期断言失败（反向对照 / red）；修复后再确认转绿。缺少这段「修复前红」的证据，就无法区分「测试真抓到了 bug」和「测试恒绿 / 没接到被测路径」。

**证据（本会话命令 ↔ 结果）**：
- 先加测试（还没改代码）：`printf '# DML / MUSIC 的帧级 Process:多检测同时在场时,range / SNR / 噪声必须原样带到各自的输出点。\nalgommw_test(integration doa_process)\n' >> python/tests/integration/CMakeLists.txt`
- 在未修复代码上运行：`=== 反向对照:未修复的代码上,新测试必须失败 === Assertion failed: (aulCount[ j ] == 2U), function vTestDmlProcess, file test_doa_process.c,` —— 测试按预期红。
- 修复后重跑：`=== 新测试(修复后) === 退出码: 0 100% tests passed out of 25` —— 转绿。

**边界 / 反例**：
- 只适用于「已有一个可触发的失败路径」的 bug 修复；纯新增功能没有未修复版本可对照。
- 测试红在编译失败 / 环境缺失上不算有效反向对照，必须是断言失败；本会话后续也出现过测试文件 `use of undeclared identifier` 的构建失败，那属于接线错误，不是判别力证据。
- 红一次只证明该用例接上了这条路径；单个用例是否覆盖同类 bug 的其他分支，仍需「改坏守卫应失败」的变异验证（见 related）。

---
id: default-config-pass-does-not-cover-variants
type: lesson
status: candidate
scope: global
domain: testing
tags: [coverage, gcov, variant, non-default-config, review]
triggers:
  - "只有默认配置的 ctest / 测试全绿，准备在评审结论里写某个变体 / 可选路径可用"
  - "行覆盖显示变体实现 0% 或个位数，但测试全绿（失败信号）"
  - "变体栈从未被执行过，却按已测处理"
  - "需要给非默认配置（如 music / dml、不同 variant）补实跑证据"
  - "gcda / 覆盖数据只来自默认 ctest，却想据此判断覆盖度"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:56a5d599-ed79-46bb-9192-d0243f2ff58e
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# 默认配置全绿 ≠ 变体已测：先用行覆盖找出 0% 路径，再逐个变体实跑

**主张**：默认构建、默认配置的测试全绿不能作为「变体可用」的证据。正确路径是：用带 `--coverage` 的构建统计行覆盖（gcda），先把 0% / 低覆盖的变体栈找出来，再用无头驱动把每个非默认配置各跑一遍——「变体已测」必须落在这两类硬证据上，而不是落在「ctest 全绿」上。

**证据（本会话命令 ↔ 结果）**：
- 覆盖构建与统计：`100% tests passed out of 24 ... gcda 文件数 49`；汇总表出现 `dpu/doa/music.c 11.8% 127`、`eChainToWorld 0.0% 未覆盖≈19/19 行` 等 0 覆盖函数。
- 评审文档对变体栈的修正条目：旧文本 `**变体栈(约 270 行)在任何路径下都没被执行过**` 被改写（`ok`），说明该结论来自本轮实际覆盖统计。
- 变体实跑矩阵（无头驱动）：`OK music DRIVER OK frames=300 points=12553 trackrows=0 OK dml DRIVER OK frames=300 point...`；另有默认 beam 对照 `DRIVER OK frames=300 points=7794 trackrows=487`。

**边界 / 反例**：
- gcda 只反映「这次构建 + 这批测试」的执行面；换构建目录 / 换测试集前要重新统计，不能沿用旧覆盖率。
- 变体实跑证明「路径被执行、不崩、有输出」，但不等于数值正确；正确性仍需与参考实现 / 基线对拍（属于另一类闸门）。
- 0% 覆盖也可能是编译期宏裁掉、或入口从未被测试驱动；先确认它在目标构建里应存在，再补跑。

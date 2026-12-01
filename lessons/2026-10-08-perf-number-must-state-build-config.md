---
id: perf-number-must-state-build-config
type: lesson
status: candidate
scope: global
domain: documentation
tags: [performance, build-config, docs, benchmark-hygiene]
triggers:
  - "把单帧耗时 / 吞吐 / 性能余量写进 README、手册或评审结论"
  - "文档里的性能数字没写 -O0 / -O3 或 Debug / Release（失败信号）"
  - "复测结果与文档数字差几倍，怀疑文档拿的是调试构建数据"
  - "同一性能数字在不同文档 / 汇报里对不上"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:56a5d599-ed79-46bb-9192-d0243f2ff58e
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [cmake-default-build-type-no-optimization]
---

# 性能数字入文档必须绑定构建口径：-O0 的 14.6ms 不是 Release 的 ~2.5ms

**主张**：写进文档 / 汇报的单帧耗时、吞吐、余量，必须在同一处标明构建口径（优化级别 / Debug-Release）与测量对象；否则调试构建（-O0）的数字会被读者当成发布性能，实时余量的判断会差数倍。

**证据（本会话命令 ↔ 结果）**：
- 扫描发现文档里的性能声明没带口径：`grep -n "14ms\|余量 3.5\|余量3.5" docs/handbook.md docs/flow.md README.md .claude/CLAUDE.md` → `docs/handbook.md:170: **~14ms / 预算 50ms**(余量 3.5x),所以 1x 实时是真跑得动的,不是标称。`
- 更正提交：`6422723 docs: 手册里 SR61 单帧耗时更正为 Release 口径(~2.5ms),-O0 的 14.6ms 只作对照`。

**边界 / 反例**：
- 不是要求文档写完整的 benchmark 方法论；标出「构建类型 + 机器/数据口径」即可。
- -O0 数字并非不能出现，但必须显式标注为对照（本会话正是把它保留为「-O0 的 14.6ms 只作对照」）。
- 该条只管「数字带不带口径」；替换旧数字后是否与新口径一致，仍要用同口径重测确认（见 related：构建默认类型不写清会拿到 -O0 产物）。

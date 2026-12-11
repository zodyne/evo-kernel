---
id: half-done-refactor-stale-field-refs
type: bullet
status: validated
scope: global
domain: refactor
tags: [重构, 残留引用, 端到端, 打包]
triggers:
  - "重构数据结构/字段名之后，单元测试全绿但真实流程报 KeyError"
  - "打包脚本改了结构，测试只覆盖到单元层"
  - "重建数据包时在第一个场景就报旧字段不存在"
  - "重构后想用「单元测试过了」当完成证据"
created: 2026-10-23
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-23-01-28-11-370-akfh
last_verified: 2026-10-23
superseded_by: null
schema_version: 1
related: [dead-code-ref-scan-must-cover-tests-and-archive-docs]
---

# 改一半的重构：单元测试覆盖不到端到端打包路径，旧字段引用要等真跑一次重建才炸 —— 先 grep 旧字段名再跑真实重建

改完一半的重构，后面的代码仍引用旧结构(如 points["flags"])：单元测试没覆盖端到端打包路径(需要原始录制和动态库)，是重建数据包时才在第一个场景报错的。重构打包脚本后先 grep 旧字段名，再跑真实重建；报错后若前几段产物没动，可只重跑出错的那一段。

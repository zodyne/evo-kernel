---
id: revised-doc-carries-unverified-claims
type: lesson
status: validated
scope: global
domain: doc-audit
tags: [doc-audit, revision, carryover, verification, plan-v1]
triggers:
  - "审计一份被修订过的方案/设计文档（带归档旧版），要判断新版主张是否经过验证"
  - "文档自称『已评审 / 评审后升级 / v2 修订』，想据此认为其中主张已核实（失败信号）"
  - "新版与归档旧版的同一处主张逐字相同，却只被当作新版结论核对"
  - "要把一条已证伪的断言定性成『新版引入』还是『旧版遗留』"
  - "归档/退役旧版文档前，要列出哪些旧主张被新版原样继承"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-e115-7475-af70-369c881d34a9
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [design-review-cross-check-implementation, retire-doc-remeasure-hardcoded-metrics, stamp-baseline-before-review]
---

# 文档的「已评审 / v2 修订」不构成其中主张经过验证的证据

**主张**：修订与评审描述的是**文档动作**，不是实现动作——逐字沿用旧版、却从未落地的断言可以原样进入新版。审计修订版文档时，先与归档旧版对账（同一条主张是否逐字相同），把「新版新增」与「旧版抄来」分开，再逐条到实现层核查；版本状态只能当变更范围提示，不能当证据等级。

## 证据（切片命令 ↔ 结果，逐字）

新版自述（`sed -n '1,60p' PLAN.md`）：
`# algommw → algommw-plus：C++17 重设计 + 原生可视化 · 方案 v2（待审查）` / `> v1 起草：2026-09-17 · **v2 修订：2026-09-18**（评审后升级，原稿留档 PLAN.v1.m…`

旧版同一主张：`rg -n 'NaN' PLAN.v1.md` →
`261:   （复刻 \`test_fft_mixed.c\` 的风格，\`seed=12345\`），包含全零帧、NaN 注入边界、满 \`MAX_DETECTIONS\` 饱和帧——`

新版同一主张：`rg -n 'NaN|nan' PLAN.md` →
`487:    - **LCG 合成**（\`seed=12345\`，复刻 \`test_fft_mixed.c\` 风格）：全零帧、NaN 注入、满 \`MAX_DETECTIONS\` 饱和帧；`

实现层核查：`rg -in 'nan|infinity|quiet' tools/parity/ --no-heading` → `---exit=1`（实现树零命中）。
结论（切片末条 assistant）：`PLAN.md:487 的「NaN 注入」不成立，severity 维持 major`。

即：这条断言横跨 v1→v2 的「评审后升级」，逐字保留，且两次版本里都没有落地。

## 为什么

评审可以只动结构、行文、增删章节；一条从未落地的断言在两次修订之间不产生任何被迫核查的压力——没有谁会因为在文档里再抄一遍它而触发实现检查。把「v2 / 已评审」当验证状态，就会对旧版遗留的主张给出比它应得的更高的信任度，也会把归因搞错（报「新版引入」而实际是旧版遗留）。

## 边界 / 反例

- 逐字相同不自动等于未验证：若两次修订之间该特性确实落地，则属于被验证后沿用——判据仍要回到实现层指认承载（本例是零命中）。
- 按**主张**对账，不按行号：同一句话在 v1 是 261、在 v2 是 487，行号会随章节增删漂移。
- 反向也成立：新版改写过的说法也不能免检——旧版的错误可以被改得更隐蔽，diff 有变化不代表已被核查。

## 失败信号（未来命中即该想起本条）

- 审计报告把一条断言算作「新版结论」，但没有对过归档旧版。
- 拿「文档已评审 / 已升到 v2」当作某主张已被验证的理由。
- 定性一条旧错时，说不出它是「新版引入」还是「旧版遗留」。

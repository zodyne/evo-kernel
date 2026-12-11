---
id: adr-index-list-complete-summary-stale
type: lesson
status: validated
scope: global
domain: documentation
tags: [adr, docs-index, drift, inventory]
triggers:
  - "盘点或维护 ADR 目录的 README 索引，要判它是否与正文一致"
  - "索引摘要写着某决策只到 rN、容量 768，正文其实已记到 r13/r20 并改过容量"
  - "准备在文档盘点结论里写『索引齐全，无需改动』"
  - "接手一个多轮迭代的仓库，靠 ADR 列表判断现行架构约束"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23f55-e9b7-757e-98d6-c88a58530210
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [doc-selfreported-counts-drift, onboard-via-adr-decision-topology]
---

# ADR 索引「条目齐全」不等于「摘要现行」：要按条目号逐条比对正文数字

## 主张

ADR 索引的"条目齐全"与"摘要现行"是两个独立检查项：README 收齐 0001–0022 不代表每条摘要是对的，必须按条目号把索引里的版本号/容量等数字与 ADR 正文逐条比对，否则"索引完整"会掩盖"摘要过期"。

# 为什么

索引摘要读起来像目录元数据（"编号 + 一行结论"），盘点时最自然的动作是核缺号、核顺序，而不是拿它跟每条正文对账；但索引恰是接手者最先读的一页，摘要里的版本/容量一旦落后，错误约束会直接进设计判断。它与正文不符时也不会报错——没有任何机制会让 README 与 body 保持同步。

# 证据（切片末条 assistant 结论）

- 本会话是只读文档盘点，结论第一条即：`docs/adr/README.md` 收齐 0001–0022（列表齐全），但把 0022 写成**仅 r10、容量 768**；而该 ADR 正文第 6–7 条已记录 r13/r20，且第 7 条覆盖了旧容量 ⇒ 索引摘要过期，正文才是现行。
- 同一条结论里还指出 `.claude/CLAUDE.md:23` 的范围说明也停在旧值（切片在此截断），即同一事实存在第二份需要同步的副本。
- 该判断来自助手逐条阅读索引与正文，切片中没有留下取数命令输出，故 `verified_by: human`。

# 边界 / 反例

- 只判"索引有没有缺条目"时不需要逐条比对摘要，此条不适用。
- 修法上优先改索引与各副本里的范围/数字，而不是搬动 ADR 文件；ADR 正文里的历史记录（旧容量）本身是当时的真实记录，不要为了"看起来一致"删掉。
- 若索引与正文同一次提交内改动、且数字一致（参见 `doc-impl-same-commit-rules-out-doc-staleness` 的思路），可排除漂移，不必再逐条核。

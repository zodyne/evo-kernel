---
id: audit-ingested-entries-zone-follows-claim-truth-not-citation-runnability
type: lesson
status: candidate
scope: global
domain: verification
tags: [audit, evidence-fidelity, zone, demote, snapshot, citation]
triggers:
  - "审已入库条目，判它该留在注入集还是降级"
  - "条目的证据引用了已消失的沙箱路径或已被截断的命令"
  - "本机跑不动条目引的那条命令，但主张本身听起来是对的"
  - "审完一批条目，结论全是降级或全是保留，自己也觉得不对劲"
created: 2026-09-22
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-09-22
superseded_by: null
schema_version: 1
related: [rewriting-firsthand-source-two-fixed-failure-modes, evidence-grade-is-command-record-not-observed-wording, proposal-independent-review-before-curate, label-evidence-source-type-per-recommendation]
---

# 审已入库条目：zone 看**主张的真值**，不看**引用的命令能不能重跑**

**主张**：审一批已入库条目时，「证据引的命令被截断 / 沙箱已消失 / 绑在别仓当时 HEAD」是**证据记录**
的问题，**不是**主张真值的问题。把这两件事混起来，会把**本机稳定的工具链/语言真值**
（`-ferror-limit` 上限、rg 引擎方言、git 索引语义…）错误地降级出注入集 —— 那是**在召回侧丢信号**，
而正确的修法是**换证据**（换成自包含最小复现），不是降级。

## 证据（2026-09-22 本轮，命令 ↔ 结果）

同一个晚上、同一位作者，两批条目的结论**相反**，差别不在作者而在**主张真值的类型**：

| 批次 | 条目数 | 审核员 | 结论 |
|---|---|---|---|
| A：我从 prose capture 改写的 8 条 | 8 | 8 + 1 | 8/8 过度概括，**全部需要改写**（其中 2 条我自己宣布「无走形」，被判 significant/mild） |
| B：reflector 从**会话切片**写的 55 条 | 55 | 63 | **零降级**（54 keep-with-fix + 1 keep）—— 主张是工具链/语言真值，病只在证据记录 |

- B 批审核员**自己跑出了最小复现**并把输出写进条目（54 条），把「已死沙箱的证据」换成「可当场重跑的证据」。
- **反向压力实测**：B 批审核员整体偏保守（判 lessons），横切批评员指出他们**拿「引用的命令被截断」
  当 zone 判据**，与 rubric 相悖；并警告「库正因一次加了 56 条 playbook 而召回精度告急 ⇒
  评审偏保守可能是有意的，但那属召回层问题，回归路径是 `evo demote`，不该倒过来当 zone 判据」。
- **我也往另一边错过**：同一晚我先前把 8 条自己写的条目全升了 playbook，被三轮复核逐条打回。

## 判据（可操作）

1. **先问主张的真值属于哪类**：本机工具链/语言/通用方法（→ 可能留注入集），
   还是别仓一次快照 / 已消失沙箱 / 瞬态网络观测（→ 候选区，等复验）。
2. **再看引用**：命令被截断 ⇒ 标出来（它不能照抄重跑），但这只影响**证据等级**（`command`→`human`），
   不单独决定 zone。
3. **能给出自包含最小复现的，就把复现写进条目** —— 这一步同时解决「证据不可重跑」与「该不该留」。
4. 审完自查：**结论若一边倒（全留或全降），先怀疑判据用错了**，别当成结论干净。

## 边界 / 反例

- 反方向同样要防：主张真值绑在**别仓/易失环境**上时（本轮 17 条里 10 条如此），
  **不该**因为「主张听起来对」就留在注入集——本机复跑不出来，就该进候选区。
- 「主张真值稳定」不等于「结论正确」：`data-file-discovery-vendor-prefix-glob-...` 的主张方向对，
  但**归咎的 glob 写错了**（被实测揪出）——真值类型判对了，仍要逐句核。
- 本条自己的 `verified_by: human`：它是对审核结论的语义归纳，给不出单条可复跑命令。

---
id: open-hardware-answer-must-report-bringup-validation-status
type: lesson
status: candidate
scope: global
domain: research-methodology
tags: [open-hardware, validation, bring-up, risk, repo-docs, html-docs]
triggers:
  - "回答开源硬件项目『能不能用 / 值不值得做 / 风险多大』"
  - "只读了 README 就报告开源硬件项目的成熟度（失败信号）"
  - "要在 docs 里定项目是否已实物上板验证（bring-up / release-notes）"
  - "项目文档只有 HTML（docs/*.html），没有 markdown 源可直接 grep"
  - "成本或可得性答完了，但没提『设计是否已在实物上验证过』（失败信号）"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:e081555c-58f7-415f-9e46-307aea621e82
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: [milestone-status-claims-conflict-in-repo]
---

# 开源硬件评估：可得性/成本之外必须单独查 bring-up 文档，报告实物验证状态

**主张**：回答「这硬件能不能买、多少钱、值不值得」时，**可得性与成本只回答了一半**；
必须再查发布/上板类文档（`docs/bring-up.html`、`docs/release-notes.html` 一类），
在结论里显式给出「设计是否已在实物上完整验证」这一项风险判断。README 与开源许可描述的是**设计与来源**，
不构成「东西能用」的证据。

## 证据（本会话）

- 命令：`python3 -c "import re,html,sys; for f in ['docs/bring-up.html','docs/release-notes.html','docs/architecture.html']: t=open(f).read(); t=re.sub(r'<…` 
  → `===== docs/bring-up.html 6809  AERIS-10 Docs | Bring-Up AERIS-10 Docs Architecture Implementation Log Bring-Up Reports R…`
  （该项目把 bring-up / 验证报告做成 HTML 文档，无 markdown 源；脚本去标签后按文件打印字节数与正文）
- 末条 assistant 结论：在给出 8,000–13,000 / 18,000–25,000 美元区间后，专门加了一句
  「**这个设计本身还没在实物上完整验证过，风险不低**」
- 该会话的 5 条硬证据命令里**没有任何 web 抓取**，说明这条验证状态判断来自仓库自带文档，而不是外部评测

## 边界 / 反例

- 本条 `verified_by: human`：切片能证明「查了哪些文档、结论里写了什么风险」，
  但截断的输出里没有逐句引文可复跑，故不标 command。
- 反过来的情形同样要警惕：文档写「已验证 / 已上板」也可能是过期或自述
  （对照 `milestone-status-claims-conflict-in-repo`：同仓库不同文件对里程碑给相反结论时要按当前 HEAD/最新证据定案）。
- 仓库只有 HTML 文档时，去标签读取（`re.sub(r'<[^>]+>', …)` + 记录每文件字节数）是可用的最低成本手段，
  但这类正文属快照，引用前仍应确认文档日期。

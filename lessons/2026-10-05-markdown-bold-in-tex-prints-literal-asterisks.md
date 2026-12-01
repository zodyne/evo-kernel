---
id: markdown-bold-in-tex-prints-literal-asterisks
type: lesson
status: candidate
scope: global
domain: latex
tags: [xelatex, markdown, bold, silent-corruption, tex-authoring, pdf-verify]
triggers:
  - "PDF 里出现字面 ** 星号（失败信号：LaTeX 编译成功、无 warning）"
  - "把 Markdown 草稿或模型产出的带 **粗体** 文本粘进 .tex 报告"
  - "收口 xelatex 报告时想用 grep 确认源码里没有残留的 Markdown 强调标记"
  - "报告编译通过、页数正常，但正文强调文字两边挂着星号"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f79edd26-a6fa-481c-8983-0b579151bd81
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [generated-tex-lint-gate-tab-swallows-macro]
---

# .tex 里的 Markdown **粗体** 会原样印出星号：编译不报错

## 主张

把 Markdown 草稿里的 `**粗体**` 粘进 `.tex`，xelatex 既不报错也不告警，PDF 里原样印出 `**文字**`；收口时要用 `\*\*` 搜源码（或抽 PDF 文本搜星号）并批量替换成 `\textbf{}`。本例一份报告里残留 32 处。

## 证据（本会话命令 ↔ 结果）

- 用 `\*\*[^*]+\*\*` 计数并替换：`替换 32 处 **粗体** -> \textbf{}`，随后 `残留 ** : 0`。
- 替换后同一脚本继续跑构建：`920:OK: teacher_student_design.pdf`（该文档此前已能编译成功，星号是内容错误而非构建错误）。

## 边界 / 反例

- 与 [[generated-tex-lint-gate-tab-swallows-macro]] 同类（编译成功、内容静默损坏）但成因不同：那条是 TAB 吞掉宏名，本条是源码里根本没有 LaTeX 强调命令。两者都应在「源码/产物 grep」侧设门禁，而不是靠退出码。
- 只在正文段落里成立；代码块/verbatim 里故意写的 `**` 是合法内容，替换前要看上下文（本例替换是脚本按正则批量做的，需先确认没有代码样例）。

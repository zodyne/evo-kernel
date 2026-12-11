---
id: latex-log-undefined-grep-hits-font-warnings
type: lesson
status: validated
scope: global
domain: latex
tags: [xelatex, latex-log, cross-reference, grep, false-positive, font-warning]
triggers:
  - "用 rg/grep 'undefined' 扫 xelatex 日志判断交叉引用有没有未解析（失败信号：命中行其实是 Font shape ... undefined）"
  - "构建摘要显示未解析引用 N>0，但正文/PDF 里找不到任何 ?? 或 Reference undefined"
  - "要把「编译成功」收口成「错误 0 / 未解析引用 0」，需要一条不会误报的机械判据"
  - "中文 LaTeX 文档用 STSong/其他字体，日志里出现 LaTeX Font Warning: Font shape ... undefined"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f79edd26-a6fa-481c-8983-0b579151bd81
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [latex-cross-doc-label-renders-question-marks]
---

# 判「未解析引用」不要 grep undefined：字体警告会假阳性

## 主张

用 `rg -c 'undefined' <xelatex log>` 检查未解析引用不可靠：中文文档的字体警告 `LaTeX Font Warning: Font shape `TU/STSong(0)/b/it' undefined` 同样含 undefined，会把已收敛的构建误报成「还有未解析引用」。判未解析引用应 grep `Reference .* undefined`（或看 latexmk 的 `failed to resolve N reference(s)` 摘要）；错误行数用 `rg -c '^!'` 单独数。

## 证据（本会话命令 ↔ 结果）

- 先拿到假阳性：`rg -n "undefined" /tmp/w3.log` → `227:LaTeX Font Warning: Font shape `TU/STSong(0)/b/it' undefined`。
- 换成精确模式后归零：同一条命令里 `rg -c "Reference .* undefined" /tmp/w3.log` → `0 条未解析引用`。
- 用精确判据收口：`错误: 0 | Overfull: 0 | 未解析引用: 0`，同时 `Output written on decision_arch_design.pdf (17 pages)`。
- 对照：真未解析引用长这样（同一会话另一份文档）`LaTeX Warning: Reference `tab:arch-loso' on page 4 undefined on input line 201.`，含 `Reference` 与行号。

## 边界 / 反例

- `Reference .* undefined` 只覆盖 Reference 系 warning 且只覆盖本编译单元；跨编译单元的引用根本不出现在本日志里，要另外抽 PDF 文本查 `??`（见 related）。
- 该假阳性不会让构建失败，但会诱使你把已经收敛的构建再编译/再排查一轮；反过来也可能让你把真引用问题当字体噪音放过——两边都错，所以要用带 `Reference` 的判据。

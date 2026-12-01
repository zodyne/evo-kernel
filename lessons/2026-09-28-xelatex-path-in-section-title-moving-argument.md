---
id: xelatex-path-in-section-title-moving-argument
type: lesson
status: candidate
scope: global
domain: latex
tags: [latex, xelatex, hyperref, path, moving-argument, toc]
triggers:
  - "xelatex 编译日志报 `! Undefined control sequence`，下一行是 `\\Url Error ->\\url used in a moving argument`（失败信号）"
  - "想在 \\section / \\subsection 标题里放文件路径或 URL（\\path、\\url）"
  - "标题里已经套了 \\texorpdfstring，编译仍报 \\url 相关错误"
  - "编译错误只指向 moving argument / .toc，正文里找不到明显的坏命令"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:670ab1b1-9a36-45aa-bbbc-fa9fc5e6ec42
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [xelatex-section-math-hyperref-texorpdfstring, latex-detokenize-unusable-in-section-titles]
---

# hyperref 的 \path/\url 不能放进章节标题（\url used in a moving argument）

**主张**：xeLaTeX 文档里把 hyperref 的 `\path{...}`（或 `\url{...}`）写进 `\section`/`\subsection` 标题，排版写目录/书签等 moving argument 时命令无法展开，编译报
`! Undefined control sequence.`，下一行是 `\Url Error ->\url used in a moving argument.`。
即使标题外层已经套了 `\texorpdfstring` 也照样报——`\texorpdfstring` 只保护 PDF 书签串，不保护排版版的标题。
把 `\path` 从标题里挪出去（标题用纯文本或 `\texttt`，路径留在正文）后，编译恢复 `rc=0`。

**为什么**：hyperref 的 `\path` 内部走 `\url`，fragile；写 .toc 时标题按 moving argument 展开会失败。这是一个只看正文看不出问题、必须看编译日志才能定位的错误。

**边界**：正文（非 moving argument）里的 `\path` 不受影响——本会话修复后正文仍保留多处 `\path{...}`。锚定 xeCJK/ctex + xelatex + hyperref 的 `claude-router-config.tex`（2026-09-24）。

**证据（本会话命令 ↔ 结果）**：
- 两遍 `xelatex -interaction=nonstopmode` → `pass1 rc=1 pass2 rc=1`，日志计数 `1 ! Undefined control sequence.`
- `grep -n -A6 '^! Undefined' claude-router-config.log` → `1244:! Undefined control sequence.` / `1245-\Url Error ->\url used in a moving argument.`
- 把 `\subsection{\texorpdfstring{\path{~/.claude ...` 一段的 `\path` 移出标题后，两遍 `xelatex` → `pass1 rc=0 pass2 rc=0`，Undefined 计数消失。

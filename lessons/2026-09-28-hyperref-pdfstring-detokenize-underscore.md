---
id: hyperref-pdfstring-detokenize-underscore
type: lesson
status: candidate
scope: global
domain: latex
tags: [latex, xelatex, hyperref, pdfstring, detokenize, underscore, bookmark]
triggers:
  - 'xelatex 编译日志报 Package hyperref Warning: Token not allowed in a PDF string (Unicode)，removing `sub…'
  - '给 \detokenize 型标识符宏（\fl / \id 之类）的参数把 \_ 改成裸下划线后，PDF 书签/目录里下划线被当数学下标剔除'
  - '章节标题或 \caption 里用带下划线的标识符宏，正文正常但 PDF 书签文字出错（失败信号）'
  - '要在 \pdfstringdefDisableCommands 里给自定义宏指定 PDF 字符串展开方式'
  - '收尾想用 pdftotext 机械扫 PDF 文本，确认没有字面反斜杠 / 缺字 / ??'
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0583ac7d-2eaf-440c-8fcf-8b83151b568a
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [latex-detokenize-unusable-in-section-titles, xelatex-section-math-hyperref-texorpdfstring]
---

# 带下划线的标识符宏进 PDF 书签：\pdfstringdefDisableCommands 里要 \detokenize{#1}

## 主张

`\newcommand{\fl}[1]{\texttt{\detokenize{#1}}}` 这类宏的参数改成裸下划线后，正文正常，但宏一旦出现在会进 PDF 书签的位置（`\subsection` / `\caption`），hyperref 会报
`Package hyperref Warning: Token not allowed in a PDF string (Unicode): … removing 'sub…'`（下划线被当数学下标 token 剔除）。
修法是在导言区把自定义宏的 PDF 字符串展开也换成 detokenize：

```latex
\pdfstringdefDisableCommands{\def\id#1{\detokenize{#1}}\def\fl#1{\detokenize{#1}}}
```

即把原来的 `\def\fl#1{#1}`（原样透传裸 `_` 给书签）改成 `\detokenize{#1}`。改完重编两遍，警告清零。

## 证据（本会话命令 ↔ 结果）

- 先做裸下划线替换：统计 `\fl/\id` 参数里 `\_` 共 419 处（`total args 698 '\\_' 419`），替换 418 处后重编，日志里抓到
  `1512:Package hyperref Warning: Token not allowed in a PDF string (Unicode): 1513-(hyperref) removing 'sub…`。
- `\fl` 确实会进书签：`rg` 命中 `751:\subsection{\fl{long\_db} 取 3 的理由}`（以及 `\caption` 同类用法）。
- `sed -i` 把 `\pdfstringdefDisableCommands{\def\id#1{#1}\def\fl#1{#1}}` 改成 detokenize 版本后，导言区读回
  `31:\pdfstringdefDisableCommands{\def\id#1{\detokenize{#1}}\def\fl#1{\detokenize{#1}}}`，
  编译 `rc=0 rc=0 0 warnings`，`Output written on wtr10_target_selection_algorithm_v2.pdf (32 pages)`。
- 收尾机械核验：`pdftotext <pdf> - | rg -n '\\'`（本次命中残留字面反斜杠，据此继续修）；同类文档最终检查输出 `no literal \_ or ??`。

## 边界 / 反例

- 本条只覆盖 **PDF 书签/PDF 字符串** 这一侧。参数里写 `\_` 会把反斜杠原样印到正文、`\detokenize` 宏用在章节标题里可能第二遍读 `.toc` 报 `Missing $ inserted` —— 这两点已有条目 `latex-detokenize-unusable-in-section-titles` 记录，不重复。
- 与 `xelatex-section-math-hyperref-texorpdfstring`（数学 token / `removing 'math shift'`，修法是 `\texorpdfstring`）是不同 token、不同修法。
- 切片里警告文本被截断为 `removing 'sub…'`；“subscript” 的归因来自同一次修复只涉及 `_`（修完警告清零），未另做最小复现。
- 同会话已落一条原始 capture（`inbox/capture-2026-09-24-06-17-35-612-xt0y.md`）覆盖同类现象，curate 时可合并处理。
- 收尾自检比逐页目视可靠：`pdftotext out.pdf - | rg '\\'` 会直接列出残留的字面反斜杠（2026-09-24 wtr10 实测：人工核了 32 页仍漏掉一处 `gate\_m`）。

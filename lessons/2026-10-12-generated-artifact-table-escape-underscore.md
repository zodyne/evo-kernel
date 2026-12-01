---
id: generated-artifact-table-escape-underscore
type: lesson
status: candidate
scope: global
domain: latex-codegen
tags: [latex, codegen, underscore, escape, missing-dollar, artifact-table]
triggers:
  - "报告生成器把制品文件名（lib*.so / *.a）拼进 \\code{} 的表格"
  - "xelatex 报 ! Missing $ inserted，行号指向 \\input 的生成表而不是正文（失败信号）"
  - "只修了正文一处下划线转义，重新生成后又从生成表炸一遍"
  - "换了带下划线的文件名后报告编译失败，生成器没有转义"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [generated-tabular-brace-balance-selfcheck, hyperref-pdfstring-detokenize-underscore]
---

# 生成表格里的制品名要转义下划线：\code{} 不会替你转

## 主张

LaTeX 里 `_` 是数学下标开关，包进 `\code{...}` / `\texttt{...}` 也不会自动转义。把制品文件名（`libSPX_ALG.so`）拼进生成的表格时，必须在生成器里把 `_` 写成 `\_`；只在正文里手修一处不够，重新生成表格会再炸一次。这类报错是 `! Missing $ inserted`，报错点常指向 `\input` 生成表的母文档。

## 为什么

生成器的数据源是文件名/制品清单，转义责任在生成器；正文里的手工修复不会被生成器继承，下次重生成即回退。日志把错误挂在 `\input` 行上，容易把人引去改正文而漏掉生成模板。

## 证据（会话切片中的命令 ↔ 结果）

- 先修正文一处为 `\code{libSPX\_ALG.so}` 后编译仍报错，日志上下文为 `… (./gen/tab_artifacts.tex ! Missing $ inserted.`，确认坏消息来自生成表。
- 生成器 `make_report_data.py` 的制品行加上转义后，产物行变为 `\code{libSPX\_ALG.so} & 159{,}984 & \code{c56ac996fd146155...}`，随后 xelatex 编译通过（日志只剩 Overfull 告警），报告以 21 页产出。

## 边界

- 同类问题也出现在 `\code` 之外：章节标题、hyperref PDF 字符串要用 `\texorpdfstring` / `\detokenize` 等专门写法，处理规则不同。
- 若文件名放进 `\verb` 或 URL 宏，`_` 的规则又不一样，不要混用转义方案。
- 编译通过不等于数字对：制品字节数/哈希等仍要按数据源对账。

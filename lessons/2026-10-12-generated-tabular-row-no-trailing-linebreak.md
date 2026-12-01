---
id: generated-tabular-row-no-trailing-linebreak
type: lesson
status: candidate
scope: global
domain: latex-codegen
tags: [latex, tabular, codegen, input, noalign]
triggers:
  - "生成器把 tabular 行写成 tab_*.tex，再用 \\input 拼进表格"
  - "xelatex 报 Misplaced \\noalign / Missing } inserted / Missing \\endgroup，行号指向 \\input 的母文档（失败信号）"
  - "生成行文件的末行该不该带 \\\\、由谁负责补，没有明确约定"
  - "逐行看着合法的表格，换一版数据重新生成后编译炸掉"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [generated-tabular-brace-balance-selfcheck, latex-reused-content-needs-preamble-macros]
---

# \\input 进 tabular 的生成行文件末行不要带 \\\\

## 主张

由 `\input` 拼进 `tabular` 的行文件（`tab_*.tex`）最后一行不要写 `\\`；行分隔由母文档在 `\input` 之后补一个 `\\`。末行多一个 `\\` 时，LaTeX 会把 `\input` 之后的内容接到多余的行结束符上，xelatex 报 `! Misplaced \noalign`、`! Missing } inserted`、`! Missing \endgroup inserted`，且报错行号落在母文档而不是生成文件里。

## 为什么

`\\` 不只是「换行」，它后面可以跟可选间距参数 `[...]`。生成行文件末尾的 `\\` 让下一行命令被当作行首材料解析，于是报出与 noalign/分组相关的级联错误。这类错误会被误判成宏包冲突：会话中去掉 makecell / multirow / enumitem / tcolorbox 各变体的错误数几乎不变，说明与这些包无关。

## 证据（会话切片中的命令 ↔ 结果）

- 对照实验：`base errors: 100`、`without makecell : 100`、`without multirow : 100`、`without enumitem : 102`、`without tcolorbox : …`；改成「生成行文件不带末行 `\\`，`\\` 留在母文档」后为 `nolast + \\ in tex: 0`；在 `\input` 后加 `\relax` 不解决（`with \relax after input: 100`）。
- 生成器 `write()` 随后写入契约注释：`tab_*.tex 是被 \input 进 tabular 的行，末行不带 \\，由正文在 \input 之后补上`；之后报告编译通过（只剩 Overfull / Missing character 告警）。

## 边界

- 这条适用于「行文件由 `\input` 嵌入、`\\` 序列由母文档负责」的生成方式；若生成器输出完整表格环境，末行 `\\` 该不该带由该环境的写法决定。
- 编译通过不等于表格渲染正确；括号配平、列数与数据对账仍要单独做。

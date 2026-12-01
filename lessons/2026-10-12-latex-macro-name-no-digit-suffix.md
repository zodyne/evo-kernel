---
id: latex-macro-name-no-digit-suffix
type: lesson
status: candidate
scope: global
domain: latex
tags: [latex, xelatex, newcommand, codegen, macro-naming]
triggers:
  - "生成器用 \\newcommand 写带编号/阈值后缀的宏名（如 \\SgCfsP50、\\FAP99RatI）"
  - "xelatex 报 Missing \\begin{document} / Missing number, treated as zero / Undefined control sequence，正文看着却没问题（失败信号）"
  - "改了生成宏名后编译错误数突变，要定位哪条宏名不合法"
  - "报告宏名按参数值自动编号起名"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [generated-tabular-brace-balance-selfcheck, generated-tex-lint-gate-tab-swallows-macro, latex-reused-content-needs-preamble-macros]
---

# 生成的 LaTeX 宏名不能带数字后缀：控制词只由字母组成

## 主张

TeX 控制词只吃字母：`\SgCfsP50` 在词法上被切成 `\SgCfsP` 后跟 `50`，`\newcommand{\FAP99RatI}` 定义的不是你以为的完整名字。带数字后缀的生成宏名会让 xelatex 抛出 `Missing \begin{document}`、`Missing number, treated as zero`、`Undefined control sequence` 等看似无关的错误。生成器起宏名一律用纯字母（`SgCfsP50` → `SgCfsMid`、`FAP99RatI` → `FAPnnRatI`）。

## 为什么

LaTeX 报错行往往指向宏被使用的位置，而不是宏名不合法的地方；错误信息和宏名里的数字没有表面关联，容易误判成宏包冲突或转义问题。把所有生成宏名降为纯字母后错误直接清零，才确认是命名问题。

## 证据（会话切片中的命令 ↔ 结果）

- 第一次（board_timing 报告）：日志出现 `1412:! LaTeX Error: Missing \begin{document}. 1423:! Missing number, treated as zero. 1432:! Missing = inserted for \…`；把生成宏名里的数字去掉（`FAP99` → `FAPnn`）并对 gen 产物断言 `宏名里已没有数字` 后，编译只剩 Overfull 告警。
- 第二次（加入单核调度表后）：同一位置再报 `1412:! LaTeX Error: Missing \begin{document}. 1647:! Undefined control…`；`sed -i '' 's/SgCfsP50/SgCfsMid/g'` 改名并重生成后，检查输出为 `宏名无数字 errors: 0 warnings: 0 missing: 0`。

## 边界

- 这里说的是控制词本身含数字；宏的参数值含数字（如 `\SgCfsMid` 的值 4.21）完全正常。
- 用 `\csname` 拼动态宏名、或让数字作为参数/文本的一部分，是另一套写法，不受本条约束。
- 报错行号通常指向宏的使用点；修要修生成器源头，别只改产物。

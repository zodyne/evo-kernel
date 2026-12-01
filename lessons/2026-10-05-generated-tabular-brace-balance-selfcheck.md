---
id: generated-tabular-brace-balance-selfcheck
type: lesson
status: candidate
scope: global
domain: code-generation
tags: [latex, codegen, tabular, brace-balance, fitwidth, self-check]
triggers:
  - "xelatex 报 ! Extra }, or forgotten \\endgroup 或 ! Extra alignment tab has been changed to \\cr，文档里 \\input 了脚本生成的表格"
  - "报错行指向 include 生成表格的母文档，不点名是哪一张 .tex 表坏了（失败信号：日志里只有 tab_xxx.tex 的文件名与行号）"
  - "给报告写 tabular 生成器（\\fitwidth 包裹、多列表头），准备只靠编译通过来验收"
  - "改生成的 tex 表想直接手改产物，但文件头写着「由脚本生成，勿手改」"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f79edd26-a6fa-481c-8983-0b579151bd81
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [generated-tex-lint-gate-tab-swallows-macro]
---

# 生成的 tabular 要做括号配平自检：LaTeX 只给笼统的 Extra }

## 主张

脚本生成的 `tabular`（尤其是每张表外面套一层 `\fitwidth{% ... }`）一旦花括号不配平，xelatex 只报笼统的 `! Extra }, or forgotten \endgroup` 或 `! Extra alignment tab has been changed to \cr`，报错上下文是 `\input` 该表的母文档、不点名哪张表错在哪；修复必须落在生成器（产物文件头写着「勿手改」）。收口前对每张生成表做结构自检：逐行统计 `{`/`}` 差值并确认总和归零、列数与表头列数一致。

## 证据（本会话命令 ↔ 结果）

- 症状：`! Missing } inserted`、`288:! Extra }, or forgotten \endgroup.`、`306:Latexmk: Errors, so I did not complete making target`；另一份报告的生成表报 `225:! Extra alignment tab has been changed to \cr.`。
- 定位：对生成的 tab 文件逐行输出括号差，坏行现形——`2 [+1] \fitwidth{%`、`3 [+1] \begin{tabular}{lccccr}`……；修复落在 `docs/design_bf/make_nn_assets.py` 的生成函数（`t_curve`），而不是改产物。
- 修复后自检输出：`tab_nn_act.tex {=21 }=21 OK  tab_nn_cost.tex {=24 }=24 OK  tab_nn_curve.tex {=32 }=32 OK`，编译 `错误: 0`。
- 同族第二个实例：`decision_arch_design.tex` 的 cost 表列数与 `tabular` 头不匹配时同样报 `Extra alignment tab`，改写生成函数 `t_cost` 后消失。

## 边界 / 反例

- 生成物是脚本产物时，手改 tab 文件下次重新生成即被覆盖；自检要加在生成器末尾并打印每张表的括号计数。
- macOS 的 `cat` 不支持 `-A`（`cat: illegal option -- A usage: cat [-belnstuv] [file ...]`），排查隐藏字符/换行要用 Python 读文件，别指望 GNU 风格管道。

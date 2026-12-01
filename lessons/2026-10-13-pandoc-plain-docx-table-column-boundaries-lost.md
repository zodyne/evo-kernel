---
id: pandoc-plain-docx-table-column-boundaries-lost
type: lesson
status: candidate
scope: global
domain: doc-toolchain
tags: [pandoc, docx, table-extraction, plain-text, python-docx]
triggers:
  - "用 pandoc -t plain 从 docx（任务书/变更单/报告）里提取表格数据"
  - "pandoc plain 输出里表格行是一长串空格填充文本，列归属只能靠数空格（失败信号）"
  - "准备对 pandoc 转出的纯文本按空格 split 来还原表格列"
  - "要从 Word 文档做字段级表格抽取（序号/指标/方案/达成率），而同一环境里 python-docx 可用"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a12f1d-a1be-740e-9538-07d112f1fde7
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [pandoc-structure-loss-needs-src-ast-diff]
---

# pandoc -t plain 读 docx 表格：列只由空格填充表达，别拿它做字段级抽取

## 主张

`pandoc <file>.docx -t plain --wrap=none` 会把 docx 表格输出成用不定长空格填充对齐的纯文本行，列边界不是稳定分隔符；需要按列取字段时不要从这份文本里 split 空格还原，改用 python-docx 遍历 `document.tables`（本会话 `import docx` 已就绪）或保留结构标记的转换目标。

## 为什么

plain writer 的目标是「给人看的纯文本」，列位置靠空白宽度对齐：单元格内容里本来就可能含空格，列宽/折行一变，连续空格的数量也随之变。整行文本可以照读，但「第 N 列是什么」没有可机器依赖的标记，按 `split()` 或固定列宽切分会错位/丢列。而 `.docx` 是文档对象模型，表格行列在 XML 层是明确的（python-docx 的 `table.rows/cells` 直接给结构），没有必要先压平成文本再反推。

## 证据（切片命令 ↔ 结果）

- 环境探针：`which pandoc textutil python3; python3 -c "import docx, openpyxl; print('docx+openpyxl ok')"` → `/opt/homebrew/bin/pandoc /usr/bin/textutil ... docx+openpyxl ok`（python-docx 可用，换通道不需要装东西）。
- `pandoc "无人机远距避障雷达技术研究_项目任务书_V2.0.0_20260729修正.docx" -t plain --wrap=none 2>/dev/null | sed 's/[[:space:]]*$//'` → 输出形如：
  `  4              二维CFAR与虚警抑制      距离-速度二维CFAR                信号残差过滤降低约30%虚警；转向静目标过滤方案          75%   5              多目标跟`
  同一行里序号、指标名、技术方案、效果、达成率全部由不定长空格隔开（切片对结果行做了截断，未见列分隔标记）。

## 边界 / 反例

- 只做全文扫读、关键词定位时 `-t plain` 足够——本会话的多数 pandoc 调用就是这个用途，不必改。
- 不要据此断言 pandoc 一定弄坏表格：简单、窄表格的 plain 输出对齐可读；本条针对的是「按列取字段」的机器解析场景。
- 若表格数据必须走文本通道，可优先选保留表格语法的目标格式；但单元格内出现换行/竖线时管道表同样会失真，能读 docx 对象就别绕文本层。

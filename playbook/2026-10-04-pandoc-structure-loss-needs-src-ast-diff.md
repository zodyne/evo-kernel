---
id: pandoc-structure-loss-needs-src-ast-diff
type: lesson
status: validated
scope: global
domain: doc-toolchain
tags: [pandoc, markdown, epub, ast, 结构丢失, 表格, 标题, 对账]
triggers:
  - "用 pandoc 把多文件 Markdown 合成一本长文档/EPUB，构建 rc=0、告警寥寥，准备直接交付"
  - "要用机械判据证明转换没丢结构（标题数、表格数、数学节点数），而不是只靠『能打开、能构建』"
  - "转换后目录项变少、某张表变成普通段落文字、章节层级对不上（失败信号）"
  - "源 Markdown 由人陆续手写/拼接，块级元素之间缺空行、格式不统一"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0f181-5636-72c4-96c3-65b9feb865c1
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pandoc-math-degrade-warning-must-be-zero, contract-diff-checker-false-positives-verify-via-introspection]
---

# pandoc 转换成功 ≠ 结构无损：要按「源 → AST → 产物」两层对账块级元素计数

## 主张

把 12 个手写 Markdown 章合成 EPUB 时，`make_epub.py` 每轮都跑得通、产物照常写出，但结构是静默丢的。实测两组计数差：**标题 源 897 / pandoc AST 893**；**围栏外表格分隔行 源 207 / AST Table 节点 180**（分章看，`02_距离维处理_RangeFFT.md` 源 27 / AST 25）。这类丢失不会让构建失败，必须主动做「源 ↔ AST ↔ 最终 XHTML」两层的计数对账，差集再回落定位到具体文件行。

## 为什么

pandoc 对无法解析的块结构不报错、不告警，只当普通段落文本吃掉：标题少 4 条 → 层级目录少 4 项；表格少 27 张 → 正文里变成一堆裸的 `| ... |` 行。只盯「构建成功 / pandoc 告警条数」永远发现不了，因为告警里根本没有结构类消息。本次是靠 `-t json` 的 AST 计数 + 产物 XHTML 里的 `<table>` 计数才把问题逼出来的。

## 证据（切片命令 ↔ 结果）

- 标题对账（源 vs AST）：`源标题 897  AST 标题 893`，并逐条打印 `[replace] 源 [...] AST [...]` 差异。
- 表格对账：`源表格分隔行 207  /  AST Table 节点 180`；分章 `01_系统架构与信号处理流水线.md 源 35 AST 35`、`02_距离维处理_RangeFFT.md 源 27 AST 25 ← 差 2`。
- 定位到的可疑形态（lint 脚本输出）：`== 标题紧贴上一行(会被吃进段落): 2` → `('02_距离维处理_RangeFFT.md', 1933, '### 3.2.5 DC 签名补偿的实现细节(必查项)')`、`('07_检测后处理与坐标变换.md', 391, ...)`；`== 表格被粘进上一段落(真问题): 2` → `('07_检测后处理与坐标变换.md', 576, '## 9. 关键参数含义表', '| 参数 | 所在位置 | 含义/来源 |')`、`('09_附录_公式与参数速查.md', 30...)`。
- 产物侧对账（AST → EPUB XHTML）：`ch008 内 <table> : 21  <tr> : 132 源表头行数: 22`（差 1）；`第 02 章 <table> 数: 27   #18 无表头 · 14 行`（该表在产物里丢了表头，首行直接是 `fftEn  1  FFT_EN(PARAM1_0)`）。
- 对照实验（排除「无表头 grid table 本来就解析不了」）：`printf '+------+------+\n| a | b |\n+------+------+\n| c | d |\n+------+------+\n' | pandoc` 正常产出 `<table>`，说明丢表不是 pandoc 不支持无表头表。
- 收尾复跑结构检查输出 `检查完毕`（说明该对账脚本可重复运行，作为每轮构建的回归闸门）。

## 边界

- 切片只给出了计数差与「紧贴上一行」这两处定位点，**没有逐条证明** 4 条标题 / 27 张表的差异全部由「缺空行」造成；AST 计数相等只能算必要判据，不是「结构零损」的充分证明。
- 标题文本比对里出现过 `[replace] 源 ['9.3 $F_{IF,max}$ 与 ADC 采样率的关系'] AST ['9.3  与 ADC 采样率的关系']` 这类「公式消失」项——切片无法区分这是对账脚本 stringify math 节点成空串的假阳性，还是真的文本丢失，复用时先自证一遍对账脚本（参见 related `contract-diff-checker-false-positives-verify-via-introspection`）。
- 对账口径只在本次的 12 文件中文技术书（约 35800 行）上跑过；「表格分隔行」计数只统计围栏外的行。

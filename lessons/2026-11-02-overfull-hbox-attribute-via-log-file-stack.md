---
id: overfull-hbox-attribute-via-log-file-stack
type: lesson
status: candidate
scope: global
domain: latex
tags: [latex, xelatex, overfull, longtable, allowbreak, log-parsing, 排版]
triggers:
  - "xelatex 报 Overfull \\hbox (xx pt too wide) in paragraph at lines N--N，照着行号改却改不掉"
  - "多章 \\input 的长文档里有一批 overfull，不知道先改哪个 .tex（日志只给行号不给文件）"
  - "长表格/长路径 \\texttt{...} 把列宽撑破，需要在不改内容的前提下断行"
  - "修完一处排版重编译，要确认 overfull 是否真的清零（而不是只看 exit code）"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1740d764-15ad-4a03-8df0-f6490be3fb0a
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [xelatex-warning-line-compare-across-iterations]
---

# Overfull 要先按 `main.log` 的 `(./chapters/x.tex` 括号栈归因到章节，再改列宽 / 插 `\allowbreak`

## 主张

TeX 报的 `at lines N--N` **指向构造（段落/盒子）的结束处**，不是撑破点起点；而且裸行号经常不带文件名。所以不要拿这个行号直接去开文件改，而是解析 `main.log` 里 `(./chapters/xxx.tex` 的括号压栈序列，把每条 overfull 归到「文件 + 行段」，再回到该段落向上找撑破的 `tabularx`/`longtable` 列宽或 `\texttt{长路径}`；修法通常是调表列宽，或在 `\texttt{}` 内插 `\allowbreak` 允许断行。

## 证据（session 1740d764 切片，命令 ↔ 结果）

- 排版检查脚本原样报出（含工具自己给的提示）：
  `$ bash ~/.claude/skills/latex-tikz-figures/scripts/latex-figure-check.sh main.tex`
  ↳ `over by 15.80128pt  at lines 163--163`
  ↳ `(TeX points at the END of the construct — scan upward for the figure)`
- 用脚本按 `(./chapters/...` 栈解析 `main.log` 后，同一批 overfull 被归到具体章节（裸日志里没有这个信息）：
  ↳ `38.8pt  ./chapters/ch01_intro.tex  lines 89-90     5.6pt  ./chapters/ch02_math.tex  lines 104-105    38.2pt  ./chapte...`
- 对应修法（两处都在切片里）：
  - 长表列宽：`grep -n 'begin{longtable}' chapters/appendix.tex && sed -i '' 's/\\begin{longtable}{@{}p{3.2cm}p{6.2cm}p{4....'`
  - 长路径断行：`sed -i '' 's#（本项目 \\texttt{reference/orion/}）#（本项目 \\texttt{reference/\\allowbreak orion/}）#' chapters/appendix.tex`
- 收尾复验（同一脚本，看的是「是否还有超过阈值的盒」，不是 exit code）：
  ↳ `(none above threshold — good)   == result: 63 pages ==`

## 为什么

`Overfull \hbox` 是 TeX 在**段/盒装箱完成时**才发现的：日志里 `in paragraph at lines a--b` 的 `b` 是最后一行，撑破的那一行往往在 `b` 之前几十行，长表格甚至跨页。文件名则是靠日志里 `(./chapters/x.tex` / `)` 的压栈弹栈隐式表达的，TeX 不会在 overfull 行上重复文件名。所以「归因」这一步必须自己做，否则在错误文件里找错误行。

## 边界 / 反例

- 栈解析要处理两种情况才准：同一文件被重复 `\input`，以及 `\include` 前后的 `(`/`)` 不配对（宏包里也打括号，不能只数括号，要匹配 `./xxx.tex` 形态）。
- `\allowbreak` 只在 `\texttt{}` 的断点合法处有效（插在 `/`、`-` 后）；插在单词中间会得到难看的断词，或仍然 overfull。
- 调 `longtable` 列宽是把溢出错位到相邻列，改完必须重跑同一个阈值检查，确认没有制造新的 overfull。
- 代码块/URL 类内容（`\url`、`listings`）另有断行机制，本条不适用的部分不要硬套 `\allowbreak`。

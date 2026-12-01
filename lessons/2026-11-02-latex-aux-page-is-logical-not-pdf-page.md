---
id: latex-aux-page-is-logical-not-pdf-page
type: lesson
status: candidate
scope: global
domain: latex
tags: [latex, xelatex, newlabel, aux, pdf, pdftotext, pdftoppm, visual-check]
triggers:
  - "要从成品 PDF 里渲染/截图第 N 页做视觉复核，N 取自 .aux 里 \\newlabel{...}{... page=N}"
  - "pdftoppm 渲染出来的页内容对不上目标图（失败信号：拿到封面、目录或别的章节）"
  - "文档有标题页/目录/罗马页码，怀疑逻辑页码和 PDF 物理页不同步"
  - "要确认某张 TikZ 图或某张长表在成品 PDF 里排成了什么样"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1740d764-15ad-4a03-8df0-f6490be3fb0a
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [macos-sips-pdf-first-page-use-pdftoppm]
---

# `.aux` 里的 `page=` 是逻辑页码，不是 PDF 物理页；渲染前先用 pdftotext 逐页定位

## 主张

`.aux` 的 `\newlabel{fig:x}{{1.1}{2}...}` 里那个 `page=2` 是 **LaTeX 逻辑页码**（受标题页、目录、`\frontmatter` 的罗马页码影响），与 PDF 物理页之间差一个固定偏移。拿它直接喂 `pdftoppm -f N -l N` 会渲染到错误的页。正确做法：先 `pdftotext -f $p -l $p main.pdf - | grep -q '<图题/正文特征串>'` 逐页扫出物理页，再去渲染；或者先用一对已知页校准偏移（本文档实测恒为 +5）。

## 证据（session 1740d764 切片，命令 ↔ 结果）

- 从 aux 读图号与页码：
  `$ cd docs/design && for f in fig:sys_context fig:dataflow fig:modules fig:timing ...; do grep -h "newlabel{$f}" main.aux; done`
  ↳ `fig:sys_context fig=1.1 page=2   fig:dataflow fig=1.2 page=3   fig:modules fig=4.1 page=18   fig:timing fig=5.1 page=23   ...`
- 用 pdftotext 逐页找「libmmw 系统上下文」这段图题：
  `$ for p in $(seq 1 14); do pdftotext -f $p -l $p main.pdf - | grep -q "libmmw 系统上下文" && echo "fig1.1 physical page=$p"; done`
  ↳ `fig1.1 physical page=7`
  —— 同一个图：`\newlabel` 说 page=2，物理页是 7。
- 按物理页渲染（pdftoppm 输出后缀是真实页号）：
  ↳ 产物 `p7-07.png p8-08.png p23-23.png p28-28.png p30-30.png p58-58.png`
  —— 与 aux 的 page=2 / 3 / 18 / 23 对应，四对全部差 +5（前置页 5 页，含标题页与目录）。

## 为什么

`page` 计数器是**排版语义**的页码：`\maketitle` 的标题页、`\tableofcontents` 的目录、`\pagenumbering{roman}` 等都会消耗页而不进入正文计数；而 PDF 的物理页是从 1 起按纸面顺序数的。`.aux` 记的是前者，`pdftoppm -f` 吃的是后者。两者只在「无前置页且页码从 1 连续」时才恰好相等，长文档几乎不会成立。

## 边界 / 反例

- 正文中途 `\pagenumbering{arabic}` 重置（如附录另起页码）时偏移**不再恒定**，固定 +N 会错 —— 这类文档必须逐页 `pdftotext` 定位，别用偏移。
- `hyperref` 写进 `\newlabel` 的 `page` 同样是逻辑页，不是物理页。
- 只渲染首页或单页 PDF 时两者一致，本条不适用。
- 定位特征串要选该页独有、且能进文本层的内容（图题、章节标题）；纯图片页抽不出文字，只能靠附近正文或 `pdfinfo`/书签树判断。

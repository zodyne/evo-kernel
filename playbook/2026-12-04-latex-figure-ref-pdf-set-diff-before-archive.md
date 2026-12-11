---
id: latex-figure-ref-pdf-set-diff-before-archive
type: playbook
status: validated
scope: global
domain: latex
tags: [latex, includegraphics, archive, orphan-asset, docs-migration, script-check]
triggers:
  - "归档/搬迁一个 LaTeX 文档树（多章 .tex + figs/*.pdf）前要确认图与引用自洽"
  - "怀疑 figs/ 里躺着没被任何 .tex 引用的图（失败信号：只能一张张肉眼对）"
  - "改动章节后 .tex 引用了不在磁盘上的 PDF（失败信号：编译期才报缺图）"
  - "交付清理报告时需要一行可复核的『N PDF / N 引用 / 两个空集』结论"
  - "大 docs 目录里要挑出可以随归档一起冻结的图片资产"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f93-80c0-757e-98d6-c88f1ce15f7c
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [rebuild-pdf-verify-against-head-version, retire-doc-scan-residual-refs]
---

# 归档 LaTeX 文档树前，把 `\includegraphics` 引用与磁盘 PDF 做双向集合比对

## 主张

搬迁/归档一个多章 LaTeX 文档树之前，用一段 Python 一次性把该目录下**所有 .tex 的 `\includegraphics` 目标**抽成集合，与 `figs/` 里实际的 PDF 集合做双向差集，打印 `N PDFs / N references / orphan set / missing set` 四项。`orphan`（图存在但无人引用）与 `missing`（引用指向不存在的图）都为空时，才能说这套「正文—图」在归档前是自洽的；这一步同时给出该目录里可随归档一起冻结的资产面。

## 证据（切片命令 ↔ 结果）

- `$ PYTHONDONTWRITEBYTECODE=1 python3 -c 'from pathlib import Path; import re; root=Path("docs/afmccmdualdesign"); tx="\n".join(p.read_text() for p in roo…'`（切片截断了 `-c` 正文）
- ↳ `16 PDFs 16 references orphan set() missing set()`

即：目录下 16 个 PDF、正文里 16 处引用，双向差集都为空。这个读数是在归档该 docs 树前取的，用于确认「图没有被落下、也没有多出来的孤儿图」。

## 为什么

文档树搬迁最容易静默丢的是**资产**而不是 .tex：`.tex` 少一个会被编译发现，`figs/*.pdf` 少一个只在特定章节编译时才炸，而**多出来的孤儿图**根本没有编译期信号，只能靠集合比对发现。把两边都算成集合再取差集，把「看起来图都在」变成两个可复核的空集，成本一条命令。

## 边界 / 反例

- 计数相等 + 两个空集只说明**名字层面**对齐；不校验图片内容、不校验 `\includegraphics` 的扩展名省略/大小写/子目录前缀（`figs/` 前缀、`.pdf` 后缀都可能被省略或拼接方式不同）。
- 切片里 `-c` 正文被截断，正则与路径拼接的具体写法需按目标目录重写；不要照抄不可复现的片段。
- 只跑了 PDF 一种资产；若图集里混有 `.png`/`.eps`，同一比对要扩成多后缀，否则会把它们误报进 `missing`/漏报进 `orphan`。
- 这是归档前的一致性检查，不能替代 `rebuild-pdf-verify-against-head-version` 那类产物对拍（页数/抽文本），后者才回答「重建有没有夹带损坏」。

## 失败信号

- 归档后才发现某章缺图，只能从 git 历史里捞。
- 归档目录里带着一批没人引用的 PDF，却说不清能不能删。
- 结论写成「图都在」，但拿不出引用集合与磁盘集合的差集。

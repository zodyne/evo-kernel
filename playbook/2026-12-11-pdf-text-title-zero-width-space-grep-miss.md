---
id: pdf-text-title-zero-width-space-grep-miss
type: playbook
status: validated
scope: global
domain: pdf-tooling
tags: [pdftotext, pdf, 零宽空格, u200b, grep, 中文手册]
triggers:
  - "用 pdftotext 抽出中文/网页导出 PDF 的文本层后，按章节标题或字段名 grep 却零命中（失败信号：肉眼在 PDF 里明明看得到这一节）"
  - "要给 PDF 手册建节号↔物理页索引，准备用标题字符串当检索锚点"
  - "从飞书/云文档网页打印导出的 PDF（Creator 是 Mozilla），怀疑文本层被插了不可见字符"
  - "同一批 .txt 抽取语料里，短标题行精确匹配/去重的结果比预期少"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235ed-a58f-73b6-b1a4-416c2cc49db8
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [vendor-pdf-config-field-via-pdftotext-layout, rg-a-when-text-file-has-nul, macos-bsd-cat-no-dash-a]
---

# 网页打印导出的中文 PDF：标题行尾夹 U+200B，按标题文本 grep 会静默落空

## 主张

`pdftotext -layout` 从飞书/云文档这类**网页打印导出**的 PDF 抽出的文本里，章节标题与节名
末尾会跟着一个 U+200B（零宽空格）。它对终端、diff、肉眼复核都不可见，但会破坏任何
「按标题字符串精确匹配」的检索；检索锚点改用它**前面稳定可见的节号**（如 `2.2.1`），
或在读入后先剥掉 `\u200b` 再匹配。

## 为什么

零宽空格是网页排版（自动换行 / 强调块）留下的产物，打印成 PDF 后留在文本层，
`pdftotext` 原样输出。它把一个本该是 `2.2.1 抗干扰处理模块` 的字符串变成
`2.2.1 抗干扰处理模块\u200b`，于是 `grep -F '抗干扰处理模块'` 仍然能命中（前缀子串），
但以标题**结尾**为条件的匹配（`$` 锚定、整行相等、`split(' ')` 后取末段、按标题去重）
全部落空，而且没有任何报错——只会表现为「没找到 / 少了几个 / 命中 0」。
节号是纯 ASCII 数字点号，不受影响，所以拿节号做锚点最省事。

## 证据（切片命令 ↔ 结果）

导出后按 form feed 逐页打印，页 1/2 的目录行每一条都以 U+200B 结尾：

```
$ pdftotext -layout '/Users/zodyne/Dev/maw/.../MAW0101 Baseband User Guide V1.00.pdf' /tmp/maw-baseband-guide.txt
$ python3 -c 'from pathlib import Path
s=Path("/tmp/maw-baseband-guide.txt").read_text().split("\f")
for i,p in enumerate(s,1):
 print(i, " | ".join(lin...'
↳ 1 2.2.1 抗干扰处理模块<U+200B> | 2.2.1-1 feature简介<U+200B> | M   2.2.1-2 ADK函数说明<U+200B> 2 2.2.1-3 功能图展示<U+200B> 3 图2.1 抗干扰流程图<U+200B>  技 | 2.2.2 预处理
```

同一份切片里数一遍确认是 5 个 U+200B（不是终端渲染假象），且来源可追：

```
$ grep -c $'\xe2\x80\x8b' /tmp/slice_01a235.jsonl   → 1   （该 1 行里 5 处）
$ python3 -c 's=open(...).read(); print(s.count("\u200b"))' → 5
```

PDF 元数据也印证是网页打印导出：`Title: MAW0101 Baseband User Guide V1.00 - 联芸飞书云文档`、
`Creator: Mozilla/5.0 (Windows NT 10.0; Win64; x64)`。

## 边界 / 反例

- 只对「网页打印 / 云文档导出」的 PDF 有这一手证据；不要断言所有 PDF 都带 U+200B，
  遇到零命中时**先数一遍**（`s.count("\u200b")`）再下结论。
- 影响面限于**精确/末尾锚定**的匹配；子串 grep、按节号、按正则宽松匹配通常照常工作。
- `cat -A` 在 macOS 上不可用（BSD cat），dump 不可见字符要走 Python/`od`，见 related。
- 剥字符只在内存里做（读入后 `replace("\u200b","")`），不要改写 /tmp 抽取语料再当真值用，
  否则后续对抽取语料的校验和比对会全部漂移。

---
id: vendor-pdf-config-field-via-pdftotext-layout
type: playbook
status: validated
scope: global
domain: pdf-tooling
tags: [pdftotext, pdf, 手册, 配置字段, vendor, rg]
triggers:
  - "厂商中文 PDF 手册里找配置字段（如 cp_mode_sel）的取值含义，想上 OCR 或渲染成图再肉眼读表"
  - "需要定位手册某节（2.8）在第几页，但 PDF 没有可用书签/目录"
  - "pdftotext 整本导出后 rg 字段名，字段与说明串行、列错位（失败信号：一行里混进别的列）"
  - "移植要判断被测配置走哪个分支，手上只有厂商 PDF 和配置文件"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5fe3-73b6-b1a4-417c934aa369
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [macos-vision-framework-chinese-ocr, loadmat-simplify-cells-before-declaring-empty]
---

# 有文本层的厂商中文 PDF：`pdftotext -layout` + `rg 字段名` 就能拿到「字段↔取值」行，不必 OCR

## 主张

拿到厂商中文 PDF（寄存器/配置表）时，先判断有没有文本层：用
`pdftotext -layout <pdf> /tmp/manual.txt` 导出后 `rg -in '<字段名>'`，
若能在同一行读成「字段 说明 取值含义」，就直接用这条路读语义，不要先渲染页面或上 OCR。
找不到节在哪一页时，用逐页
`for i in $(seq 1 N); do pdftotext -f "$i" -l "$i" <pdf> - | rg -q '<节号>' && echo $i; done`
只打印命中页，而不是整本导出后人工翻。

## 为什么

`-layout` 保留原始行结构，PDF 表格虽然被压成纯文本行，但「字段 + 说明 + 取值」通常仍在同一行，
所以 `rg` 字段名即可一次拿到语义，成本是一条命令；OCR/渲染要多一个工具、多一轮肉眼比对，且会引入识别误差。
先定位到页再处理，则避免把 29 页全导出后再从上千行里找。

## 证据（切片命令 ↔ 结果）

- 一次导出 + 按字段 grep，直接读到取值含义：
  `$ pdftotext -layout 'MAW0101_Processor_SoC_ADK_V1.00-20260211/MAW0101 Baseband User Guide V1.00.pdf' /tmp/compression_agent_manual.txt; rg -in 'compress…'`
  → `475:     • 支持BFP/EGE两种数据压缩方式； 503:        CO            .cp_mode_sel    数据压缩模式，0:BFP压缩，1:EGE压缩 526:M …`
- 先取页数，再逐页定位节号，只打印命中页：
  `$ pdfinfo '<同一 PDF>' | rg Pages` → `Pages:           29`
  `$ for i in $(seq 1 29); do if pdftotext -f "$i" -l "$i" '<同一 PDF>' - | rg -q '2.8 …'` → `9`
- 读到的字段语义与配置值对得上（`cp_mode_sel: 1` ⇒ 按手册走 EGE 分支）：
  `$ python3 -c "import scipy.io as s; x=s.loadmat('maw_adk_python/reference/3t4r/00_config.mat',simplify_cells=True); print(x['compress_cfg'])"`
  → `{'encode_en': 0, 'antennas': 4, 'reshape_en': 1, 'rangebins': 4, 'chirps': 1, 'compressRate': 0.5, 'cp_mode_sel': 1}`
  后续实现与夹具同时覆盖 BFP/EGE 两模式，说明该字段确实是模式开关。

## 边界 / 反例

- 只适用于**有文本层**的 PDF；扫描件导出为空/乱码时改走 OCR（见 related 的 macOS Vision 条目）。
- `-layout` 输出仍是「行」不是表格单元格：多列并排时字段前面会残留邻列碎片（本例 503 行开头的 `CO`、526 行的 `M`），
  取值要靠同一行的字段名定位，不要按列位置切。
- 逐页循环的页码是 PDF **物理页**，不等于印刷页码；节号匹配串要带上足够上下文，避免 `2.8` 命中 `2.8.1` 或正文引用。
- 本条不主张 `-layout` 一定优于其他抽取器；只主张「先试文本层再考虑 OCR」这个顺序，以及用字段名/节号做检索锚点。

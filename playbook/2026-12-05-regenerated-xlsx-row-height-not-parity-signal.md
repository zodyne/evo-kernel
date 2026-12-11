---
id: regenerated-xlsx-row-height-not-parity-signal
type: lesson
status: validated
scope: global
domain: spreadsheet-automation
tags: [openpyxl, xlsx, row-height, parity, regression, openpyxl-style]
triggers:
  - "拿重生成的 xlsx 与归档成品做逐格对拍，想把行高也算进判据"
  - "对拍结果取值 0 差异、合并区相同，但行高报 identical heights: False（失败信号：被当成版式退化）"
  - "用 fix_row_heights.py 这类字体度量脚本重算行高后，行高与历史产物仍差 1~4pt"
  - "要断言『新一期报表与旧期版式一致』，不确定哪些属性可比"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23e7b-17fe-71ba-872d-f25a8d9e87e3
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [xlsx-edit-verify-by-backup-cell-diff]
---

# 重生成 xlsx 与归档成品对拍时，行高不是判据：取值/合并区全同也会差 1~4pt

## 主张

用生成器重出历史期 xlsx 后与归档成品对拍，**只把 values / merges / col widths / sheet 名当判据，不要断言行高相等**。
本次重放 W49 时取值 0 差异、合并区 11/11 相同、列宽与字体一致，但行高仍不同：
`进度与问题追踪 identical heights: False diffs: {9: (83.0, 84.7)}`、
`历史沉淀 identical heights: False diffs: {4: (128.0, 131.6), 5...}`。
行高是生成后按字体度量重算的产物（`fix_row_heights.py`：「只抬高不压低」），属于另一条路径，
要和内容对拍分开处理：要么两边都跑同一个重算脚本再比，要么只人工过目。

## 为什么

把行高写进 parity 断言，重放会长期报「不一致」，真正的数据/结构退化就被埋在恒定噪声里；
反过来，只比取值又漏掉「中文长段落被行高裁掉」这类版式问题。两者判据不同源，混在一个断言里两头都不准。

## 证据（切片命令 ↔ 结果）

- 内容对拍全绿：`sheets: [...] [...] == 进度与问题追踪: dims gen=A1:F21 arch=A1:F21 merges=11/11   value diffs: 0`。
- 同一对文件的 `openpyxl` 行高对比：`identical heights: False diffs: {9: (83.0, 84.7)}`、
  `历史沉淀 identical heights: False diffs: {4: (128.0, 131.6), 5...}`。
- 行高由独立脚本重算：`python3.14 ~/.codex/skills/dev-weekly-report/scripts/fix_row_heights.py reports/CCM...` →
  `font=/System/Library/Fonts/Hiragino Sans GB.ttc size=13.3px line=14.2pt slack=1.1 [进度与问题追踪] raised 2 rows: [(9, 68.0, 69...)]`，
  且写入前先留了 `cp reports/...W50_周报.xlsx /tmp/w50_before.xlsx`。

## 边界 / 反例

- 只在 W49 一份文件上观测到，差异量级 0.7~3.6pt；未验证归档成品当初跑的是哪个版本/参数的 `fix_row_heights.py`，
  所以不能断定差异来源（字体度量、slack、是否只抬高）。
- 比对同一脚本、同参数的两次重跑时，行高仍可作为判据；此结论只适用于「新产物 vs 历史归档」。
- 行高不参与对拍 ≠ 行高不重要：中文换行段落被裁是真实风险，需单独跑一次重算 + 人工看，不能因为不比对就跳过。

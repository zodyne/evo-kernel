---
id: weekly-report-data-backfill-replay-parity-gate
type: playbook
status: validated
scope: global
domain: report-automation
tags: [weekly-report, yaml, xlsx, backfill, parity, openpyxl, regression]
triggers:
  - "往周报/周期报表的 YAML 数据源补录某一期数据，准备直接生成新一期 xlsx"
  - "归档目录里已有某期成品，但数据源 weeks 里查不到该期块（失败信号：重出会覆盖成品或静默丢期）"
  - "要证明补录的历史期读数没把已发布的报表改走样"
  - "生成器重跑后取值与归档成品一致，但不确定版式/合并区有没有退化"
  - "补录后旧期数字对不上，要分清是抄错还是生成器行为变了"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23e7b-17fe-71ba-872d-f25a8d9e87e3
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [xlsx-edit-verify-by-backup-cell-diff, suc221-weekly-yaml-append-parse-count]
---

# 回填历史期数据后，先用同一脚本重放该期并与归档成品逐格对拍，再生成新一期

## 主张

往周报数据源（`state/ccm-weekly-data-v2.yaml`）补录历史期（本次 W49 原本没有 YAML 块，归档里却有 W49 成品）后，
不要直接生成新一期；先用同一生成脚本把该历史期重出到临时目录，与归档成品逐格对拍。
本次判据全绿后才生成 W50：`value diffs: 0`、`merges=11/11`、`dims gen=A1:F21 arch=A1:F21`、
sheet 名一致、列宽与字体一致。零差异是「补录忠实 + 生成器仍能复现旧版式」的硬证据。

## 为什么

补录是把已发布成品**反写**回数据源：抄错一个日期、人数、条目归属，生成器都会原样带进新一期，
并借「历史沉淀」sheet 向后扩散。重放同一期并与归档成品对拍，能在写新一期之前把
「数据源内容对不对」和「生成链路有没有变」拆开验证；成本只是多跑一次生成 + 一次 openpyxl 对拍。

## 证据（切片命令 ↔ 结果）

- 确认缺期：`grep -n "^  W[0-9]*:" state/ccm-weekly-data-v2.yaml` → `15:  W44:  29:  W45:  59:  W47:  92:  W48:`（无 W49），而 `reports/` 里有 W49 成品。
- 备份数据源：`cp state/ccm-weekly-data-v2.yaml state/ccm-weekly-data-v2.yaml.bak-20261204-w50`。
- 补录：写回后 `inserted 1506 chars`，`weeks: ['W44','W45','W47','W48','W49','W50']`。
- 重放上一期：`rm -rf /tmp/w49check && python3.14 scripts/gen_weekly_report_v2.py --week W49 --data ...` →
  `✅ 已生成: /tmp/w49check/CCM调制算法研究_W49_周报.xlsx  Sheet 1: 进度与问题追踪 (问题台账 0 项)  Sheet 2: 历史沉淀 (W28~W49) total 24`。
- 对拍：`sheets: [...] [...] == 进度与问题追踪: dims gen=A1:F21 arch=A1:F21 merges=11/11   value diffs: 0`。
- 通过后才出新一期：`gen_weekly_report_v2.py --week W50 --data state/ccm-weekly-data-v2.yaml` → `✅ 已生成: .../reports/CCM调制算法研究_W50_周报.xlsx`。

## 边界 / 反例

- 依赖归档成品可得；归档成品若被人工改过（本次行高就对不上，见 `regenerated-xlsx-row-height-not-parity-signal`），
  对拍范围只能到取值/合并区/列宽，不能要求逐字节或行高一致。
- 数据源里没有的那一期只能按成品原文补录，补录质量由这次重放对拍背书；对拍只覆盖生成器实际读到的字段，
  未被渲染的字段（如内部备注）抄错不会被发现。
- 生成器版本若已改过版式，重放会报差异——此时差异可能来自模板而非数据，需先看 diff 落在哪些单元格再定性。

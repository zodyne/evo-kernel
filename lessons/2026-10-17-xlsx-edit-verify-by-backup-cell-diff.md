---
id: xlsx-edit-verify-by-backup-cell-diff
type: lesson
status: candidate
scope: global
domain: spreadsheet-automation
tags: [openpyxl, xlsx, diff, backup, style-preservation, verification]
triggers:
  - "用 openpyxl 改既有 xlsx 的单元格，准备以脚本打印的『已保存』收尾"
  - "改完 Q4 任务表/周报表格，要证明只动了目标单元格（失败信号：没有改前备份可 diff）"
  - "担心 openpyxl 写值把合并单元格、列宽、填充/边框/换行弄丢"
  - "要给出『这次改动面只有 N 格』的可复核证据"
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b2ad9003-85bb-4b7c-ab8d-4a9d864b56bd
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [docx-batch-edit-verify-by-redump]
---

# openpyxl 改既有 xlsx：用改前备份做逐单元格 diff，别信脚本自报的「已保存」

## 主张

用 openpyxl 改既有 xlsx 时，收尾判据是「改前备份 ↔ 改后文件」的逐单元格 diff + 结构/样式回读，不是脚本自报「已保存」。本次改研发部 Q4 重点任务表的 SUC221 行：改前 `cp -p` 备份，改后 diff 显示 sheet 名、维度 `A1:Q77`、合并区 `A1:N1` 均未变，只有 2 个值差异（首条为 `H9`）；`H9` 的 `fill`、`border.left` 与换行数也保持原值。

## 为什么

`openpyxl` 保存时会重写整个 xlsx 包，单元格值写入成功不代表合并区、列宽、条件格式或目标格样式没被改动；脚本自己的 `已保存` 只证明它走到了保存分支。用备份做逐格 diff 才能把「改了哪几格」与「结构有没有塌」分开验证，出问题时也有回滚基线。

## 证据（切片命令 ↔ 结果）

- 改前先读结构做基线：`R1: A1=Q4 重点任务表（2026年收官）`、`R2: A2=序号 ‖ B2=重点任务名称 …`；`=== 行高/列宽 === col widths: {'A': 6.0, 'B': 17.375, …}`；`=== R9 (SUC221) 完整内容 === A9=7 B9='SUC221项目' C9='其他新增任务' …`；`images: 0 | charts: 0 cond formatting: [<ConditionalFormatting B5>, <ConditionalFormatting B7> …]`。
- 备份：`cp -p "研发部2026 Q4 重点任务表20261016.xlsx" "研发部2026 Q4 重点任务表20261016-原始备份.xlsx"` → 两份均为 `17133` 字节。
- 改后自检：`python3 /tmp/update_q4_suc221.py` → `已保存 H9 样式保持：fill= FFFFFF00 -> FFFFFF00 | border.left= thin -> thin　H9 换行数： 4　I9 换行数： 3`。
- 与备份 diff：`sheets: ['重点任务表-硬件'] -> ['重点任务表-硬件'] dims: A1:Q77 -> A1:Q77 merges: ['A1:N1'] -> ['A1:N1'] === 值差异单元格（共 2 个）=== H9: 旧…`。
- 最后 `open ~/Desktop/"研发部2026 Q4 重点任务表20261016.xlsx"` → `已打开`（人工过目版式）。

## 边界 / 反例

- 本次 diff 只覆盖单元格值、sheet 名、维度、合并区；字体、列宽、条件格式的最终视觉效果没有逐项复验（改前只读取了列宽/条件格式作基线），`H9` 的样式检查也来自写入脚本自报。要证明版式没变仍需打开人眼确认，本次最后执行了 `open`。
- 只适用于 openpyxl 能读的普通 xlsx；宏、外部链接、图表对象、共享公式未验证。
- 若目标单元格本身就要改样式（填充/边框/换行），diff 的「样式保持」判据不适用，需改为「样式等于预期值」。

---
id: excel-verify-needs-negative-div0-fixture
type: lesson
status: validated
scope: global
domain: excel
tags: [excel, xlsx, libreoffice, formula, negative-fixture, verification]
triggers:
  - "用 openpyxl/xlsxwriter 生成带公式的 Excel，准备交付或接入验收脚本"
  - "Excel 打开看起来正常，但某格是 #DIV/0! / #REF! / #VALUE!（失败信号）"
  - "要在无 GUI 的 macOS/CI 上验收 xlsx 的公式与图表"
  - "验收脚本报『0 公式错误』，但不确定它到底能不能发现错误值"
  - "要把 xlsx 转成 PDF 作为交付物并确认没有错误值"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [macos-soffice-not-on-path-use-app-bundle, xlsx-edit-verify-by-backup-cell-diff]
---

# Excel 验收要有注入 `#DIV/0!` 的负样本：只报「0 公式错误」证明不了检测器有效

## 主张

xlsx 交付验收应包含两组：
1. **正样本**：真实产物重算/导出后 `0 formula errors`，并能转出有效 PDF（本次还断言 4 个 sheet + 图表）；
2. **负样本**：注入一个 `#DIV/0!` 的 fixture，验证器必须**拒绝**它。
只有负样本被拒，才能说明「0 公式错误」不是检测器根本没在看公式。

## 为什么

生成器（openpyxl 一类）只写公式文本，不做求值；公式错不错要等 LibreOffice 重算/导出时才暴露。
如果验收只跑正样本，「0 errors」和「检测器没实现/没扫到」输出完全一样——
这正是需要一个已知坏例来区分的地方。本次最终 PASS 的措辞就是
`0 formula errors, valid PDF; rejected #DIV/0! fixture`：两类断言都在同一条验收里。

## 证据（切片命令 ↔ 结果）

- 检测器确实会报错误值（本次出现 `Sheet!A1 = #DIV/0!`）：
  `LibreOffice 26.8.3 build 1 082986e0cae7a351ff1aec9515dba3c453aec5c0  [FAIL] 检测到 1 处 Excel 公式错误:   - Sheet!A1 = #DIV/0! /Users/…`
- 最终验收把正/负样本一起判：
  `[PASS] Prism offline demo: snapshot, 4 sheets, chart, 0 formula errors, valid PDF; rejected #DIV/0! fixture.`
- 同一套产物链路在别处也走过整包重跑：
  `[OK] 已生成交付级 Excel: /Users/zodyne/pri…`（说明验收对象是实际生成物，不是手写样例）。

## 边界 / 反例

- 切片没有展示 fixture 的构造命令，也没有把 `[FAIL] 检测到 … #DIV/0!` 与「这是负样本」逐字绑定；
  因此本条不主张「那次 FAIL 一定是 fixture」——它只证明**检测器会对 `#DIV/0!` 报错**，
  以及**最终 PASS 明确要求拒绝一个 `#DIV/0!` fixture**。
- 负样本的期望退出码要写清楚：验证器「检测到错误而非零退出」是负样本的 PASS；
  若外层脚本用 `set -e` 跑负样本，需要显式反转判定，否则会把「检测器工作正常」记成流程失败。
  （本次 `[FAIL]` 前缀与 `set -e` 的组合是否就是这个坑，切片不足以定论。）
- 本条不覆盖公式正确性（业务口径）；只覆盖「错误值能否被发现」这一层。

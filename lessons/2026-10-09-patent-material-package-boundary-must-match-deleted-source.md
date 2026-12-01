---
id: patent-material-package-boundary-must-match-deleted-source
type: lesson
status: candidate
scope: project:pcf_bundle_v2
domain: documentation-provenance
tags: [patent, disclosure, material-package, README, provenance, deleted-source]
triggers:
  - "整理专利技术交底书配套材料包，正文被移出仓库但 README 仍称随包提供"
  - "材料包目录/README 还列着已删除的 docx 或正文章节引用（失败信号）"
  - "交底书与代码材料分开交付，要判断哪些引用仍可复核"
  - "删掉源文档后准备只改文件树，不同步包说明（失败信号）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:d9de9faf-ba6a-410c-b6b7-1657a886dfc1
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [extraction-brief-provenance-baseline, doc-revision-keep-provenance-column]
---

# 专利材料包的边界说明必须与实际随包文件一致

## 主张

专利交底书正文从代码材料包移出后，README 和目录清单必须明确说明正文不再随包提供、需要另行获取，并删除文件树中对 `.docx` 的“随包存在”表述；但若代码/README 中仍保留“交底书第 x.x 节”的出处对照，应明确这只是外部正文引用，不能伪装成包内可复核证据。不要把已删除的 `.docx` 恢复进包来掩盖边界变化。

## 为什么

会话中用户确认交底书是有意删除的；随后 README 被更新为“交底书正文已于 2026-09-28 移出本包、需要另行获取”，并从目录树删去 `.docx` 行，同时保留原有章节出处对照。这样包的可交付边界与磁盘事实一致，也保留了材料与外部正文的 provenance；否则下游会按 README 找不到文件，或把指向包外正文的章节引用误当成本地证据。

## 证据（会话命令/结果）

- 会话记录用户确认：`交底书我是我删除的`；助手据此不恢复 docx。
- 随后记录的提交摘要：`0170b54 移出交底书正文 .docx，README 同步说明`，其中说明 README 加入“交底书正文已于 2026-09-28 移出本包、需要另行获取”，并删去目录树中的 `.docx` 行。
- 同一摘要记录正文中的“交底书 x.x 节”出处对照仍保留，因为它们仍指向那份外部正文。

## 边界 / 反例

- 这是材料包边界和 provenance 规则，不是“所有被引用的外部文档都必须复制进仓库”的规则；外部正文若需完全离线复核，应另行交付并记录版本或哈希。
- 本条证据是用户确认和提交摘要，verified_by 标为 human；不要把 README 更新本身描述成自动一致性测试。
- 若文档并非有意移出而是误删，先恢复或从基线核对，再按实际意图更新 README；本条不授权擅自删除或恢复用户文件。

## 失败信号

- README 仍称材料包“配套交底书”，但 `find` 找不到相应 `.docx`。
- 目录树列出已不存在的正文，或正文引用被读者误认为包内证据。
- 为了让材料包看起来完整，准备恢复用户明确移出的源文档。

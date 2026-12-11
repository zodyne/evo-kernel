---
id: doc-classifier-change-diff-per-path-type-action
type: lesson
status: validated
scope: global
domain: doc-governance
tags: [doc-inventory, manifest, classification, regression, diff]
triggers:
  - "给文档盘点脚本加/改类型兜底规则（fallback types），想用 unclassified 数量下降证明改对了"
  - "改完分类表，unclassified 从 52 降到 16，但说不清到底哪些文件被改判了（失败信号）"
  - "手上只有前后两次运行的 summary 计数，要判断分类规则有没有把原本正确的 type/action 带偏"
  - "盘点脚本要把报告写到正式 reports 目录，但想保留改动前后的两份可对照产物"
  - "看到 manifest 里 flags.unclassified 的 Counter，纠结该按后缀还是按路径核对改动影响"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25da1-ade9-7232-9400-839ff24dd34c
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [doc-inventory-needs-review-suffix-counter, count-only-acceptance-gates-miss-value-drift]
---

# 分类规则改动的验收：按路径 diff 前后 manifest 的 (type, action)，别只看 unclassified 总数

**主张**：给文档盘点脚本加「兜底类型」这类分类规则后，`unclassified 52 → 16` 只说明洞变小，不说明改了哪些文件。
把改动前后两次运行的 manifest 各写到一个临时 reports 目录，用 `path` 做键逐路径比 `(type, action)`，
本轮才看清 52→16 背后有 17 条具体改判（例：`…/anchor_residual/RESEARCH.md` 从
`unclassified / needs_review` 变成 `design / import`），再逐条判「是不是我要的」。

**做法**

1. 旧产物先不动，把现有 manifest 当基线读（本会话基线：`flags: {'oversize': 414, 'broken_link': 15, 'unclassified': 52}`）。
2. 改完规则复跑，报告**另写临时目录**（`--reports-dir /tmp/p0check`，复跑用 `/tmp/p0check3`），
   不覆盖正式 reports，前后两界都还在。
3. 用 `a = {e['path']: e for e in json.load(...)['manifest']}` 摊平两份，只打印 type/action 变化的项，
   总数计数器看不出的「改判」这时才逐条现身。

**证据（切片命令 ↔ 结果）**

- 基线：读 `…/doc_manifest_s…` → `flags: {'oversize': 414, 'broken_link': 15, 'unclassified': 52}`，
  `unclassified types: Counter({'unclassi…`。
- 加兜底类型后：`doc_inventory.py --project suc221 --reports-dir /tmp/p0check` → `unclassified: 16`（并列出 16 条具体路径）。
- 逐路径对差：`a={e['path']: e for e in json.load(open('/tmp/p0check…` → `✗ type changes: 17`
  首条 `('pointcloud/2.0/docs/anchor_residual/RESEARCH.md', 'unclassified', 'design', 'needs_review', 'import')`。
- 再复跑到干净目录：`rm -rf /tmp/p0check3 && … doc_inventory.py --project suc221 --reports-dir /tmp/p0…` →
  `by_action: import 231 · skip 8378 · needs_review 23`（对照基线 `import 222 · needs_review 38`）。

**边界 / 反例**

- 改判不必然是错误：兜底类型本来就是要把 unclassified 定向到 design/import。逐路径 diff 的价值是
  把「指标变化」变成可逐条签字的清单，不是自动判定对错。
- **对差通过 ≠ 改动已验收**：本会话末尾 `python -m unittest tests.test_doc_inventory -q` 出现
  `FAIL: test_archived_status_suggests_archive_folde…`，说明分类数量对上了，测试门仍红。本条只主张对差方法。
- 只在盘点产物带稳定主键（`path`）时适用；主键本身被改名/归一化时，对差会退化成「全量新增 + 全量删除」。
- 与 `doc-inventory-needs-review-suffix-counter` 互补：那条解决「先改哪条规则」，本条解决「改完怎么证明只改了想改的」。

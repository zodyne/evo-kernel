---
id: structure-only-pass-is-not-semantic-pass
type: lesson
status: validated
scope: project:code-atlas
domain: verification
tags: [m1, gate, semantic-verification, annotation, unverified, check-py]
triggers:
  - "code-atlas M1/G1 门禁输出 STRUCTURE_ONLY_PASS_NOT_SEMANTIC_OR_USER_APPROVAL，准备当成验收通过"
  - "样本字段/调用数刚好卡进配额（dev 50、holdout 50、calls 60）就想宣布标注完成（失败信号：只核过计数没核过内容）"
  - "AST review 的 preprocess/AST exit code 全为 0，想据此说标注正确"
  - "要向人汇报『结构通过』与『语义通过』的区别，手上只有 check.py 的 counts"
  - "逐项核对结果里 UNVERIFIED 占多数，却只引用 CORRECT 的数量"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23554-e066-70a5-aa8a-8e4e2c343faf
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [transcription-compile-gate-not-semantic-correctness, holdout-acceptance-quantify-sample-overlap, acceptance-matrix-audit-by-gate-run-lines]
---

# 配额达标 + 结构门 PASS ≠ 标注语义正确：必须同时报 verdict 分布

## 主张

code-atlas 的 M1 结构门（`check.py`）只回答「样本数量与格式是否合规」，它自己输出的 status 就是 `STRUCTURE_ONLY_PASS_NOT_SEMANTIC_OR_USER_APPROVAL`。同一批样本在逐项核对里可以几乎全是 UNVERIFIED：本次 100 个字段 / 120 条调用全部满足配额（dev 50+60、holdout 50+60）且结构门 PASS，但逐项 verdict 只有 **8 个字段 CORRECT**，**92 个字段 + 118 条调用仍是 UNVERIFIED**。因此汇报时不得把 status 截成「PASS」，必须同时给出 CORRECT/UNVERIFIED 的分布，否则读者会把结构合规误读为标注正确。

## 证据（切片命令 ↔ 结果）

- 结构门：`python3 /Users/zodyne/Dev/code-atlas/.atlas-gates/m1-evidence-repair/g1-4/check.py`
  → `{"status": "STRUCTURE_ONLY_PASS_NOT_SEMANTIC_OR_USER_APPROVAL", "counts": {"dev": {"fields": 50, "calls": 60}, "holdout": {...}}`
  （status 字段本身写明「非语义、非用户批准」。）
- 配额由生成脚本自报：`generate.py` → `{"dev": {"fields": 50, "calls": 60}, "holdout": {"fields": 50, "calls": 60}}`
  → 合计 100 字段（要求 95–105）、每集 50（要求 45–55）、120 调用（要求 ≥100），数字全合格。
- 逐项核对：读 `ast-review.json` 的统计
  → `global Counter({('calls', 'UNVERIFIED'): 118, ('fields', 'UNVERIFIED'): 92, ('fields', 'CORRECT'): 8, ('calls', 'CORRECT')...})`
  → 字段侧 92 + 8 = 100，即只有 8/100 被判 CORRECT；调用侧 118 条 UNVERIFIED。

## 为什么

结构门的判据是「文件存在、JSON 可解析、计数在区间内、样本集不重叠」这类可机械检查的条件；它不读源码表达式，也不判断标注是否指向真实字段/调用。计数达标只证明**样本形状**对，不证明**内容**对。把 `STRUCTURE_ONLY_PASS...` 这串 status 在汇报里简写成 PASS，等于把「形状对」升级成「内容对」，是本条要防的误读。

## 边界 / 反例

- 结构门不是没用：它能挡住空样本、配额不足、路径重复等低级错误；本条反对的是把它当语义验收，不是反对跑它。
- 8/100 CORRECT 是当时逐项核对的快照，不代表最终质量；但「UNVERIFIED 占多数」这一分布本身足以否定「标注已完成」的结论。
- 如果某项 workflow 明确只要求结构合规（例如仅做格式回归），则结构 PASS 足够；此时应在结论里写明适用范围。

## 失败信号（未来命中即该想起本条）

- 汇报里只有 `PASS` / counts，没有 CORRECT/UNVERIFIED 分布。
- 看到 `fields 50 / calls 60` 对齐配额就关掉任务。
- 门禁 status 被截断成 `PASS`（原文含 `NOT_SEMANTIC_OR_USER_APPROVAL`）。

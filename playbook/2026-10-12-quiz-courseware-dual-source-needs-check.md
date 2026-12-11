---
id: quiz-courseware-dual-source-needs-check
type: lesson
status: validated
scope: global
domain: technical-teaching
tags: [quiz, courseware, dual-source, drift, check-gate, teaching]
triggers:
  - "题库（json）与课件（md）分两份存储的教学材料，加题/改题后两边可能对不上"
  - "题库里的题号在课件里找不到，或两边条目数不一致（如 42 vs 30）（失败信号）"
  - "设计『题库 + 课件』双源结构，想知道怎么防漂移"
  - "交付课件前靠肉眼核对题号齐不齐（失败信号）"
  - "给教学材料加一条能进 CI/收尾检查的一致性门"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a1170f-46e1-737d-982c-a577248a1935
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [teaching-algorithm-course-from-budget-to-mechanism-to-audit, generated-manual-edit-template-then-rebuild]
---

# 题库与课件是两份真相时会漂移：必须有一条机械对账命令（题号双向差集）

## 主张

课件（md）和题库（json）分成两份文件时，两边必然漂移，肉眼核对救不了。做法是给课件工具链加一条机械对账命令（如 `quiz.py --check`），输出"只在题库里/只在课件里"的题号清单，并在一致时给出可判定的成功信号（`✓` + 退出码 0），让它能进 CI 或收尾检查。

## 为什么

本次就是活例：题库已经改到 42 题，课件还停在 30 题，只有跑对账命令才发现；补齐课件后两边才一致。没有这条命令，漂移只会在用户做到某一题时才暴露（"课件里没有这道题"），或者根本不被发现。

## 证据（会话切片，命令 ↔ 结果）

- 漂移实况：`python3 quiz.py --check` → `题库 42 题 · 课件 30 题 ⚠ 只在题库里、不在课件里：['0.1', '0.2', '0.3', '0.4', '0.5', '0.6', '0.7', '0.8', '0.9', '0...`。
- 修复后同一命令：`题库 42 题 · 课件 42 题（含术语表 12 行） ✓ 题库与课件一致`，`退出码 0`。
- 对账与进度是两条独立检查：`python3 quiz.py --status` 按部分/题号列进度（如 `第 6 部分 · 工程与验证 ░░░… 0/4`），`--check` 只管题库↔课件一致性。
- 收尾再次确认：`python3 quiz.py --check && python3 quiz.py --status | tail -6` 正常，随后清理试答数据（`rm -rf results`）。

## 边界 / 反例

- 对账口径包含非题条目：成功行写的是"课件 42 题（含术语表 12 行）"，说明课件侧计数把术语表也算了一类条目；改动对账口径（只数题、或不数术语表）时要同步改两侧的解析，否则会对不上。
- 题号列表里的 `'0.1'…'0.9'` 是本次缺口的实例，不代表漂移一定集中在某一部分。
- 本条只管"两份源的一致性"；教学材料的组织顺序/内容取舍是另一条（见 `teaching-algorithm-course-from-budget-to-mechanism-to-audit`）。

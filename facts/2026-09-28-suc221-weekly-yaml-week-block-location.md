---
id: suc221-weekly-yaml-week-block-location
type: fact
status: validated
scope: project:suc221
domain: project-management
tags: [suc221, 周报, YAML, weeks, issues, 台账]
triggers:
  - "在 state/suc221-weekly-data-v2.yaml 里录入新一期周报数据（如 W41）"
  - "新周块准备直接追加到 YAML 文件末尾，不确定是否会被生成器读到"
  - "要更新问题台账（P10 等的 due / owners / 最新进展），不确定写在哪一段"
  - "想确认该 YAML 的 weeks / completed / issues 分段结构与各自行数"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0d1f4-0a60-71ea-a9bc-c45cb9820457
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [report-generator-extend-via-optional-data-field]
---

# 周报 YAML 是 weeks:/completed:/issues: 三段结构，新周块插在 weeks: 段末尾

## 主张

`state/suc221-weekly-data-v2.yaml` 按段组织：`weeks:`（按周追加的周块，含 `date_range` 与各模块 `summary`）→ `completed:` → `issues:`（问题台账，`- id: P10` … `P16`，含 owners/due/status/updates）。新增一期的周块要插在 `weeks:` 段末尾（最后一个周块之后、`completed:` 之前）；问题台账更新写在 `issues:` 段对应 id 下，不是写进周块里。

## 证据（切片命令 ↔ 结果）

- 结构定位输出 → `=== YAML 结构：W39 结尾 → completed 段 5:weeks: 530:completed: 552:issues:`。
- 录入 W40 后的 diff：`diff <(cat /tmp/suc221-weekly-data-v2.yaml.bak-w40) <(cat state/suc221-weekly-data-v2.yaml)` → `529a530,544 >   # ══... >   # W40（2026-09-24 录入，只录点云一条，其余模块待口述）`（插在第 529 行之后，即 W39 块末尾、`completed:` 之前）。
- `grep -n "id: P1[0-6]" ...` → `641:- id: P10 652:- id: P11 ... 709:- id: P16`（台账项都在 `issues:` 段内，周块里没有）。
- 录入后 `python3.14 scripts/gen_weekly_report_v2.py --week W40` → 正常渲染 `Sheet 1: 进度与问题追踪 (12 项)`。

## 边界

- 行号（5/530/552、529）是 2026-09-24 版本的快照，会随期数增加漂移；定位请按段名 `weeks:` / `completed:` / `issues:`，不要按行号。
- 只验证了「周块放在 weeks 段末尾」这一种写法；把周块放到文件末尾能否被生成器读到，本次没有证据。

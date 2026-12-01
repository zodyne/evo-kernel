---
id: suc221-weekly-number-not-iso-week
type: fact
status: validated
scope: project:suc221
domain: project-management
tags: [suc221, 周报, 周号, ISO周, 汇报周期]
triggers:
  - "为无人机避障雷达周报确定下一期编号与汇报周期，准备跑 gen_weekly_report_v2.py --week W<n>"
  - "想用 date +%V / ISO 周号推算本期 W 编号（失败信号：结果比项目编号小 1，会把上一期当本期重出）"
  - "上一期周块 W39 的 date_range 是 2026-09-14 ~ 09-18，要推 W40 的日期范围"
  - "周报周期该算到周五还是周日拿不准"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0d1f4-0a60-71ea-a9bc-c45cb9820457
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [report-generator-extend-via-optional-data-field]
---

# 周报周号按前一期 +1 递推（比 ISO 周号大 1），汇报周期是周一~周五

## 主张

无人机避障雷达周报的 W 编号不是 ISO 周号：实测 W39 = 2026-09-14 ~ 09-18（周一~周五）、W40 = 2026-09-21 ~ 09-25（周一~周五），而这两个区间对应 ISO 2026-W38 / W39 —— 项目周号比 ISO 周号大 1。确定本期编号应取 YAML `weeks:` 段最后一个周块 +1，并沿用「周一~周五」的 date_range；不要用 `date +%V` / ISO 周号直接推 `--week`，否则会把上一期当本期重出。

## 证据（切片命令 ↔ 结果）

- `sed -n '499,600p' .../state/suc221-weekly-data-v2.yaml` → 末个周块 `W39: date_range: 2026-09-14 ~ 2026-09-18`。
- `python3.14 scripts/gen_weekly_report_v2.py --week W40` → 生成 `reports/无人机避障雷达_W40_周报.xlsx`；openpyxl 回读表头 → `... W40 汇报周期：2026-09-21 ~ 2026-09-25 ...`。
- 录入 W40 时的 YAML 注释：`# W40（2026-09-24 录入，只录点云一条，其余模块待口述）`。
- 会话当天 `date "+%Y-%m-%d %A"` → `2026-09-24 Thursday`，落在 W40 周期内。
- ISO 校验（isocalendar 计算）：09-14 → 2026-W38，09-21 → 2026-W39。

## 边界

- 「比 ISO 大 1」由本次两个连续周块观测得出；稳妥规则是「上一期 +1」，续期时以 YAML 里最后一个周块的 date_range 为准。
- 汇报周期只观测到周一~周五这一种（W39/W40 均如此）；含周末的写法本次没有证据。

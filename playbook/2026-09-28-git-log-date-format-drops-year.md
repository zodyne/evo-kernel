---
id: git-log-date-format-drops-year
type: lesson
status: validated
scope: global
domain: git
tags: [git-log, date-format, 仓库巡检, 时间线, 跨年]
triggers:
  - "用 git log --date=format:'%m-%d %H:%M' 之类不带年份的格式汇总多个仓库的最近活动"
  - "仓库巡检日志里旧提交看起来像本期新提交（失败信号：月-日比相邻新提交还晚）"
  - "跨年仓库里既有新提交又有 2024/2025 的初始提交，要判断哪些属于本周/本期工作"
  - "给周报或进展报告做多仓库提交时间线取证"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0d1f4-0a60-71ea-a9bc-c45cb9820457
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: []
---

# `git log --date=format` 去掉年份会让跨年老提交冒充本期活动

## 主张

用只含月日的格式（如 `--date=format:"%m-%d %H:%M"`）做仓库巡检时，跨年仓库里上一年的旧提交会显示成「当月晚些时候」，与本期新提交混在一起无法区分。判断提交新旧、是否属于本期工作时，应使用带年份的 `%Y-%m-%d` 或 `--date=iso`。

## 证据（切片命令 ↔ 结果）

- `git -C wtr10_v3.00 log -8 --format="%ad %h %s" --date=format:"%m-%d %H:%M"` →
  `09-20 08:24 aaae577 Merge branch 'master' into 'main'`
  `09-27 10:19 bac2547 wtr10 v3.00 initialize`
  —— 后一条看起来比前一条晚 7 天。
- 同一仓库改 `--date=iso`：`2026-09-20 08:24:02 +0000 aaae577 Merge branch 'master' into 'main'`、`2024-09-27 10:19:53 +0800 bac2547 ...` —— 后者其实是 2024 年的初始提交，不是本期活动。
- 该轮巡检正是为「分析 dev 目录下毫米波雷达项目工作状态、总结周报」判断 09-18 以来哪些仓库有活动，误判会直接写进周报。

## 边界

- `git log` 默认按拓扑序，父提交排在新提交之后是正常现象；本条针对的是显示格式丢掉年份后新旧无法分辨。
- 带 `--since` 过滤时旧提交不会进来，不受影响；不带过滤直接看 log、又要判断「最近活动」时才会踩到。
- 若本来就只想看月日趋势、不关心年份，该格式仍可用。

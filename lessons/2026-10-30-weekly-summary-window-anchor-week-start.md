---
id: weekly-summary-window-anchor-week-start
type: lesson
status: candidate
scope: global
domain: git
tags: [周报, git-log, 时间窗, 多仓巡检, 提交计数]
triggers:
  - "被要求『总结本周开发情况』，准备跑 git log --since 统计多个仓库的提交"
  - "周中/周五做周报，手上同时有『过去 7 天』和『本周一以来』两个起点（失败信号：同一仓库两种口径条数对不上）"
  - "多仓提交计数里某仓库从 8 条直接变成 0（失败信号：--since 起点沿用了 7 天前，把上周五~周日算进本周）"
  - "用 date -v-7d 或 date -d '7 days ago' 推算『本周』起点"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd2ff608-0219-4d47-b14f-caedd8e03118
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [git-log-date-format-drops-year]
---

# 「本周」统计要锚本周一，不能沿用「过去 7 天」窗口

## 主张

汇总「本周开发情况」时，`git log --since` 的起点必须钉在**本周一**（macOS: `date -v-mon +%Y-%m-%d`），不能用「过去 7 天」（`date -v-7d`）。在非周一的日子（如周五），两者相差的是「上周五~周日」整段，会把上一周的提交静默计入本周产出。

## 证据（session dd2ff608 切片，命令 ↔ 结果）

- `$ date "+today=%Y-%m-%d (%A) %H:%M"; ... week_start(Monday)=$(date -v-mon ...); 7d_ago=$(date -v-7d ...)`
  ↳ `today=2026-10-30 (Friday) 09:44  week_start(Monday)=2026-10-26  7d_ago=2026-10-23 09:44`
  —— 周五这天，7 天窗口的起点 10-23 落在**上周五**，比本周一多出 10-23~10-25 三天。
- `$ cd ~/Dev && for g in $(find . -maxdepth 3 -name .git ...); do ... git -C "$r" log --since="2026-10-23 00:00" --oneline | wc -l`
  ↳ `9 ./ccm  9 ./algommw  8 ./pcf_bundle_v2  5 ./afm761-dev  3 ./algommw-plus  1 ./ccm-golay-archive`
- `$ cd ~/Dev && for g in ...; do ... git -C "$r" log --all --since="2026-10-26 00:00" --oneline | wc -l`
  ↳ `9 ./ccm  9 ./algommw  3 ./afm761-dev  1 ./ccm-golay-archive`
  —— `pcf_bundle_v2` 8→0、`algommw-plus` 3→0、`afm761-dev` 5→3。第二条命令还多了 `--all`（只会多计、不会少计），因此这两个仓库归零**只能**由起点 10-23→10-26 解释：它们的 8 条和 3 条提交全部落在 10-23~10-25；afm761-dev 至少 2 条同段。
- 若按 7 天窗口写周报，这 ≥13 条（pcf 8 + algommw-plus 3 + afm761-dev ≥2）上周的提交会被记成本周产出，而本周这三天恰恰是「周末」段。

## 为什么

这种错误是静默的：数字非零、格式正常，只是把上周的工作算进本周，并让某些仓库看起来本周突然很忙。`--all` 的存在让「8→0」不能被分支覆盖差异解释，是一次干净的反证：只有窗口起点能造成负增长。

## 边界

- 周一当天两者恰好相同，问题只在周中/周末暴露；正因为多数会话不会在周一跑，才容易一路沿用 7 天口径。
- 团队若把「本周」定义为周日~周六，锚点相应改为周日，但必须在报告里写死口径；**不要**一边说「本周」一边用 7 天窗口。
- 任务本来就是「最近 7 天」（如滚动巡检）时，7 天窗口是对的，本条只限制「本周」这个词。
- macOS BSD date 才有 `-v-mon`；GNU date 用 `date -d 'last monday'`（周一当天需单独处理），周起点应显式算出并打印进日志，便于复核。

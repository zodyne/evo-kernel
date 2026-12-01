---
id: suc221-weekly-report-chain-in-archived-workspace
type: fact
status: validated
scope: project:suc221
domain: project-management
tags: [suc221, 周报, workspace, gen_weekly_report_v2, 路径迁移, path-rot]
triggers:
  - "要生成或更新无人机避障雷达（SUC221）周报，先找周报的 YAML 数据、生成脚本与历史 xlsx"
  - "在 ~/Desktop/workspace 找不到周报链路（失败信号：该目录已不存在，2026-09-03 的打包 README 仍写它是权威链路）"
  - "find ~ -maxdepth 5 -name '*周报*.xlsx' 零命中，误判周报资料丢失（失败信号：产物在 home 下第 6 层）"
  - "要跑 gen_weekly_report_v2.py 但不确定工作目录、数据文件与产物目录"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0d1f4-0a60-71ea-a9bc-c45cb9820457
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [report-generator-extend-via-optional-data-field, episode-suc221-faf-progress-report-pipeline]
---

# 无人机避障雷达周报链路在 `~/Documents/桌面归档-2026-09-16/目录/workspace/`

## 主张

周报的权威链路（本次实际读写并在其上生成产物）是：

`~/Documents/桌面归档-2026-09-16/目录/workspace/`
- 数据：`state/suc221-weekly-data-v2.yaml`（按周块累计）
- 生成器：`scripts/gen_weekly_report_v2.py`（`--week W40`）
- 产物：`reports/无人机避障雷达_W40_周报.xlsx`

旧文档里写的 `~/Desktop/workspace/` 已不存在（2026-09-03 的 ucm221-weekly-report-export 打包 README 仍标注它是「周报权威链路」），按旧路径找会扑空；按 `maxdepth 5` 做全盘搜索也搜不到（产物在 home 下第 6 层），别据此判断周报资料丢失。

## 证据（切片命令 ↔ 结果）

- `ls -d ~/Desktop/workspace 2>/dev/null && ls -la ~/Desktop/workspace | head -30; ... find ~ -maxdepth 5 \( -name "*周报*.xlsx" ... \)` → Desktop/workspace 一段无输出、深度 5 搜索为空（目录不存在 / 层数不够）。
- `find ~ -maxdepth 6 \( -name "无人机避障雷达_W*.xlsx" -o -name "*weekly-data*.yaml" ... \)` → 命中 `/Users/zodyne/Documents/桌面归档-2026-09-16/目录/...`。
- `ls -lt ~/Documents/桌面归档-2026-09-16/目录/workspace/reports/ | head -90` → `无人机避障雷达_W39_周报.xlsx`（20081 字节，Sep 18 15:17）等历史产物在该目录。
- `cd ~/Documents/桌面归档-2026-09-16/目录/workspace && python3.14 scripts/gen_weekly_report_v2.py --week W40` → `✅ 已生成: .../workspace/reports/无人机避障雷达_W40_周报.xlsx　Sheet 1: 进度与问题追踪 (12 项)`。
- 切片「写/改文件」只列出该目录下的 `state/suc221-weekly-data-v2.yaml` 与 `scripts/gen_weekly_report_v2.py`。
- `cat ~/Documents/桌面归档-2026-09-16/目录/ucm221-weekly-report-export/README.md` → `打包日期:2026-09-03 来源:~/Desktop/workspace/(周报权威链路)`（旧路径，已失效）。

## 边界

- 同机还观察到 `~/Documents/04_工作备份/workspace/`（结构相似），本次未验证它与归档目录的同步关系；本次全部读写与生成都发生在归档目录。
- 观测时点 2026-09-24；归档目录若再次搬迁，条目里的路径需要连带更新。
- `maxdepth` 是相对 home 计的：`Documents(1)/桌面归档-2026-09-16(2)/目录(3)/workspace(4)/reports(5)/文件(6)`。

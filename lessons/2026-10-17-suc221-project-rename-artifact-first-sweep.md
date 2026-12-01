---
id: suc221-project-rename-artifact-first-sweep
type: lesson
status: candidate
scope: project:suc221
domain: doc-artifact-workflow
tags: [suc221, 周报, rename, generated-artifact, stale-reference, xlsx]
triggers:
  - "项目显示名要改（清除『避障/反无』等禁用字眼），准备只改 YAML 的 project.name 与主生成器"
  - "改完源文件准备宣布干净（失败信号：历史 xlsx 的标题/文件名仍带旧名）"
  - "周报链路三个源文件已 grep 无命中，但 reports/ 里还有旧标题"
  - "要找出某个历史 xlsx 是哪个脚本生成的（产物标题里有旧项目名）"
  - "改名收尾要给出可复核的『全链路干净』判据"
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b2ad9003-85bb-4b7c-ab8d-4a9d864b56bd
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [docx-batch-edit-verify-by-redump]
---

# 项目改名收尾先扫已生成产物：产物里的旧标题会指向漏改的生成器

## 主张

项目改名（本次把「无人机避障雷达」改为「SUC221 无人机探测」并清「避障/反无」禁用字眼）的收尾要扫**已生成产物**，不能只扫源文件：历史 xlsx 的标题不会随生成器改名而变，而产物里的旧标题还能反查出你漏改的生成器。本次三个源文件已 `rg` 无命中时，`reports/` 仍残留 `SUC221_软件算法阶段性汇报.xlsx` 的旧标题「UCM221 无人机避障雷达 — 软件算法阶段性汇报」；由这条产物标题查到 `scripts/gen_suc221_stage_report.py:330` 的硬编码标题，改完生成器并就地 patch 历史产物，才做到周报链路 `state/ scripts/ reports/` 全部干净。

## 为什么

源文件和产物是两套副本：`rg` 源文件只能证明「下次生成会干净」，不能证明「已经生成的文件干净」。本次历史产物（W31/W33）是就地 patch 标题，当前期 W43 是修生成器后重生成；两条路径都走了。只扫主链路（YAML + 周报生成器 + 同步脚本）仍漏掉同工作区里另一个汇报生成器；同一个生成器必须同时修，否则下一次生成又把旧名带回。

## 证据（切片命令 ↔ 结果）

- 初始源扫描：`rg -n "避障|project:" state/suc221-weekly-data-v2.yaml ...` → `2: name: 无人机避障雷达技术研究`；生成器 v2 → `3:无人机避障雷达技术研究 — 周报 E…`。
- 同轮扫描还命中同步脚本：`scripts/sync_weekly_to_cloud.sh:19:scp "$CLOUD:~/suc221-weekly/reports/无人机避障雷达_${WEEK}_周报.xlsx"`。
- 回读**已生成**的 W43 周报：`[进度与问题追踪] 无人机避障雷达技术研究 — 进度与问题追踪 W43`、`[历史沉淀] 无人机避障雷达技术研究 — 历史任务记录（含 W43 更新）`、`命中: 2` —— 源文件改了，产物里仍有旧名。
- 修源后重生成：`✅ 已生成: .../reports/SUC221无人机探测_W43_周报.xlsx`（当前期用重生成）。
- 历史产物扫描先报：`✗ SUC221_软件算法阶段性汇报.xlsx [阶段性汇报] A1: UCM221 无人机避障雷达 — 软件算法阶段性汇报 reports/*.xlsx 残留命中: 1`，同一行紧接着 `=== 源文件残留检查 === ✓ 三个源文件已无命中` —— 源干净 ≠ 产物干净。
- 由产物标题反查生成器：`rg -n "避障|反无|UCM221" scripts/gen_suc221_stage_report.py` → `330: apply_cell(c, "SUC221 无人机避障雷达 — 软件算法阶段性汇报"`、`19:OUTPUT = "SUC221_软件算法阶…`。
- 就地 patch 历史产物：`[阶段性汇报] A1: UCM221 无人机避障雷达 — 软件算法阶段性汇报 → SUC221 无人机探测 — 软件算法阶段性汇报　替换处数: 1`。
- 收尾判据：`rg -l "避障|反无" state/ scripts/ reports/` → `=== ① 周报链路（state/ scripts/ reports/）=== ✓ 全部干净`。

## 边界 / 反例

- 本次只把**周报链路** `state/ scripts/ reports/` 扫干净；链路外仍有旧名，例如 `_system/state/ucm221-weekly-data-v2.yaml`、`USER.md`、`memory/*`、`downloads/knowledge-graph.dot`，本次未处理。不要把「周报链路干净」说成「全工作区干净」。
- 历史产物是**就地 patch**（W31/W33 等旧 xlsx），当前期 W43 是**修生成器后重生成**；两种处理不要混。patch 历史产物会改动归档记录，是否允许应由任务约束决定。
- 本次只验证 xlsx 的 `A1` 标题文本；图表/图片里的文字、批注、条件格式中的旧名未验证。
- 「产物旧标题能反查生成器」依赖产物里保留了可搜索的项目名；若产物只有缩写或图片标题，这条线索不成立。

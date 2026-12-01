---
id: extracted-project-scripts-verify-from-foreign-cwd
type: lesson
status: candidate
scope: global
domain: refactoring
tags: [extraction, cwd, relative-path, repo-root, smoke-test, standalone-project]
triggers:
  - "把脚本/诊断工具从大仓抽成一个独立项目或子包，准备宣布搬完"
  - "抽取后只在项目目录内跑过脚本，没从外部 cwd 调用过（失败信号：脚本依赖「当前目录=旧仓库根」）"
  - "脚本报 data/... 下没有 xxx.bin / 找不到输入目录，但文件在旧仓库里明明存在（失败信号：路径基准漂移）"
  - "独立项目里要跑回归/诊断脚本，需要它们在任何 cwd 下都能找到数据与写出结果"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f79edd26-a6fa-481c-8983-0b579151bd81
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [relative-path-list-breaks-when-cd-away, bash-cwd-persists-across-claude-code-calls]
---

# 抽取成独立项目后，每个脚本都要从项目外的 cwd 逐个跑一遍

## 主张

把脚本从大仓抽成独立项目/子包时，「在项目目录里能跑」不算数：脚本里常隐含「当前工作目录=旧仓库根」或 `__file__` 相对旧布局的假设。验收必须从项目外的 cwd（如 `/tmp`）用绝对路径逐个脚本跑一遍；失败信号是找不到输入/数据目录。修法是脚本内向上搜索仓库根并 chdir（或把输入/结果路径显式参数化）。

## 证据（本会话命令 ↔ 结果）

- 独立项目逐个脚本验证（均从 `/tmp` 调用）：`sim/arch_sim.py OK  diag/chk_points.py FAIL  diag/diag_anchor.py …`——只在项目内验证时这个问题不出现。
- 暴露方式：`cd /tmp && python3 /Users/zodyne/Dev/anchor-residual/diag/chk_points.py` → `data/SUC221_Target_20260907_172819 下没有 TarData*.bin / *_Target_*.bin`（数据其实存在，只是脚本按旧 cwd 找）。
- 修法与复验：`chk_points 已补 chdir === 复验全部 === sim/arch_sim.py OK  diag/chk_points.py OK  diag/diag_anchor.py OK…`；另有三处诊断脚本改为「向上搜索仓库根」，回归结果路径从硬编码改为 `_results_path`。
- 打包项目最终在项目外 cwd 复跑：`[自查] g≡0 时 |输出 − 标准化锚| = 0.00e+00` 等冒烟全部通过。

## 边界 / 反例

- 本条只覆盖数据/结果文件的路径基准；`sys.path`/import 原仓包的依赖是另一类问题（抽取时要么随包复制、要么显式声明）。
- 「向上搜索仓库根」要求目标树里存在可识别的标志（如 `python/lib`）；对没有标志的目录，退而求其次是把路径做成 CLI 参数并在 README 写死基准。

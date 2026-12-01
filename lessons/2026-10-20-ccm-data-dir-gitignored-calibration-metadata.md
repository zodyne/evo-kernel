---
id: ccm-data-dir-gitignored-calibration-metadata
type: lesson
status: candidate
scope: project:ccm
domain: reproducibility
tags: [ccm, gitignore, data, calibration, metadata, fresh-clone]
triggers:
  - "修改 ccm 的 data/*.ccm.json（channel_calibration / 数据集元数据）"
  - "git status 看不到 data 下刚改的文件（失败信号）"
  - "fresh clone 后同一批数据的标定预设/角度结果对不上"
  - "准备把数据集的标定修复提交/复现给另一台机器"
  - "用 perl/sed 批量改 data 下的 JSON 后以为已经落库"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:98dd5861-1cb3-4856-9d6b-85a81856522f
last_verified: 2026-10-18
superseded_by: null
schema_version: 1
related: [fact-suc221-libsuc221-dir-gitignored, commit-reproducible-artifacts-verify-determinism, git-add-a-verify-staged-catches-gitignore-gaps]
---

# ccm 的 `data/` 整体被 gitignore：改数据集 `.ccm.json` 不会进版本库

**主张**：CCM 仓库的 `.gitignore` 第 18 行是 `/data/`，整个 `data/` 目录（含 AFM761 的 `.bin` 与 `.ccm.json`）都不在 git 版本控制里。对数据集元数据的修改——例如把 `channel_calibration` 从 `afm761-2026-10` 改为 `afm761-ddma-2026-04`——只改本机文件，`git status`/`git diff` 看不到，commit 也不会带上；fresh clone 或换机器后同一批数据仍按旧字段/旧预设走。需要持久化的标定修复必须写进受版本控制的代码、文档或 tracked fixture。

**为什么**：`data/` 下是上百 MB 的原始 ADC 文件和采集元数据，仓库用 `/data/` 整体忽略来避免大文件入库；代价是数据修复变成“本机状态”。本次改完数据后 `git status --short` 只显示 `README.md`、`ccm/processing/calibration.py`、`ccm/radar.py`、docs 等，容易误以为数据修复已经随代码落库。

**证据（切片命令 ↔ 结果）**：
- `git check-ignore -v data/afm761_20260429暗室/761/0/761_0.ccm.json data/afm761_20260430楼下行走/761_move.ccm.json` → `.gitignore:18:/data/`（两个路径都被忽略）。
- 同一会话 `git status --short` 在改数据后只列代码/文档，没有 `data/`。
- 数据字段替换：`perl -pi -e 's/"channel_calibration": "afm761-2026-10"/"channel_calibration": "afm761-ddma-2026-04"/' data/afm761_20260429...`；输出确认 `761_neg60.ccm.json:175: "channel_calibration": "afm761-ddma-2026-04"`。这一步只改本机数据。
- `ccm/live.py` 的注释说明该字段是内置通道校准的开关：`仿真是理想通道，不带内置通道校准（channel_calibration 为空）`。

**边界 / 反例**：
- 只验证了 CCM 仓库当前 `.gitignore`（`/data/`）和 2026-04-29/30 两批数据；其他仓库/分支的忽略规则可能不同。
- “fresh clone 会丢”是 gitignore 的直接后果，切片没有实际做 fresh clone 复现；如果数据有独立备份/同步，另说。
- 本条不是“不要改 data/”，而是“改完要知道它不会进 git，持久化要另找载体”。

**失败信号（未来命中即该想起本条）**：
- 改完 `data/*.ccm.json` 后 `git status` 干净得不正常。
- 换机器/重新 clone 后同一批数据的 `channel_calibration` 又变回旧名字。
- 只把数据修复写进脚本/命令历史，没有写进代码或文档。

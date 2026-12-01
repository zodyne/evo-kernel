---
id: brew-disabled-formula-still-lists-version
type: lesson
status: candidate
scope: global
domain: macos-tooling
tags: [homebrew, brew-info, formula, cask, installability, macos]
triggers:
  - "用 brew info 批量核对一批软件在 macOS 上能不能装"
  - "brew 包有 stable 版本号，准备把它计入『可安装』清单"
  - "brew info 的输出里出现 Disabled（失败信号：同一行仍然列着版本号）"
  - "brew install / brew install --cask 失败，但 brew info 明明显示有版本"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b8c8ad00-2f1d-47f7-9c2c-817b2a3f7f47
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
---

# brew info 有版本号不等于可安装：`Disabled` 会和 stable 版本同时出现

**主张**：把 Homebrew 作为 macOS 软件可用性来源时，不能只用「`brew info` 能查到 + 有 stable 版本」判定可安装；必须读同一条输出里的状态词。本会话里 `openrct2` 同时显示 `0.5.6` 和 `Disabled`，只按版本号汇总会把它算进可安装清单。

**为什么**：`brew info` 对存在但被禁用的包（formula 或 cask）仍会打印版本号，`Disabled` 是附加在后面的状态，而不是缺失版本。批量脚本若用 `grep -E 'stable [0-9]'` 之类的版本模式做判据，就会把不可安装的包误报为可选。可用性审计的正确做法是把 `Disabled` 当作硬否定信号单独匹配，并保留原始状态行供人复核。

**证据（会话切片命令 ↔ 结果）**：
- 批量查询：`brew info 0-ad openrct2 openmw devilutionx openttd shattered-pixel-dungeon warzone-2100 mindustry ...`
  输出：`==> openrct2 (OpenRCT2): 0.5.6 Disabled because it does not pass`
- 同一批里 `0-ad (0 A.D.): 0.28.0 Not installed`，说明版本号与安装状态是两列信息，不能混为一个布尔值。

**边界 / 反例**：
- 切片只保留了 `Disabled because it does not pass` 这半句，**禁用原因被截断**；本条只主张「有版本 ≠ 可安装」，不解释 openrct2 具体为何被禁用。
- 本会话没有实际执行 `brew install openrct2`（或 `--cask`），因此没有「安装失败」的第二重证据；否定判据来自 `brew info` 的状态词。
- `Not installed` 是「本机未安装」的本地状态，不是不可用信号；不要把它和 `Disabled` 混为一谈。

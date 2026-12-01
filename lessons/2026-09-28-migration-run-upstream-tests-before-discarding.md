---
id: migration-run-upstream-tests-before-discarding
type: lesson
status: candidate
scope: global
domain: testing
tags: [migration, regression, test-suite, upstream, pruning, viewer]
triggers:
  - "从上游仓库迁入/裁剪代码，准备删掉'只服务旧功能'的测试或断言"
  - "迁移后仓库测试覆盖骤降，但没人确认删掉的测试是否真依赖被删路径（失败信号）"
  - "批量改 import/包名后想确认上游整套测试能否直接对新仓跑"
  - "迁移收尾冒出'旧测试是包袱'的想法，且没跑过就下结论（失败信号）"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b50b7013-806a-4d2c-bcba-f585ac738de5
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
---

# 迁移裁剪代码前先跑上游测试套件：90 个测试里只有 1 个依赖被删路径

## 主张

把上游代码迁入新仓并裁剪功能时，不要凭"这些测试是旧算法/旧回放路径的包袱"直接丢弃。先把上游测试套件整体（或机械改 import 后）对新仓跑一遍，用失败清单决定去留。本会话的对抗复核实测：上游 90 个测试里只有 1 个与已删的回放路径有关；把 11 处 `python.viewer_filtered` 机械改成 `viz.viewer` 后，整套测试即可面向新仓。

## 证据（本会话命令 ↔ 结果）

- 对抗审计结论行：`【最大遗漏】迁移丢弃的上游测试套件不是『旧算法包袱』：90 个测试里只有 1 个与已删的回放路径有关；把 11 处 python.viewer_filtered 机械改成 viz.viewer 后，整套测试对本仓（…`。
- 迁移时确实删了回放路径：`已删除 64 行`（`resolve_labels` + `load_replay`）；CLI 对照确认 `--labels-from` 仅上游还有。
- 迁移后的自检只有自编 sweep（`PASS mode_原始 PASS mode_KEEP PASS mode_KEEP+MARGINAL …`），不能代替上游测试覆盖。

## 边界 / 反例

- 机械改 import 只适用于测试与仓库耦合浅的情况；若测试依赖被删 API，仍需逐条判定迁移还是删除。
- "能跑"不等于"全绿"：复核要数失败清单里有几条是真回归，几条是可删的旧路径用例。

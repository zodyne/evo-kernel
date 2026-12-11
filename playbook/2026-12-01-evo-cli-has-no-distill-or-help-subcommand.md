---
id: evo-cli-has-no-distill-or-help-subcommand
type: fact
status: validated
scope: project:evo-kernel
domain: evo-kernel
tags: [evo-kernel, cli, subcommand, distill, 入口定位]
triggers:
  - "想用 evo distill 手动触发后台蒸馏，或 evo help 看命令列表"
  - "输出一行 [evo] 未知命令: <name>（失败信号：以为该功能没实现）"
  - "要在 evo-kernel 里定位蒸馏/队列/入库的真实入口脚本"
  - "写脚本调用 evo 子命令，不确定这个名字是否存在"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230ee-9afd-7124-86a1-b907184e96b6
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [bash-pipe-exit-code-needs-pipestatus, distill-log-done-line-is-the-completion-ledger]
---

# `evo` 没有 `distill` 也没有 `help` 子命令：蒸馏驱动器在 `ops/bin/` 下

**主张**：`bin/evo` 的子命令表里没有 `distill`，也没有 `help`——`evo distill --help` 与 `evo help` 都只回一行 `[evo] 未知命令: <name>`。后台蒸馏的入口是 shell 驱动器 `ops/bin/evo-distill.sh`（本会话以 `--max 8` 与 `EVO_DISTILL_JOBS=auto` 调用过），evo 侧与之相关的子命令是 `queue`（待蒸馏 TSV），完成台账是 `ops/log/distill.log` 的 `done` 行。

**证据（本会话命令 ↔ 结果）**：
- `~/bin/evo distill --help 2>&1 | head -60; echo "=== rc=$?"` → `[evo] 未知命令: distill === rc=0`。
- `~/bin/evo help 2>&1 | head -40; …` → `[evo] 未知命令: help`。
- `sed -n '1,80p' ops/bin/evo-distill.sh` → 首两行注释 `# evo-distill —— 后台蒸馏驱动器（**pi** 作为 Reflector 执行层）` 与 `# 定位：harness 在前台干活 → session-refs.jsonl 登记 → 本脚本`。
- 同会话 `~/bin/evo queue --min-bytes 50000` 正常返回 TSV（sid + transcript 路径），`evo doctor` / `evo audit` / `evo slice` / `evo reconcile` / `evo catalog` 均可执行——说明未知的只是这两个名字，不是整个 CLI 坏了。

**边界 / 反例**：本会话里那条 `rc=0` 是管道末端 `head` 的退出码，不能用来判断 evo 对未知子命令返回什么（见 `bash-pipe-exit-code-needs-pipestatus`）；想知道真实退出码要读 `${PIPESTATUS[0]}` 或去掉管道。子命令表本身只能从 README 的分区表或 `bin/evo` 的分发处看，`evo help` 不提供。

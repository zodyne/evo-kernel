---
id: tmux-show-options-one-option-per-call
type: lesson
status: candidate
scope: global
domain: tmux
tags: [tmux, show-options, cli, 配置对账]
triggers:
  - "想一条命令查多个 tmux 选项的当前值"
  - "tmux show-options 报 command show-options: too many arguments (need at most 1)（失败信号）"
  - "对账 tmux.conf 里写的值与运行中 server 的实际值"
  - "写脚本批量采集 tmux 选项做配置审计"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:169139e7-0508-40e3-94d6-d2a7f68a6720
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
---

# `tmux show-options` 带参数时一次只能查一个 option，批量查询要 for 循环

## 主张

`tmux show-options -g <option> [<option> ...]` 不接受多个 option 名：一次传多个直接 exit 1，整条查询没有输出；要批量读值就 for 循环逐个调用（不带参数的 `show-options -g` 仍可列出全部）。

## 为什么

`show-options` 的 positional 参数上限是 1 个 option 名（tmux 3.7b 实测），多传一个即报 `too many arguments (need at most 1)` 并丢弃整条命令。想省事拼一行反而拿不到任何值，容易误判「这些选项都没设置」。

## 边界

- 不带任何 option 名（`tmux show-options -g | grep ...`）是合法的全量列举，本会话后面正是这样查 tree/mode 选项。
- 只验证了全局选项（`-g`）的读法；`set-option` 的赋值不受这条限制（会话里 `set-option -g automatic-rename-format ...` 单值正常）。

## 证据（切片命令 ↔ 结果）

- `tmux show-options -g automatic-rename automatic-rename-format allow-rename set-titles set-titles-string status-right 2>&1` → `✗ Exit code 1 command show-options: too many arguments (need at most 1)`。
- 改成 `for o in automatic-rename automatic-rename-format allow-rename set-titles set-titles-string status; do printf '%s = ' "$o"; tmux show-options -g "$o" ...; done` → 正常输出 `automatic-rename = automatic-rename on`、`automatic-rename-format = automatic-rename-format "#{?pane_in_mode,[tmux],#{pane_current_...`。

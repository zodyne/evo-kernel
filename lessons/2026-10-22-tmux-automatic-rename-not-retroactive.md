---
id: tmux-automatic-rename-not-retroactive
type: lesson
status: candidate
scope: global
domain: tmux
tags: [tmux, automatic-rename, rename-window, 存量窗口]
triggers:
  - "改了 automatic-rename-format 但已有窗口名没变（失败信号）"
  - "set-option 后 list-windows 里还是旧名字，等了几秒也没动静"
  - "需要一次性把现有 tmux 窗口按当前目录重命名"
  - "以为 tmux 选项会立刻重算所有窗口名"
  - "写 tmux 命名迁移脚本，处理存量窗口"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:169139e7-0508-40e3-94d6-d2a7f68a6720
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [tmux-window-name-basename-of-pane-path]
---

# 改 `automatic-rename-format` 不会追溯改名，存量窗口要一次性 `rename-window`

## 主张

`set-option -g automatic-rename-format ...` 只改变「下次自动改名时用什么格式」，不会重算已有窗口名；要让当前窗口立刻显示新格式，必须逐窗口执行 `rename-window`（可用 `list-windows -F '#{session_name}:#{window_index}'` + `display-message -p -t <target> '#{b:pane_current_path}'` 的循环一次性刷完）。

## 为什么

自动改名是事件驱动的（新建窗口、目录/命令变化等触发），不是轮询重算；因此刚 set 完等 1 秒，原有窗口仍保留旧名字。会话里 5 个窗口全部停留在 `name=[nvim]`，直到跑完 rename 循环才变成 `pcf_bundle_v2`、`ccm` 等目录名。

## 边界

- 不是「格式没生效」：同一格式下新建会话确实按目录命名（见证据里的 `__nametest`），cd 后也会跟着变，只是不回溯。
- 循环里的 target 用 `session:window_index` 定位；若期间窗口被增删且 `renumber-windows=on`，索引会移动（参见 `tmux-kill-window-index-shifts-under-renumber`），批量操作前最好先确认窗口集合稳定。

## 证据（切片命令 ↔ 结果）

- `tmux set-option -g automatic-rename-format '#{b:pane_current_path}' && sleep 1 && tmux list-windows -a -F '... name=[#{window_name}] ...'` → 仍是 `main:1 name=[nvim] cwd=/Users/zodyne/Dev/pcf_bundle_v2`、`main:2 name=[nvim] ...`。
- `tmux list-windows -a -F '#{session_name}:#{window_index}' | while read -r w; do tmux rename-window -t "$w" "$(tmux display-message -p -t "$w" '#{b:pane_current_path}')"; done` → `name=[pcf_bundle_v2]`、`name=[ccm]` …。
- 对照：`tmux new-session -d -s __nametest -c /Users/zodyne/Dev` → `before cd: name=[Dev]`；cd 到 evo-kernel 后 `name=[evo-kernel]`，说明格式本身有效、只是不追溯。

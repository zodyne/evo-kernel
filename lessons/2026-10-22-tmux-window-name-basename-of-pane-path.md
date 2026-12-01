---
id: tmux-window-name-basename-of-pane-path
type: lesson
status: candidate
scope: global
domain: tmux
tags: [tmux, window-name, automatic-rename, pane_current_path, 多项目]
triggers:
  - "tmux 里开了多个 nvim 窗口，window 名全是 nvim 分不清（失败信号）"
  - "想按工作目录/项目名给 tmux 窗口命名"
  - "ghostty + tmux 多窗口，忘了哪个窗口在哪个项目"
  - "automatic-rename-format 该用 #{pane_current_command} 还是目录 basename"
  - "window name 与 pane_current_path 对不上，看不出窗口属于哪个目录"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:169139e7-0508-40e3-94d6-d2a7f68a6720
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [tmux-automatic-rename-not-retroactive, tmux-conf-syntax-error-aborts-rest-silently]
---

# 多个 nvim 窗口都叫 `nvim`：把 `automatic-rename-format` 换成 `#{b:pane_current_path}`

## 主张

tmux 默认的 `automatic-rename-format` 是 `#{?pane_in_mode,[tmux],#{pane_current_command}}`，窗口按「当前运行的命令」命名，所以一屏 nvim 窗口全叫 `nvim`；把格式设成 `#{b:pane_current_path}` 后，窗口名变成工作目录的 basename（如 `pcf_bundle_v2` / `ccm` / `evo-kernel`），可以按项目区分窗口。

## 为什么

默认格式的信息维度是「跑什么进程」，对同名进程（多个 nvim）没有区分度；`#{b:...}` 取 basename，`pane_current_path` 是该 pane 的工作目录，正好对应「这个窗口在哪个项目」。会话里该改法在运行中的 server 上生效（配合存量窗口的一次性 rename）。

## 边界

- 不追溯存量窗口：set 完已有窗口仍叫 `nvim`，要另跑 rename 循环，见 `tmux-automatic-rename-not-retroactive`。
- 只验证了本机 tmux 3.7b + macOS；窗口名依赖 `automatic-rename` 为 on（会话里查到 `automatic-rename on`）。
- 目录 basename 会重名（两个 `src` / 两个同名仓库）时仍可能分不清，需要更长的格式（如保留父目录）。
- 同名窗口的 `1:` 前缀等 choose-tree 展示细节不在本条结论内（会话未验证配置层能否去掉）。

## 证据（切片命令 ↔ 结果）

- `for o in ...; do tmux show-options -g "$o"; done` → `automatic-rename = automatic-rename on`、`automatic-rename-format = automatic-rename-format "#{?pane_in_mode,[tmux],#{pane_current_command}}"`。
- `tmux list-windows -a -F '#{session_name}:#{window_index}  name=[#{window_name}]  cmd=#{pane_current_command}  cwd=#{pane_current_path}'` → `main:1 name=[nvim] cmd=nvim cwd=/Users/zodyne/Dev/pcf_bundle_v2`、`main:2 name=[nvim] cmd=nvim cwd=/Users/zodyne/Dev/ccm`（名字相同、cwd 不同）。
- `tmux set-option -g automatic-rename-format '#{b:pane_current_path}'` + rename 循环后 → `name=[pcf_bundle_v2]`、`name=[ccm]`；`tmux new-session -d -s __nametest -c /Users/zodyne/Dev` → `name=[Dev]`，cd 到 evo-kernel 后 `name=[evo-kernel]`。

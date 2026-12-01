---
id: tmux-key-binding-test-needs-pty-client
type: lesson
status: candidate
scope: global
domain: tmux
tags: [tmux, pty, 键位测试, root-table, vim-tmux-navigator]
triggers:
  - "测试 tmux bind -n / root table 键位时 send-keys 没反应"
  - "隔离 tmux server 里查绑定得到 0 条，误判没注册（失败信号）"
  - "macOS 想用 script(1) 造 PTY 跑 tmux 客户端，报 tcgetattr/ioctl"
  - "验证 vim-tmux-navigator 这类跨 nvim/tmux 的窗格切换键"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [nvim-render-verify-via-tmux-capture-pane, nvchad-mappings-override-lazy-keys-after-schedule]
---

# 隔离 tmux server 上验证无前缀键位：查绑定要 -T root，按键要真实客户端 pty

## 主张

在隔离 server（`tmux -L <name>`）上验证 `bind -n`（root table）键位时，两个容易踩的点：①查绑定必须指定正确的 key table——切片里用错 flags 时绑定数报 0（误判「没注册」），正确写法（`-T root`）才列出 `bind-key -T root C-h ...` 等条目；②验证按键行为需要真实客户端按键，光在 server 内发命令/看选项不足。macOS 的 `script(1)` 起 pty 不可用（`script: tcgetattr/ioctl: Operation not supported on socket`），改用 python 的 `pty` 模块起真实客户端即可——切片据此完成 nvim/shell 两个 pane 上的 C-h/C-l 实测（`已连接客户端: /dev/ttys013`；`在 nvim 里真实敲 C-l 后 = 2 (期望 2)`）。

## 为什么

tmux 的 `-n` 绑定挂在 root table，由客户端按键经 key table 分发；隔离 server 里没有客户端时，这类绑定不会被完整地「跑」一遍。绑定检查也要对表：root table 的条目不会出现在默认/`-g` 查询里。

## 边界

- 切片里几轮 pty 导航测试的期望/结果互有出入（有「修复前停…」的标注），本条只覆盖测试方法学；tmux 侧导航最终是否修好，以会话内提交为准，不要用本条当结论。
- `script(1)` 失败是本机 macOS 实测（非 TTY 的 socket 上 ioctl 不支持）；不代表所有平台。
- python pty harness 的完整脚本只在 scratchpad，未进仓库。

## 证据（切片命令 ↔ 结果）

- `script -q /tmp/navpty.out tmux attach ...` → `script: tcgetattr/ioctl: Operation not supported on socket`
- 早期绑定检查（用错 flags）→ 变体 `绑定注册=0`；改用 `-T root` 后 → `root table 里的绑定（正确 flag: -T root）`，列出 `bind-key -T root C-h select-pane -L` 等
- `python3 .../tmux_pty_test.py` → `已连接客户端: /dev/ttys013`，两 pane 布局与活动 pane 断言
- `python3 .../tmux_pty_nvim.py` → `在 nvim 里真实敲 C-l 后 = 2 (期望 2)`；`在右侧 shell 再敲 …`

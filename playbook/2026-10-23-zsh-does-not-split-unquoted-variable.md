---
id: zsh-does-not-split-unquoted-variable
type: bullet
status: validated
scope: global
domain: shell
tags: [zsh, 变量拆分, timeout, shell]
triggers:
  - "zsh 里把多个编译参数存进变量再展开，命令报 unknown option"
  - "从 bash 脚本移植到 zsh 后参数被当成一个整体"
  - "要在 macOS 上给命令加超时（zsh 没有 timeout）"
  - "变量展开后参数个数不对"
created: 2026-10-23
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-23-01-28-11-335-aedp
last_verified: 2026-10-23
superseded_by: null
schema_version: 1
related: [macos-no-timeout-command]
---

# zsh 不拆分未加引号的变量：INC="-I a -I b"; cc $INC 会被当成一个参数，需要拆分就用 bash -c 或数组

macOS 上没有 timeout 命令(zsh: command not found: timeout)，不要在命令前加 timeout；用 Bash 工具自带的 timeout 参数。zsh 也不拆分未加引号的变量(INC="-I a -I b"; cc $INC 会被当成一个参数)，需要拆分时用 bash -c 或数组。

---
id: zsh-log-builtin-shadows-usr-bin-log
type: lesson
status: candidate
scope: global
domain: macos-diagnostics
tags: [zsh, builtin, log, unified-logging, macos, absolute-path]
triggers:
  - "在 zsh 里跑 `log show --last ... --predicate ...` 报 `(eval):log:1: too many arguments` / `zsh:log:1: too many arguments`（失败信号）"
  - "log show 的参数看着完全合法，却像没被解析一样直接报参数过多"
  - "`log show ... 2>/dev/null` 静默返回空，让人以为这段时间没有相关日志（失败信号）"
  - "同样的 log show 参数换成 `/usr/bin/log` 就能返回日志"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4d95abb5-1349-4da4-be12-31808ce7a06e
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [macos-log-show-large-window-timeout, zshrc-alias-missing-in-noninteractive-bash]
---

# zsh 内建 `log` 会顶掉 `/usr/bin/log show`：统一日志检索要写绝对路径

**主张**：在 zsh 里裸调 `log show ...` 命中的是 zsh 的同名内建 `log`（登录/登出事件记录），不是 `/usr/bin/log`；内建不接受这些选项，直接报 `log:1: too many arguments`。要检索统一日志就用绝对路径 **`/usr/bin/log show ...`**。

**为什么**：命令名解析里 shell 内建优先于 PATH 里的可执行文件，而 `log` 恰好是 zsh 内建之一。同一套合法参数在 zsh 下根本没送到日志工具，报错也长得不像「日志系统的问题」，容易误判成参数写错或 predicate 语法错。（写入时本机复核：`zsh -c 'type log'` → `log is a shell builtin`。）

**证据（会话 4d95abb5 命令 ↔ 结果）**：
- 失败（裸 `log`，参数合法）：`log show --last 2h --info --style compact --predicate 'eventMessage CONTAINS "en5"' 2>&1 | tail -25` → `=== log show sanity (with --info) ===` 之后是 `(eval):log:1: too many arguments`。
- 静默版更危险：更早一次 `log show --last 1d --style compact --predicate 'eventMessage CONTAINS "en5"' 2>/dev/null | grep -iE "dhcp|address|link|inet" | tail -40` → 零输出（错误被 `2>/dev/null` 吞掉，看起来像「这一天没有相关日志」）。
- 成功（绝对路径）：`/usr/bin/log show --last 2d --info --style compact --predicate 'eventMessage CONTAINS "10.221"' 2>&1 | tail -20` → 正常返回带时间戳的系统日志（`2026-10-14 06:04:14.972 Df kernel[0:4c0df6] ...`）；`/usr/bin/log show --last 2d --info --style compact --predicate 'eventMessage CONTAINS "en5" AND (...)'` 同样返回（`so_gencnt: 2247398 t_state: SYN_SENT process: Python:28486 ...`）。

**边界 / 反例**：
- 只在 zsh（本机默认 shell）下成立；bash 下没有这个内建。跨 shell 的脚本或工具要以 `command log` 或 `/usr/bin/log` 写死。
- 与 related 的「`log show --last 3d` 超时」是两个独立坑：本条是**立刻**报参数错 / 零输出，那条是**跑满超时**零输出；遇到「log show 拿不到东西」先看有没有 `too many arguments` 这句。
- `2>/dev/null` 会把「内建把命令顶掉」这种错误静默成空结果——查日志时别先屏蔽 stderr。

**失败信号（未来命中即该想起本条）**：`log show` 几秒内就返回 `too many arguments`；或 `log show ... 2>/dev/null` 恒为空、而同参数换绝对路径有输出。

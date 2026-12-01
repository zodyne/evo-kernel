---
id: macos-no-bin-true-use-usr-bin-true
type: fact
status: validated
scope: global
domain: macos
tags: [macos, true, shell, test-fixture, path]
triggers:
  - "在 macOS 上写脚本/测试夹具，用 /bin/true 当空操作命令或假执行器"
  - "ls -l /bin/true 报 No such file or directory（失败信号）"
  - "夹具调用 /bin/true 的用例失败但看不出原因（退出码 127）"
  - "需要跨平台的无操作命令，拿不准该写 /bin/true、/usr/bin/true 还是 true"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b1aa-8483-73b1-bdd8-c2cc6d20a4c5
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [macos-no-timeout-command, macos-no-python-command-use-python3]
---

# 本机 macOS 上没有 /bin/true：夹具写死它会在启动处就失败

**主张**：本机 macOS（2026-09-18 实测）**没有 `/bin/true`**，只有 `/usr/bin/true`。脚本或测试夹具把 `/bin/true` 写死（常见的「拿它当空操作/假执行器」用法）不会得到「什么都不做、返回 0」，而是在启动该路径时就失败；排查时容易误读成被测逻辑没通过。可移植写法是直接用 `true`（bash 内建、不需要路径）或 `/usr/bin/true`。

**证据（命令 ↔ 结果）**：
- `ls -l /bin/true /usr/bin/true` → `ls: /bin/true: No such file or directory`；`-rwxr-xr-x  1 root  wheel  84128 Jul 23 00:01 /usr/bin/true`。
- 同一会话的沙箱自愈复现：确认（并使用）`/usr/bin/true` 后返回 `rc=0`；此后 smoke 的锁自愈用例 `✓ L: 锁路径被非目录占用时自愈`（此前该组为 `✗ L: 锁路径非目录 ...`）。

**边界**：本条只断言本机这个 macOS 版本与目录布局；跨版本/跨机器引用前先 `ls -l /bin/true /usr/bin/true` 复核。PATH 里有 `/usr/bin` 时 `true` 会命中内建或 `/usr/bin/true`，是更稳的写法。

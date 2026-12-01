---
id: codex-daemon-standalone-current-symlink-trap
type: lesson
status: candidate
scope: global
domain: codex-cli
tags: [codex, app-server, daemon, standalone, symlink, startup-failure]
triggers:
  - "codex TUI 起不来，错误里出现 daemon executable not found at ...（失败信号）"
  - "codex app-server daemon version/start 报 failed to connect to ~/.codex/app-server-control/app-server-control.sock"
  - "检查 ~/.codex/packages/standalone/current：它是坏目录/失效软链，而不是指向 releases/<version> 的符号链接（失败信号）"
  - "codex 自更新（daemon update）没能把 current 换成新 release，怀疑 rename 撞上已存在目录 EISDIR"
  - "要手工修复 ~/.codex/packages/standalone/current（挪开坏目录 + 重建软链）后验证 daemon 能起"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:43ab4588-4cb1-41ac-a718-a8eda90ba2fa
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [config-symlink-reference-scan-before-delete]
---

# codex 的 managed daemon 经 `~/.codex/packages/standalone/current` 解析：current 变成坏目录时 daemon 找不到可执行文件，且自更新不会自愈

## 主张

codex CLI 的 `app-server daemon` 可执行文件是从 `~/.codex/packages/standalone/current` 解析的。当 `current` 不是一个指向
`releases/<version>` 的符号链接、而是一个坏目录（残留/半途更新产物）时，daemon 报 `daemon executable not found at ...`，
`codex app-server daemon version/start` 连不上 `~/.codex/app-server-control/app-server-control.sock`，TUI 起不来。
修复是**手工**把 `current` 挪开再重建软链：`mv current current.orphan-<date>` + `ln -s releases/<version> current`，
然后 `codex app-server daemon start` 验证，状态返回 `{"status":"started","backend":"pid",...}`，TUI 恢复正常。

## 为什么

`current` 这一层是 release 切换点；坏目录不会被 codex 自己的更新步骤覆盖掉——本会话的 rename 探针显示：
把符号链接 rename 到**已存在的目录**会 `EISDIR` 失败（rename 到不存在的目标才 OK）。所以坏目录会一直留在原位，
每次解析都失败，看起来像"daemon 装丢了/没装"，实际只是切换点坏了。

## 证据（本会话切片，命令 ↔ 结果）

- 诊断：`codex app-server daemon version` → `Error: failed to connect to /Users/zodyne/.codex/app-server-control/app-server-contro...`。
- 二进制 strings 上下文里出现 `daemon executable not found at` 与 `migration / ...` 字样；`~/.codex/packages` 下只有 `standalone/`，会话对 `standalone/current` 做了 stat。
- rename 探针（python ctypes）：`a) rename symlink -> NONEXISTENT : OK`；`b) rename symlink -> EMPTY DIR : FAIL errno=21 (EISDIR)`；
  `c) rename symlink -> NON...`（解读：以 rename 换 `current` 的路径覆盖不了已存在的目录）。
- 修复：`mv standalone.broken-20261012 standalone` → `已还原 standalone 目录名`；
  `mv current current.orphan-temp-20261012` → `坏目录已挪开 -> current.orphan-temp-20261012`；
  `ln -s releases/0.142.5-aarch64-apple-darwin current` → `已建符号链接: current -> releases/0.142.5-aarch64-apple-darwin`。
- 修复后：`codex app-server daemon start` → `{"status":"started","backend":"pid","pid":30381,"managedCodexPath":"/...`。
- 收尾：TUI 渲染出 `>_ OpenAI Codex (v0.160.1)`，`daemon executable not found` 消失（末条 assistant 结论，与 pty 冒烟测试一致）。

## 边界 / 反例

- 切片没有证据说明坏目录 `current` 是**怎么**产生的（哪次更新/中断），不要归因。
- 该 standalone release 是 `0.142.5`，而 CLI 版本是 `0.160.1`；修复软链后会话还跑过
  `codex app-server daemon update --from-cli -y`（结果未落进切片）。**更新不是已验证的必要步骤**，别把它写进修复配方。
- 只有一台机器/一次会话的观测；`current` 坏成「失效软链」而非「目录」时行为未验证。

## 失败信号（未来命中即该想起本条）

- TUI 启动报 `daemon executable not found at ...`，或 daemon 子命令报 control socket 连不上；
- `ls -la ~/.codex/packages/standalone/current` 不是 `-> releases/<version>` 的软链（是目录或悬空链接）。

---
id: lsof-multi-port-comma-unknown-service
type: playbook
status: validated
scope: global
domain: shell
tags: [macos, lsof, ports, kill, comma-list]
triggers:
  - "想用一条 lsof 命令列出/杀掉多个端口上的监听进程"
  - "lsof -i :41790,:41798 报 unknown service :41798（失败信号）"
  - "清理测试用临时端口（同一测试用了多个端口）"
  - "xargs kill 之前要拿到多个端口上的 PID"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:670ab1b1-9a36-45aa-bbbc-fa9fc5e6ec42
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [brew-services-start-not-equal-port-listening]
---

# macOS lsof 不支持 `-i :port1,:port2` 逗号端口列表

**主张**：macOS 自带 lsof 4.91 不把逗号当多端口分隔符：`lsof -ti :41790,:41798` 整串被当成一个 `-i` 规格，报
`lsof: unknown service :41798 in: -i :41790,:41798`。改用逐端口循环实测有效：
`for p in 41790 41798; do lsof -ti tcp:$p | xargs kill 2>/dev/null; done`。

**为什么**：清理测试用临时端口时想一条命令列出/杀掉多个端口上的监听进程，逗号写法在 Linux/其他工具里常见；在 macOS lsof 上它失败时，同一行里前面的 `pkill` 可能已经执行，容易误以为清理干净了。

**边界**：lsof 4.91（macOS 自带）。未测 `lsof -i :a -i :b`（重复 -i）是否可行——本会话验证过的可用写法是逐端口循环。

**证据（本会话命令 ↔ 结果）**：
- `lsof -ti :41790,:41798 | xargs kill 2>/dev/null` → `lsof: unknown service :41798 in: -i :41790,:41798`。
- `for p in 41790 41798; do lsof -ti tcp:$p | xargs kill 2>/dev/null; done; sleep 1; lsof -ti tcp:41790 || echo port-free` → `port-free`。

---
id: launchd-service-log-path-from-plist
type: fact
status: validated
scope: global
domain: launchd
tags: [launchd, 日志路径, plist, StandardOutPath, claude-router]
triggers:
  - "launchd 托管的本地服务（claude-router 等）出问题，要在程序目录里找日志"
  - "ls <服务目录>/*.log 和 <服务目录>/logs 都为空（失败信号）"
  - "要定位 claude-router 的日志文件在哪"
  - "想知道 plist 里 StandardOutPath / StandardErrorPath 指向哪里"
  - "排查 launchd 服务重启/报错前的输出，先要找落盘日志"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ed92-a988-7008-b4b7-89b92e8982f6
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [launchd-silent-output-disk-only, launchd-service-rebootstrap-after-dir-move, launchd-log-utc-timezone-trigger-check]
---

# launchd 服务的日志落在 plist 指定的路径（本机 claude-router 在 ~/Library/Logs），不在程序目录

## 主张

launchd 托管服务的日志落点由 plist 的 `StandardOutPath` / `StandardErrorPath` 决定，程序目录里通常没有日志：先读 `~/Library/LaunchAgents/<label>.plist`（或直接看 `~/Library/Logs/`），不要在服务的工作目录里找 `*.log`。

## 证据（session 01a0ed92，本机 macOS）

- `ls -la ~/.claude/claude-router/*.log ~/.claude/claude-router/logs` → 无输出（程序目录里没有任何 .log / logs 目录）。
- `cat ~/.claude/claude-router/com.zodyne.claude-router.plist` → 读到 launchd 配置；`ls ~/Library/LaunchAgents` 里有 `com.zodyne.claude-router.plist`。
- `ls -la ~/Library/Logs/claude-router.log` → 存在，4,997,390 字节（2026-09-29 22:31），后续所有 502 统计都取自它。
- 同机另一个 launchd 服务 sing-box 的 plist 里 `StandardOutPath = /Users/zodyne/.sing-box/log/sing-box.out.log`，同样是 plist 指定落点。
- 服务本身确实由 launchd 拉起：`ps -p 84611 -o pid,ppid,etime,command` → `PPID 1`、已运行 4 天；`lsof -nP -iTCP:41777 -sTCP:LISTEN` → node 在监听 41777。

## 边界

- 具体路径是机器/服务特定的；可迁移的是方法：先读 plist 的 StandardOutPath/StandardErrorPath，再去那个路径读日志。
- 若服务把日志交给 syslog/os_log 或自行写文件（plist 无 StandardOutPath），则回到服务自己的日志配置。

---
id: ssh-forward-listener-not-tunnel-health
type: lesson
status: candidate
scope: global
domain: networking
tags: [ssh, port-forward, tunnel, listen, curl, diagnosis]
triggers:
  - "ssh -L 本地端口在 LISTEN，但 curl 一直 000/超时"
  - "GitLab 或内网服务经 SSH 隧道访问，时好时坏"
  - "要判断隧道挂了还是服务挂了"
  - "隧道自动重连脚本要不要重启"
  - "lsof 看到本地监听就准备宣布隧道已恢复"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
---

# SSH 本地转发端口在 LISTEN 不等于隧道可用：用端到端 HTTP 000/超时判断

## 主张

`lsof` 看到 `localhost:<port> (LISTEN)` 只证明本地有一个 ssh 进程占着端口，不证明 SSH 上游还活着。本会话里端口在监听的同时，`curl` 端到端请求返回 `HTTP 000` 并耗时 25 秒，随后出现 `Connection timed out during banner exchange`——这是上游半死/断链，不是本地服务没起。判断隧道健康要用端到端请求，不要只看端口。

## 为什么

`ssh -N -L` 的本地监听 socket 由 ssh 进程创建，进程没退出、端口就还在；但底层 TCP 连接可能已经断了，ssh 还没检测到（或正在重连）。此时连接会被接受然后挂起，curl 等到超时才返回 000。只有真正发一个 HTTP 请求并看状态码/耗时，才能区分“隧道通”“隧道半死”“上游服务挂”。

## 证据（会话切片命令 ↔ 结果）

- 端口在监听：
  `ssh 80796 zodyne 3u IPv4 ... TCP localhost:55211 (LISTEN)`。
- 同一时刻端到端失败：
  `GitLab 登录页 HTTP 000 25.003994`（秒）。
- 后续更明确的 SSH 层错误：
  `GitLab 登录页 HTTP 000 0.000216s`，`Connection timed out during banner exchange`，`Connection to UNKNOWN port 65535 timed out`。
- 会话末条 assistant 的结论：
  `隧道又断了，上游（腾讯 VPS → Tailscale → .91）时好时坏，自动重连会在恢复后接通，不用再重启。`

## 边界 / 反例

- `HTTP 000` 也可能是本地服务没起、代理拦截或 URL/端口写错；先用 `--noproxy '*'`、检查 ssh 进程和本地端口，再做端到端请求。
- 上游抖动时不要每次失败都杀进程重启；本会话的重连循环在上游恢复后会自动接通，频繁重启只会增加断线窗口。
- 如果 ssh 进程已经僵死、重连循环也不恢复，才需要清理旧的 master/隧道进程再重连。
- LISTEN 只能作为“本地转发规则已建立”的必要条件，不能作为“隧道可用”的充分条件。

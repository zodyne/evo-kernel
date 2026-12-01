---
id: ssh-proxycommand-nc-socks-to-unreachable-net
type: lesson
status: candidate
scope: global
domain: networking
tags: [ssh, proxycommand, socks, nc, 跳板, tailscale]
triggers:
  - "直连目标机的 tailnet 100.x / 内网地址报 Operation timed out，但目标其实活着（失败信号）"
  - "本机有 SOCKS 代理（localhost:1080）却没有到目标网段的路由，想借代理出口做 SSH 跳板"
  - "给 ssh 配走 socks5 的 ProxyCommand，不确定 nc -X 5 -x 的正确写法"
  - "先要一条比 ssh 更快的判据，确认「经代理能到目标端口」"
  - "macOS 自带 nc 是否支持 SOCKS（-X/-x），不想再多装工具"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3ce6c19e-95ee-464a-a74f-e64b07b58eb1
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [privoxy-share-mac-vpn-to-lan]
---

# 到目标网段没有路由时，用 ProxyCommand + nc 借 SOCKS 出口连 SSH

**主张**：本机直连目标地址超时、但本机另有一条到 VPS 的 SOCKS 通道时，可以 `ssh -o ProxyCommand='nc -X 5 -x localhost:1080 %h %p' ...`，让与目标的 TCP 连接从 VPS 侧发起。先用 `nc -X 5 -x <proxy> -z -v <host> <port>` 做 TCP 层验证，再上 ssh。

**为什么**：`ProxyCommand` 把「与目标的 TCP 连接」外包给本地命令；`nc` 的 `-X 5 -x host:port` 就是「经 SOCKS5 代理拨号」。本机到目标网段没有路由时 SSH 自己发不出包（`Operation timed out`），而代理出口从它所在的网络发起连接，路由是通的。macOS 自带 `/usr/bin/nc`（本会话 `which -a nc` 只列出它）支持 `-X/-x`，不用装额外工具。

**证据（session 3ce6c19e，命令 ↔ 结果）**
- 直连：`nc -v -z -G 6 <ip> 22` → `nc: connectx to <ip> port 22 (tcp) failed: Operation timed out`。
- 经代理：`nc -X 5 -x localhost:1080 -z -v -G 12 <ip> 22` → `Connection to <ip> port 22 [tcp/ssh] succeeded!`。
- 能力确认：`which -a nc` → `/usr/bin/nc`；`/usr/bin/nc -h` 列有 `-X proxy_version` 与 `-x proxy_address[:port]`。
- 接线：`ssh -o ProxyCommand='nc -X 5 -x localhost:1080 %h %p' -i ~/.ssh/vm_remote_key -o IdentitiesOnly=yes ...` → `JUMP_HOP_OK`；随后 `ssh -o BatchMode=yes ... vm-tunnel 'echo ...'` → `INTERNET_PATH_OK DESKTOP-37097I7`，scp 同样走通。

**边界/反例**
- 这只解决「路由不到」，不解决认证：本会话另配了专用 key（`-i ~/.ssh/vm_remote_key -o IdentitiesOnly=yes`）与 known_hosts。
- 代理只能到它自己网络里可达的地址；目标若对代理出口也不可达，`nc -z` 就会失败，别再往 ssh 层猜。

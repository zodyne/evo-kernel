---
id: singbox-dial-timeout-vs-current-probe
type: lesson
status: candidate
scope: global
domain: networking
tags: [sing-box, 代理, dial-timeout, 探活, 时间窗]
triggers:
  - "sing-box / 代理日志出现连接 i/o timeout，想判断节点是否已挂"
  - "nc/curl 当前探测节点成功，准备据此排除节点拨号超时（失败信号）"
  - "排查 502 时要把网关日志与 sing-box err 日志按时间窗对齐"
  - "shadowsocks 出口节点出现间歇性拨号超时"
  - "用一次 TCP 探活的结果否定历史超时日志（失败信号）"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ed92-a988-7008-b4b7-89b92e8982f6
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [undici-connect-timeout-10s-vs-funnel-handshake, pi-ts-net-gateway-http-proxy-sing-box]
---

# sing-box 的 dial i/o timeout 是时点事件：当前 nc/curl 能通不能否定它

## 主张

sing-box err 日志里的 `dial ... i/o timeout` 与「现在 nc 到同一节点端口通」可以同时为真，二者不矛盾；拿一次当前探活成功去排除节点拨号问题，会漏掉时点性故障。排查经代理链路导致的 502 时，要按时间窗对齐 sing-box err 日志与网关 502 的时间戳、看超时的分钟级分布，而不是用单次探活下结论。

## 证据（2026-09-29 22:3x，session 01a0ed92）

- `rg "2026-09-29.*<ip>.*i/o timeout" ~/.sing-box/log/sing-box.err.log` → 当日晚间 22:38、22:39 等分钟桶各有 2–3 条；err 日志尾部还有 `+0800 2026-09-29 22:25:06 ERROR [1479770684 5.0s] conne...` 这类 ERROR。
- 随后 `nc -z -G 4 <ip> 443` → `Connection to <ip> port 443 [tcp/https] succeeded! TCP 443 OK`。
- 同一时刻经代理 curl：anthropic `http=401 total=1.513s`、google `http=204 total=0.310s`，说明代理链路当前可用。
- 该 IP 是 sing-box `config.json` 里两个 outbound 之一的目标（shadowsocks `tag=ss2022`；另一个 `tag=direct-out`）。

## 为什么

拨号超时是「那一分钟」的事件：探活成功只证明探测时刻链路可用，不能回填历史窗口。反向同理——只看日志里超时条数、不看当前探活，也无法判断节点是持续挂还是间歇抖动。两个证据必须按时间戳对齐后一起读。

## 边界

- 本切片没有把 sing-box 超时与具体 502 逐条对齐的产出，所以本条只主张「时点故障与当前探活不矛盾、要按时间窗对齐」，不主张该节点就是本次 502 的根因。
- 若 nc 与 sing-box 走的不是同一路径/出口（如 TUN、不同 outbound），探活结论还要再打折扣。

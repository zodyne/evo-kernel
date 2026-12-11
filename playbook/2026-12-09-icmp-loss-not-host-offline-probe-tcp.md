---
id: icmp-loss-not-host-offline-probe-tcp
type: lesson
status: validated
scope: global
domain: macos-networking
tags: [icmp, ping, nc, port-probe, host-liveness, rdp, banner]
triggers:
  - "ping 100% 丢包就准备判定内网主机离线/关机"
  - "ICMP 全丢，但要确认某台主机还活着、还想确认它是 Windows 还是 Linux"
  - "nc -z 探到端口有应答、同一地址 ping 却全丢（失败信号：拿 ICMP 当在线判据）"
  - "手上只有 IP 和密码/凭证，要判对端操作系统再决定用 RDP 还是 ssh"
  - "同一 IP 的端口从开着变成关闭，要判断机器是不是被换掉了"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f92-f502-71b6-8c5b-bca3f2bd6d9e
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [macos-lan-live-host-discovery-ping-sweep-arp, lan-port-probe-explicit-list-not-full-range, macos-nc-connect-timeout-g-needed, ssh-port-flaky-ping-ok-retry-not-pivot]
---

# ICMP 100% 丢包不等于主机离线：用 TCP 端口探测 + 协议首包判活和判身份

**主张**：`ping` 全丢只说明「对端不回 ICMP」，不能推出主机不在线。判活要用 `nc -z -G <秒> -w <秒> <ip> <port>` 探具体 TCP 端口；要判身份就发一个协议首包看有没有规范应答（本会话对 `<host>` 发 RDP TPKT 连接请求 `\x03\x00\x00\x13\x0e\xe0...`，回来 `0300 0013 0ed0 0000 1234 0002 1f08 0002`，即对端是关着 ICMP 的 Windows）。

**为什么**：ICMP 是最容易被主机防火墙/安全策略丢掉的协议，而它在同一台机器上常常与 TCP 服务的可达性不一致。只看 ping 会把「活着但不回 ICMP」的机器判成离线，进而跳过它、或错误地去改本机网络配置。反过来，`nc -z` 能返回就证明三层到四层都通，比 ping 更接近「我要用这个服务」的实际条件。

**证据**（session 01a23f92 切片，命令 ↔ 结果）：
- `cd /tmp && ping -c 2 -W 1000 <host>` → `Request timeout for icmp_seq 0` … `2 packets transmitted, 0 packets received, 100.0% packet loss`。
- 同一地址探端口：`nc -z -G 3 -w 3 <host> 3389`（端口列表循环内）探测到 3389 有应答；随后的 RDP 首包探测 `printf '\x03\x00\x00\x13\x0e\xe0\x00\x00\x00\x00\x00\x01\x00\x08\x00\x03\…' | nc … <host> 3389` → 十六进制回应 `00000000: 0300 0013 0ed0 0000 1234 0002 1f08 0002`——典型的 X.224/RDP 连接确认，主机活着且是 Windows。
- 作为对照，同一次循环里 `.44` 是 `22 open` / `3389 closed`（SSH 主机），说明端口探测能把两台机器区分开。
- 之后同一地址 `nc -z -G 3 -w 3 <host> 3389` → `3389 已关闭`，即端口状态变化本身就是一个可观测信号（这台 Windows 已经不在该地址上）。

**边界 / 反例**：
- 端口探测只能证明「该端口当时可达」；`nc -z` 通了不等于服务可用（应用层仍可能 403/500）。
- 黑洞式 DROP 的目标上 `nc` 必须给 `-G`，否则连接阶段可能挂到工具超时（见 related `macos-nc-connect-timeout-g-needed`）。
- `nc -z` 的 closed 与 timeout 在部分实现里都是非 0 退出/相同文案，别把「没应答」当成「端口确定关闭」；必要时抓 banner 或看耗时区分 RST 与丢包。
- 手写协议首包（TPKT 之类）只适合已确认端口开着、且你清楚该协议握手格式的场合；否则用 `nc` 抓 banner 更快。

**失败信号（未来命中即该想起本条）**：
- 报告里写「ping 不通，所以主机离线/已关机」，而同一地址从没探过 TCP 端口。
- 探到 3389/445 有应答却仍按「Linux 主机、走 ssh」推进。
- 同一 IP 的端口矩阵一会儿开一会儿全关，却没考虑地址背后换了机器。

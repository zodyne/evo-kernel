---
id: device-unreachable-diagnose-route-before-network-mutation
type: lesson
status: candidate
scope: global
domain: device-debugging
tags: [embedded, network, macos, route, traceroute, unreachable, non-invasive-diagnosis]
triggers:
  - "Mac 突然无法 ssh/ping 嵌入式板，准备重配网卡或加路由"
  - "设备地址 ping 100% 丢包，但不知道包从 Wi-Fi 还是有线口发出（失败信号）"
  - "板子可能断电/断网，想区分本机路由错误、网段不匹配和对端离线"
  - "网络诊断脚本要留下证据，却准备先修改系统网络配置"
  - "长时间轮询 ping 没结果，想知道是否仍值得继续等"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [macos-dual-nic-intranet-subnet-needs-per-service-route, macos-onlink-intranet-needs-secondary-ip-not-route]
---

# 设备失联时先记录出口路由和路径，再决定是否改网络配置

## 主张

嵌入式设备突然失联时，先用 `ifconfig`/接口地址、`route -n get <目标>` 和短次数 `traceroute` 固定本机网络事实，再用有限时长的 `ping`/SSH 判断对端是否有响应；不要在没有拓扑证据时擅自加地址、改默认路由或切换服务顺序。只有确认目标是有线 L2 直连或位于有线网关后面，才分别考虑次地址或附加路由（见 related）。

## 证据（会话切片中的命令 ↔ 结果）

- `ifconfig en5` 显示有线口地址在一个 192.168.A.0/24 网段，而目标板在另一个 192.168.B.0/24 网段；`route -n get <板地址>` 显示 gateway 是 Wi-Fi 网关（192.168.C.1）、interface `en0`，即目标流量没有从有线口发出。（具体地址已脱敏，A、B、C 为三个互不相同的网段。）
- `traceroute -n -m 3 -w 1 -q 1 <板地址>` 显示第一跳后全部超时；短 ping 为 100% 丢包，SSH 返回 `Operation timed out`。
- 限时 30 分钟的连通性轮询最终报告 `board still unreachable` 并以 code 1 退出；会话末结论是 Mac 当前没有能到达该板的路径，而不是继续修改系统网络来强行追测。

## 边界

- `route` 指向 Wi-Fi 只证明当前出口选择，不足以证明目标一定在线、一定直连或一定应加某条路由；拓扑仍需由接口、ARP、网关和现场连接确认。
- 若设备在有线口同一二层，次地址可能是正确的临时修复；若目标在有线网关后面，才考虑服务附加路由。两者不能凭“ping 不通”盲选。
- 长轮询应有明确超时和退出码；超时后的结论是“本时段不可达”，不是永久证明设备损坏。

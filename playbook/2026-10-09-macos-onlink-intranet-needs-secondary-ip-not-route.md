---
id: macos-onlink-intranet-needs-secondary-ip-not-route
type: lesson
status: validated
scope: global
domain: macos-network
tags: [macos, ifconfig, alias, secondary-ip, dual-nic, on-link, intranet, osascript, routing]
triggers:
  - "Mac 同时连 Wi-Fi 与有线，目标内网机器 ping 不通，route -n get <目标> 显示走 en0/Wi-Fi 而不是有线口（失败信号）"
  - "有线口只拿到自己 DHCP 网段的地址，目标子网与它不同，但目标其实直连在同一根网线上"
  - "要给有线口加一个目标网段的次地址（ifconfig alias）做临时直连，且非交互 shell 里 sudo 需要密码"
  - "目标子网该用附加路由（网关在后面）还是次地址（同 L2 直连），拿不准"
  - "加完次地址后验证：arp -an 是否在同一网口解出目标网段主机（失败信号：一直不出现或全是 incomplete）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11e2b-c17a-73b1-b2ab-cda34080668a
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [macos-dual-nic-intranet-subnet-needs-per-service-route]
---

# 目标子网直连在有线口的 L2 上时，要加的是同网段次地址，不是给默认路由加附加路由

## 主张

Mac 同时连 Wi-Fi（默认路由）和有线口（只有自己 DHCP 网段的地址）时，「目标内网机器 ping 不通、`route -n get <目标>` 落到 Wi-Fi 网关/en0」有两种拓扑，修法不同：

- **目标子网直连在有线口的 L2 上**（同一条线上、不经过任何网关）→ 给有线口加一个**目标网段的次地址**：`ifconfig <有线口> alias <目标网段内地址> netmask <掩码>`，内核随即把该网段视为 on-link，包从有线口直发，ARP 解出目标即可 ping/ssh 通。本会话实测的正是这一支。
- **目标子网挂在线网关后面**（经网关转发才可达）→ 用 `networksetup -setadditionalroutes` 给有线服务加附加路由（见 related 条）。

判定硬证据：加完次地址后 `arp -an` 里**目标网段的大量主机在同一有线口上解析出 MAC**，说明是 L2 直连；若加完仍不出现、而目标确实在有线网关后面，再上附加路由。

## 为什么

有线口通常只根据 DHCP 租约给自己网段建立直连路由；默认路由按服务顺序走 Wi-Fi。目标网段既不在有线口的直连路由里，又不是默认路由能到的（Wi-Fi 网关不转发到那个内网），包就从错误的接口发出、100% 丢包。次地址把「目标网段」纳入有线口的直连范围，不需要网关参与；代价只是本机多挂一个地址，Wi-Fi 配置与默认路由完全不动。

## 证据（本会话命令 ↔ 结果）

- 修前：`route -n get <内网目标>` → gateway = Wi-Fi 默认网关、interface en0；`ping <内网目标>` → 3 包 0 收；用户给的另一个同网段地址也 timeout。
- 提权检查：`sudo -n /sbin/ifconfig <有线口>` → `sudo needs password`（`sudoers.d` 为空），非交互 sudo 不可用。
- 修：`osascript -e 'do shell script "/sbin/ifconfig <有线口> alias <目标网段内地址> netmask <ip>" with administrator privileges …'` → exit=0（借 macOS 图形授权框代跑 root 命令）。
- 修后：`ifconfig <有线口>` → 除原 DHCP 地址外多出 `<目标网段内地址>`；`arp -an` → 目标网段多台主机在 <有线口> 上解析出完整 MAC（on-link 硬证据）；随后 `ping` 与 `ssh root@<内网目标>` 均通。

## 边界 / 反例

- 次地址是临时状态：拔网线/重启即丢（本会话终稿原话），要持久化需另配（网络服务配置或开机脚本），别把它当永久修复交付。
- 加完次地址后目标仍不出现、且目标必须经有线路由器转发 → 这是「网关后面」的拓扑，应改用附加路由；两种修法不要叠着上。
- 目标网段与有线口原网段冲突（重叠地址）时不适用。
- 提权方式是环境相关的：`sudo -n` 可用的环境直接 sudo，不可用时才用 osascript；图形授权框需要登录会话。

## 失败信号（未来命中即该想起本条）

- 看到 `route -n get <目标>` 走 Wi-Fi 就条件反射套附加路由，却没先确认目标是不是跟有线口同 L2。
- 把目标网段的地址加到「Wi-Fi 服务」上而不是有线口，或加了地址但没验证 `arp -an` 的归属接口。
- 换个新内网段又从零重跑一遍 ping、traceroute、查对端，漏掉「先给有线口补一个同网段地址试试」这一分钟能验的路。

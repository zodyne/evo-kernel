---
id: ip-takeover-check-address-free-before-assign
type: lesson
status: validated
scope: global
domain: macos-networking
tags: [static-ip, ip-conflict, arp, nc, ping, precheck, lan]
triggers:
  - "要把一台内网机器的 IP 固定成某个地址（如 .44 改成 .201），准备直接改配置"
  - "目标地址 ping 不通就认定它空闲（失败信号：没探端口、没看 ARP 就接管地址）"
  - "改完 IP 出现间歇断连、ssh 连到别的机器、或 host key 变了"
  - "脚本里要写改 IP 前的冲突预检，但远端没有 arping"
  - "要给出『这个地址目前归属哪台机器』的证据（ARP MAC / 端口指纹）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f92-f502-71b6-8c5b-bca3f2bd6d9e
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [icmp-loss-not-host-offline-probe-tcp, macos-lan-live-host-discovery-ping-sweep-arp, lan-port-probe-explicit-list-not-full-range]
---

# 接管一个静态 IP 前，先证明该地址当前空闲：ping + TCP 端口 + ARP MAC 三重预检

**主张**：把某台机器的地址固定成 `X` 之前，必须先对 `X` 本身做预检——不必只 ping（ICMP 常被丢），要补 `nc -z -G` 探常见端口，并用 `arp -an` 读该地址当前的 MAC。只要 `X` 有端口应答或 ARP 里挂着别的 MAC，就说明地址被别的机器占着，此时改配置等于制造 IP 冲突；等到端口全关、ARP 记录消失或 MAC 变了再接管。

**为什么**：`ping` 失败有太多种解释（主机不在、防火墙丢 ICMP、地址确实空闲），单靠它无法区分「空闲」和「活着但不回 ICMP」。而占用证据是双向的：TCP 端口应答证明有主机在服务，ARP 里的 MAC 证明这个地址最近被哪块网卡应答过。两者都空才谈得上「可以接管」；接管前的预检成本是一条命令，接管后再发现冲突要回滚、还会污染对端主机的 known_hosts。

**证据**（session 01a23f92 切片，命令 ↔ 结果）：
- 扫段找活口：`for i in $(seq 195 215); do (ping -c1 -W 400 <subnet>.$i >/dev/null 2>&1 && echo "<subnet>.$i alive") & done; wait` → `<alive-1> alive` / `<alive-2>` / `<alive-3>` / `<alive-4>`。
- 同段落 ARP：`arp -an | rg '<subnet>\.(19[5-9]|20[0-9]|21[0-5])'` → 同时出现 `? (<arp-no-mac>) at (incomplete) …` 与带 MAC 的条目（`? (<arp-has-mac>) at 80:ca:52:9f:4d:bc …`），即「有 MAC」与「incomplete」要分开看。
- `<target>` 当时被占：`nc -z -G 3 -w 3 <target> 3389` 有应答，RDP 首包探测回来 `0300 0013 0ed0 …`（一台 Windows）。
- 占用解除后才接管：`echo "--- <target> 现在 ---"; nc -z -G 3 -w 3 <target> 3389` → `3389 已关闭`、`22 不通`，ARP 显示 `? (<target>) at 20:88:10:75:e:7a on en5`；此后改 IP 的脚本才真正生效，`ip -4 -br a` 读到 `enp0s31f6 UP <target>/24`、DNS OK。
- 目标机自身 MAC 事前已知：`=== MAC === 48:4d:7e:b9:9a:d1`（改 IP 前从该机读出），可作为「接管后 ARP 应答的是不是我那台」的对照。

**边界 / 反例**：
- 本会话的脚本回滚（`=== rolled back 2026-12-04T13:48:07 ===`）与 `.201` 被占用之间的因果关系**未被切片证明**；本条只主张「接管前要预检」，不主张「回滚就是因为冲突」。
- 远端没有 `arping`（本会话安装脚本输出 `已安装到 /root (无 arping)`），所以冲突预检要能用 `arp -an` / `ip neigh` / `ping` + `nc` 拼出来，别把 `arping` 写成硬依赖。
- ARP 条目会过期，也会被其它流量刷新；预检要与改配置紧邻执行，隔几分钟的 ARP 表不算证据。
- 地址空闲 ≠ 可以随便接管：还要确认路由器/DHCP 池没有把这个地址分配出去（本会话未验证这一层）。

**失败信号（未来命中即该想起本条）**：
- 改 IP 脚本里只有「验证新地址 ping 得通」，没有「改之前确认新地址没人用」。
- 接管后出现 host key 变化、session 时通时断、或两个 MAC 轮流向同一地址应答。
- 预检命令只有 `ping`，且把 `100% packet loss` 直接读成「地址空闲」。

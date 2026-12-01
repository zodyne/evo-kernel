---
id: macos-lan-live-host-discovery-ping-sweep-arp
type: lesson
status: candidate
scope: global
domain: macos-network
tags: [macos, ping-sweep, arp, lan, host-discovery, no-nmap, nc, ssh-banner]
triggers:
  - "macOS 上没装 nmap/masscan，要找出某个内网 /24 段里有哪些主机在线"
  - "逐个 ping 再解析 ping 输出太慢或后台并发的结果收不齐，需要一份机器可读的在线主机清单"
  - "arp -an 里既有 (incomplete) 又有 MAC 条目，分不清哪些是真在线（失败信号：把 incomplete 当在线计数）"
  - "拿到在线 IP 清单后，想快速确认哪些机器开 22 并读 SSH banner 确认设备类型"
  - "要给后续端口扫描 / SSH 排查准备目标列表，不想现场装扫描器"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11e2b-c17a-73b1-b2ab-cda34080668a
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [macos-dual-nic-intranet-subnet-needs-per-service-route, lan-port-probe-explicit-list-not-full-range]
---

# macOS 无 nmap 时：并发 ping 扫段 + `arp -an` 收割，才是可靠的内网在线主机清单

## 主张

在 macOS（无 nmap/masscan）上枚举某个 /24 段的在线主机，不要解析 ping 的逐行输出，而是「用并发 ping 把 ARP 表打满，再读 ARP 表」：

```bash
for i in $(seq 1 254); do ping -c1 -t1 -q <网段>.$i >/dev/null 2>&1 & done; wait
arp -an | rg '<网段>\.' | rg -v incomplete | sort -t. -k4 -n
```

能解析出 MAC 的条目（`on <接口> ... [ethernet]`）就是在线主机；`at (incomplete)` 是没扫到的。之后把 IP 列表直接喂给 `nc -G1 -w1 <ip> 22` 一把抓 SSH banner，一次调用就能把「谁在线、谁是 SSH 设备」都拿到。

## 为什么

ping 的 stdout 混着统计、超时行、以及并发执行的乱序，解析不可靠；而 ping 扫段的真正作用是**触发 ARP 解析**，无论 ping 是否成功，只要目标在线，内核的 ARP 表就留下可解析的条目。ARP 表本身就是机器可读的「最近可达主机」快照，配合 `rg -v incomplete` 过滤，比任何 ping 输出解析都稳。

## 证据（本会话命令 ↔ 结果）

- 扫段：`for i in $(seq 1 254); do ping -c1 -t1 -q <网段>.$i >/dev/null 2>&1 & done; wait` → `arp -an` 同段出现大量条目，其中同一批里既有 incomplete（如网关地址）也有完整 MAC。
- 收割：`arp -an | rg '<网段>\.' | rg -v incomplete | sort -t. -k4 -n` → 输出一份按末位排序的在线主机列表与计数。
- 复用：把该列表逐个 `nc -G1 -w1 <ip> 22` → 多台返回如 `SSH-2.0-OpenSSH_8.8` / `SSH-2.0-OpenSSH_8.3` / `SSH-2.0-OpenSSH_8.9p1`，设备类型一眼可辨。

## 边界 / 反例

- 前提是目标网段对本机 **L2 可达**（本机在该段上有地址）：先解决「怎么获得同段地址」（见 related 条），再扫。
- `ping -t1` 在 macOS 是超时秒数（不是 Linux 的 TTL），换平台要改。
- ARP 条目会过期/被其它流量刷新：扫完 `wait` 后立刻读；不要把隔了很久的 ARP 表当当前快照。
- 完整 MAC 只说明「最近有过 ARP 交互」，不等于端口开放；端口是否开放要另测（related 的端口探测条）。
- 显式端口列表的探法见 related 条；本条只负责「先拿到在线主机清单」。

## 失败信号（未来命中即该想起本条）

- 用 `ping -c1` 的一行行输出里数 "bytes from" 来数在线主机，漏掉后台并发的乱序/丢失。
- 看到 `arp -an` 里一堆 `(incomplete)` 就以为网段里没主机，直接放弃。
- 打算先 `brew install nmap` 或写 65535 端口暴扫来找主机，而不是先做一次几十秒的 ping 扫段。

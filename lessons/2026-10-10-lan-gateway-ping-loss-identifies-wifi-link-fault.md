---
id: lan-gateway-ping-loss-identifies-wifi-link-fault
type: lesson
status: candidate
scope: global
domain: network-diagnosis
tags: [wifi, lan, gateway, ping, packet-loss, latency, macos, link-quality]
triggers:
  - "全网/整机网速变慢，第一反应是代理、路由器或运营商问题"
  - "ping 局域网网关出现丢包，或延迟远高于个位数 ms（失败信号：无线链路存疑）"
  - "下载测速时并发 ping 网关，丢包/延迟明显恶化"
  - "WAN 侧所有目标都慢，要区分瓶颈在无线链路还是上游"
  - "准备换 DNS/节点/代理『提速』，但从没测过本机到网关的链路质量"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3ae-2f3a-72e4-8fd1-055d2c1968e6
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [proxy-slowness-check-direct-baseline, device-unreachable-diagnose-route-before-network-mutation]
---

注入对账：切片显示 injected/agentic-picked 均为 (无)，无条目需要裁决。

# 局域网网关丢包/高延迟先查无线链路，别先怪代理或上游

## 主张

WAN 侧测速普遍慢时，先测**本机 → 局域网网关**的 ping：出现丢包（本会话下载中实测 8.0%）或延迟到几十~上百 ms（本会话末结论栏为 87–133 ms）就说明无线/本地链路已经坏了。此时所有 WAN 目标都会慢，代理、DNS、节点都是无关变量。

## 为什么

网关在本地，正常应是个位数 ms、0 丢包；它的延迟/丢包不受 WAN 影响，能干净地把「本地链路」从「上游」里分离出来。本会话直连 CDN 只有 ~160 KB/s，且绕开 sing-box 的直连也一样慢；网关侧 8% 丢包与高延迟才是能解释全部现象的瓶颈。

## 证据（会话切片中的命令 ↔ 结果）

- `ping -c 10 -i 0.3 -t 5 <局域网网关>`：切片尾部样本 `time=17.889 ms`（正常应 <5ms）。
- 下载压力对照（下载中并发 ping 网关，25 包）：`25 packets transmitted, 23 packets received, 8.0% packet loss`。
- 末条 assistant 实测表：ping 局域网网关 **87–133 ms**，结论「不是 sing-box 慢，是这张 WiFi 坏了」；同期 sing-box CPU 0.1%、RSS ~35 MB。

## 边界

- 网关 ping 正常（低延迟、0 丢包）不能排除上游/运营商问题，只能排除本地这一段。
- 高延迟/丢包也可能来自 AP 负载、信道干扰、省电模式或其他设备抢占空口；先确认不是本机网卡/驱动或热点本身的限制。
- 单次 `ping` 的 tail 样本（本会话先看到 17.889 ms）不足以定量，要做带丢包统计的多包/并发测试。

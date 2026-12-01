---
id: public-dns-probe-timeout-not-dns-fault
type: lesson
status: candidate
scope: global
domain: network-diagnosis
tags: [dns, dig, resolver, timeout, macos, diagnosis]
triggers:
  - "本机网页/curl 变慢或失败，怀疑 DNS，准备改 DNS 配置"
  - "dig 显式指定公共 DNS 全部超时/无响应（失败信号）"
  - "公共 DNS 探测失败，但同期 curl 域名仍然返回 HTTP 200"
  - "想把 DNS 服务器从自动改成某个公共 DNS 来『修好解析』"
  - "排查解析问题时只跑了 dig @<公共 DNS>，没测系统实际 resolver"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3ae-2f3a-72e4-8fd1-055d2c1968e6
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [ts-net-funnel-alidns-nxdomain-resolver-split, lan-gateway-ping-loss-identifies-wifi-link-fault]
---

注入对账：切片显示 injected/agentic-picked 均为 (无)，无条目需要裁决。

# 显式 @公共 DNS 探测超时 ≠ 本机 DNS 故障

## 主张

当 `dig @<公共 DNS>` 探测全部超时，但同期 `curl` 域名仍返回 HTTP 200、CDN 下载也有吞吐时，不要把结论写成「DNS 坏了」；这是出站到公共 DNS 的路径被限制/丢包，系统实际 resolver 仍在工作。DNS 是否故障应以系统 resolver（`dig` 不带 `@`、`dscacheutil -q host`）或直接域名访问验证。

## 为什么

`dig @server` 测试的是「本机到那台 DNS 的直连路径」，不是「本机正常解析路径」。受限/劣化的网络里，UDP/53 到公网 DNS 可以整片被丢，而操作系统用的 resolver（路由器/DHCP 下发地址）不受影响；把前者当 DNS 健康指标会误导去改 DNS 配置。

## 证据（会话切片中的命令 ↔ 结果）

- 显式对各 DNS 服务器计时（AliDNS / 114DNS / Google DNS / 两个内网地址）：`real=timeout`；随后「正确计时」重测仍是 `3.05s -> 无响应`（全部超时）。
- 同一时段 `curl` 直连 baidu：`http_code=200`；标注为「完全不经过 sing-box」的直连 CDN 仍有吞吐（12s 采样 `55892 B/s`、20s 稳态 `160056 B/s`）——域名解析在这条路径上是成功的。

## 边界

- 反过来也成立：`dig` 能解析不等于应用能解析（应用可能走代理解析或缓存 resolver，见 related）。
- 若 curl 走 HTTP 代理，解析可能发生在远端出口；本会话用标注「完全不经过 sing-box」的直连 CDN 场景降低这一歧义。
- 「curl 能用」只说明存在可用解析路径，不说明系统 resolver 健康；要定位到底是哪条路径，需 `scutil --dns` / `dscacheutil -q host` 或 `dig` 默认服务器实测。

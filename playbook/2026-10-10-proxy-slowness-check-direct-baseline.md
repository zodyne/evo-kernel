---
id: proxy-slowness-check-direct-baseline
type: playbook
status: validated
scope: global
domain: network-diagnosis
tags: [sing-box, proxy, throughput, baseline, curl, macos, diagnosis]
triggers:
  - "怀疑 sing-box/代理软件拖慢网速，准备改配置、换节点或卸载"
  - "测速只在『经过代理』这一条路径上做过，没有直连基线（失败信号：单侧数据就归因代理）"
  - "代理进程在跑，想确认它自身 CPU/内存开销是不是瓶颈"
  - "curl 测速的 TTFB 忽大忽小，拿不准是代理、DNS 还是链路抖动"
  - "要下『XX 导致网速慢』的结论，手上却没有绕过它的对照数据"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3ae-2f3a-72e4-8fd1-055d2c1968e6
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [lan-gateway-ping-loss-identifies-wifi-link-fault, device-unreachable-diagnose-route-before-network-mutation]
---

注入对账：切片显示 injected/agentic-picked 均为 (无)，无条目需要裁决。

# 判代理是否拖慢网速：先量代理开销，再和绕过它的直连基线对照

## 主张

怀疑 sing-box 这类代理拖慢网速时，别只看经过代理的测速：同时量（a）代理进程自身开销（CPU/RSS），（b）同一目标、同一时段**绕开代理的直连吞吐**。若直连基线同样慢、代理 CPU/内存又接近空载，就不能把慢归因给代理——瓶颈在链路/DNS/上游，改代理配置只会白折腾。

## 为什么

代理路径的测速结果混杂了代理开销、节点质量、远端出口和本地链路四个变量；没有直连基线就没有对照组，任何归因都不可判定。代理自身开销是唯一可以直接测的变量：CPU 0.1%、RSS 35 MB 量级时，它不可能是吞吐瓶颈。

## 证据（会话切片中的命令 ↔ 结果）

- `ps -o pid,pcpu,pmem,rss,etime,command -p <sing-box pid>`：`%CPU 0.1`、`%MEM 0.1`、`RSS 35488`（约 35 MB），进程已运行 2 天+，自身开销可忽略。
- 直连国内 CDN（不走 sing-box）20s 稳态采样：`160056 B/s`（ttfb 0.30s）；12s 采样为 `55892 B/s`——直连同样慢。
- 固定 8s 窗口、直连/代理交替 A/B 的脚本（写入 `/tmp/sb_ab.sh` 并成功执行）给出逐轮对照，而不是单次测量。
- 末条 assistant 结论：「sing-box 自身开销可忽略（CPU 0.1%、内存 35 MB），而且完全绕过 sing-box 的直连也一样慢甚至更慢」「不是 sing-box 慢，是这张 WiFi 坏了」。

## 边界

- 直连快而代理慢，才说明代理路径（节点/DNS/规则/TUN 回环）有问题；直连也慢要找链路（见 related）。
- 进程 CPU/内存低只排除代理自身的计算开销，不排除它的 DNS 解析或远端出口问题。
- 比较必须同目标、同时段；不同 CDN/不同时段的数字不可比（本会话单次短采样与 20s 稳态就差约 3 倍）。

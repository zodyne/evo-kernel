---
id: dig-fake-ip-blocks-domain-direct-rule
type: lesson
status: validated
scope: global
domain: macos-networking
tags: [dns, fake-ip, tun, sing-box, shadowrocket, tailscale, ttft, dig]
triggers:
  - "给 sing-box/代理加了『域名 → direct』直连规则，目标仍然慢（失败信号：规则 check 通过但 TTFB 不降）"
  - "dig 返回 198.18.x 这类假地址，而 dscacheutil / 系统解析返回真实内网 IP"
  - "要判断某个域名是否被 TUN fake-ip 劫持，而不是被 DNS 配错"
  - "大 prompt / 大请求 TTFB 达到十几秒，怀疑链路却在域名解析层"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23981-5ef5-7415-9012-b9bca40d73e5
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [ts-net-funnel-alidns-nxdomain-resolver-split, office-lan-mac-gateway-nginx-dnsmasq-resolver, proxy-slowness-check-direct-baseline]
---

# TUN fake-ip 下，代理的「域名 → direct」规则绕不开劫持：先看解析结果是 198.18.x 还是真实 IP

## 主张

当 TUN 型代理开启 fake-ip（`scutil --dns` 的 nameserver 为 `<fake-ip-dns>`、解析结果落在 `<fake-ip-range>/15`）时，给 sing-box 之类再加 `domain_suffix: [".ts.net"] → direct-out` **不解决问题**：direct 出站拿到的仍是 fake-ip，包还是进了 TUN。判据是解析结果本身，不是路由规则；对照组要**强制解析到真实 LAN IP 且不经过任何代理**。

## 为什么

域名规则只能决定「这条连接用哪个出站」，决定不了「这个域名被解析成什么地址」。fake-ip 把域名换成一个隧道内的占位地址（本次为 `<fake-ip>`），任何按域名选 direct 的逻辑都会把连接发往这个占位地址，于是仍然被 TUN 接管。只有让解析返回真实地址（本次 `<lan-host>`）才能真正走到 LAN 路径。

## 证据（本会话命令 ↔ 结果）

- 两个解析器给出不同答案：
  - `dscacheutil -q host -a name nanoradar.tail7a2064.ts.net` → `ip_address: <lan-host>`
  - `dig +short nanoradar.tail7a2064.ts.net` → `<fake-ip>`
  - `scutil --dns` → `nameserver[0] : <fake-ip-dns>`、`if_index : 22 (utun6)`
- 已把 `.ts.net` 插进 sing-box 路由（`inserted .ts.net → direct-out`，`sing-box check: OK`），并用**新起的临时实例**（`<loopback>:18080`，`route rules unchanged`）实测：`ctx30k: ttft=5.994214s`、`ctx120k: ttft=16.347754s`——直连规则没有带来数量级改善。
- 同一台机器、同一时段，强制解析到 LAN IP 且不经过任何代理：`ctx30k: ttft=0.439127s`、`ctx120k: ttft=0.836203s`。
- 作为旁证，走 Shadowrocket(1082) 的同一请求：`ctx30k: ttft=11.205054s`、`ctx120k: ttft=17.802692s`；而裸 `curl` 到网关本身 `ttfb=0.015118s`。

## 边界 / 反例

- fake-ip 段可配置，不要只认 `<fake-ip-range>/15`；判据是「解析结果与实际服务地址不符」+「`scutil --dns` 指向 utun」。
- 本条只说明域名叫 direct 不够；若代理支持 `resolve`/`domain_resolver` 指定真实解析器、或直接写 IP 出站，可能绕开该问题——本次未验证这两种改法。
- 本次最终没有保留 sing-box 路由改动（已恢复为字节级一致的备份）；结论只覆盖「为什么该改动没效果」，不代表该改动在其他 fake-ip 配置下也无用。

## 失败信号（未来命中即该想起本条）

- 加完直连/分流规则后测速没变，却继续在规则语法和 `sing-box check` 上找原因。
- 用 `dig` 的结果判断「DNS 正常」，没和 `dscacheutil` / 实际连接目标 IP 对账。
- 看到 `198.18.x` 仍把它当成真实上游地址写进结论。

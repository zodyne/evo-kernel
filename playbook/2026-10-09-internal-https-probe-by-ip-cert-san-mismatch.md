---
id: internal-https-probe-by-ip-cert-san-mismatch
type: lesson
status: validated
scope: global
domain: macos-network
tags: [curl, tls, certificate, san, internal-https, proxy, remote-ip]
triggers:
  - "curl 按 IP 访问内网 HTTPS 报 (60) SSL: no alternative certificate subject name matches target ipv4 address"
  - "想探测内网网关/设备的 443 接口是否活着，被证书校验挡下"
  - "犹豫用 -k/--insecure 跳过校验，还是改用一个与证书匹配的域名（失败信号：-k 后无法再确认主机身份）"
  - "手上有一个解析到该 IP 的内网域名，想验证它就是证书上的那个名字"
  - "内网设备证书 SAN 只有域名没有 IP，探测脚本该怎么写才不被证书挡住"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11e2b-c17a-73b1-b2ab-cda34080668a
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [office-lan-mac-gateway-nginx-dnsmasq-resolver, rdp-3389-cert-cn-identifies-host]
---

# 内网 HTTPS 服务按 IP 探测会死在证书 SAN 校验：改用证书里已有的域名，并用 `%{remote_ip}` 自证

## 主张

探测内网设备上的 HTTPS 服务时，直接 `curl https://<IP>/...` 会报 `curl: (60) SSL: no alternative certificate subject name matches target ipv4 address '<IP>'`——服务其实是活的，死的是证书 SAN 校验（证书签的是域名，不是 IP）。不要就此下「服务不可用」，也不要习惯性 `-k` 丢掉主机身份；改用一个 SAN 里有、且解析到同一 IP 的域名：

```bash
curl -sS -m 6 --noproxy '*' -o /dev/null -w "http=%{http_code} ip=%{remote_ip}\n" https://<证书内域名>/...
```

得到形如 `http=401 ip=<刚才那个IP>` 的输出，说明 TLS+HTTP 都通了，且 `%{remote_ip}` 证明该域名解析到的就是目标 IP，不是另一台机器。

## 为什么

HTTPS 客户端校验的是「URL 里的主机名 ∈ 证书 SAN」，URL 用 IP 时 SAN 里通常没有 IP 条目，握手前就被拒。对证书里已有的域名发请求则校验通过，能拿到真实 HTTP 状态码；`-w '%{remote_ip}'` 把实际连接的 IP 打出来，恰好补回「我用域名验的到底是不是这台机器」这一环。

## 证据（本会话命令 ↔ 结果）

- 按 IP：`curl -sS -m 5 -i https://<内网网关IP>/v1/models` → `curl: (60) SSL: no alternative certificate subject name matches target ipv4 address '<内网网关IP>'`。
- 换域名：`curl -sS -m 6 --noproxy '*' -o /dev/null -w "via-tsname http=%{http_code} ip=%{remote_ip}\n" https://<证书内域名>/...` → `via-tsname http=401 ip=<内网网关IP>` —— TLS 通过、HTTP 401 到达服务，且确认是同一 IP。

## 边界 / 反例

- 环境里若有本机代理/sing-box，探测私网地址要带 `--noproxy '*'`，否则请求可能被代理换出口，结果不可归因。
- 找不到 SAN 匹配的域名、又只需连通性判断时，可以用 `-k`，但要在结论里标注「未验证书身份」。
- `%{remote_ip}` 相同只证明网络端点是同一台，不证明证书/服务就是你想要的（证书可能被复用或服务是反向代理）。
- SAN 校验失败与「端口没开/服务没起」的报错不同（后者是 connection refused/timeout），不要混为一类。

## 失败信号（未来命中即该想起本条）

- 看到 `curl: (60) no alternative certificate subject name` 就写「HTTPS 服务挂了」或改用 HTTP 端口绕过。
- 直接 `-k` 一把梭，之后再也说不清探测的到底是不是目标主机。
- 用域名探测成功却漏查 `%{remote_ip}`，把一个同名但指向别处的服务当成了目标。

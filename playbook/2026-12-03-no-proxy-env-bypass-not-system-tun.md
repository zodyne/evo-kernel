---
id: no-proxy-env-bypass-not-system-tun
type: lesson
status: validated
scope: global
domain: macos-networking
tags: [no_proxy, http_proxy, tun, vpn, shadowrocket, scutil, pi, safari]
triggers:
  - "给 shell 的 proxy-on 补了 NO_PROXY、CLI 立刻变快，就据此宣布整机代理问题已修好"
  - "curl/pi 已绕过代理，Safari / App Store 等 GUI 应用仍超时或 TLS 握手被重置（失败信号）"
  - "同一站点在 CLI 与浏览器里表现相反，要判断它走的是 env 代理、系统代理还是 TUN/VPN"
  - "macOS 上想确认系统级代理/隧道到底是谁在接管流量"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23981-5ef5-7415-9012-b9bca40d73e5
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [proxy-no-proxy-gap-enumerate-all-consumers, pi-ts-net-gateway-http-proxy-sing-box, office-lan-mac-gateway-nginx-dnsmasq-resolver]
---

# NO_PROXY 只修读环境变量的那条路径；CLI 变快不代表系统级 TUN/VPN 也已绕开

## 主张

`NO_PROXY` 只对**主动读取 `HTTP(S)_PROXY` 环境变量**的进程生效（curl、pi、Node 等）。GUI 应用（Safari、App Store）走的是 macOS 系统代理和 TUN/VPN 隧道，是完全独立的另一条通道——**不能从 CLI 延迟下降推断整机网络已修好**。判定要用 `scutil --proxy` / `scutil --nc list`，而不是再跑一次 curl。

## 为什么

两条通道的判据与开关完全不同：env 代理在应用发起请求时由库自行查表；系统代理由 `scutil --proxy` 描述、由各 app 自己决定是否遵守；TUN/VPN 则在 IP 层就把包劫走，连 `NO_PROXY` / `--noproxy` 都没有机会参与。本次就是先修好了前者（CLI 从 ~2.9s 降到 ~0.7s），但浏览器侧依然故障，继续调 env 只会空转。

## 证据（本会话命令 ↔ 结果）

- 现场：`env | rg -i proxy` → `HTTPS_PROXY=http://<loopback>:1080 HTTP_PROXY=http://<loopback>:1080`；`~/.zshrc` 的 `proxy-on()` 在 148 行。
- 同一句 `pi -p --no-session -ne -nc -ns -np -a "只输出两个字：收到"` 的 A/B：
  - A 继承 shell 代理 → `收到 real 2.97` / `收到 real 2.77`
  - B 加 `NO_PROXY="nanoradar.tail7a2064.ts.net,.ts.net,localhost,<loopback>,::1"` → `收到 real 0.65` / `收到 real 0.71`
- 把 NO_PROXY 写进 `.zshrc` 的 `proxy-on()` 后：`zshrc syntax OK`、`new shell NO_PROXY=nanoradar.tail7a2064.ts.net,.ts.net,<loopback>,localhost,::1`，再 `zsh -ic 'pi -p …'` → `收到 real 0.81`——CLI 侧确认修复。
- 同一时段大 payload 对照：120k prompt `直连 ttft=0.764230s` vs `走代理 ttft=17.889389s`；29k prompt 走代理 `ttft=8.196738s`（`upload=1.729786s`）。
- 但系统侧仍在故障：`scutil --proxy` 的 `ExceptionsList` 含 `<fake-ip-range>/15`；`scutil --nc list` 显示 Shadowrocket VPN `(Connected)`；TUN 路径 `curl --noproxy '*' https://www.google.com/generate_204` → `http=000 ip=<fake-ip-gw> tls=0.000000s`，而 `https://www.apple.com` → `http=200`。
- 收尾才动系统通道：`scutil --nc stop Shadowrocket` → 状态变为 `* (Disconnected)`；末条 assistant 结论仍是 `Safari 访问外网 ❌ 不正常`、`App Store ✅ 正常`。

## 边界 / 反例

- 本条不主张「NO_PROXY 没用」：CLI 的 4 倍差距是实测的，该补还得补；错的是拿它当整机修复的判据。
- 反过来也成立：系统代理/TUN 正常时，CLI 仍可能因 env 代理绕路而慢——两边要分别验。
- `scutil --nc stop` 只停当前 VPN 配置，不等于卸载/禁用其开机自启；本次未验证重启后是否恢复。

## 失败信号（未来命中即该想起本条）

- 「CLI 已经不走代理了/已经变快了」被写成「代理问题已解决」，随后浏览器或 App 仍报错。
- 用 `curl --noproxy '*'` 或 `NO_PROXY` 的结果去解释 Safari / App Store 的行为。
- 排查系统级流量时只看了 `env`，没看 `scutil --proxy` 与 `scutil --nc list`。

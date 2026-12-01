---
id: proxy-port-listening-not-egress-verify-target-endpoint
type: lesson
status: validated
scope: global
domain: networking
tags: [proxy, sing-box, httpProxy, port-probe, egress, diagnosis]
triggers:
  - "本机有多个代理端口（7897 / 1080 …），要挑一个填进 pi / 工具的 httpProxy"
  - "nc -z 或 lsof 显示代理端口在监听，就准备认定该端口可用（失败信号）"
  - "经代理 curl 目标端点返回 000 或仍是 403，但代理进程明明在跑"
  - "改了 httpProxy 之后目标行为没变，怀疑请求其实没走代理"
  - "sing-box / Clash 有多个 inbound 端口，不确定哪个真能出站"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23073-c743-748f-9deb-3eda0e00de12
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [privoxy-share-mac-vpn-to-lan, pi-ts-net-gateway-http-proxy-sing-box]
---

# 主张

**代理端口在监听 ≠ 该端口的流量真出得去**：选 `httpProxy` 端口时不能凭 `nc -z` / `lsof` 判断，必须用 `curl -x http://localhost:<port>` 打**真实目标端点**并同时看**出口 IP**——实测 7897 监听（`nc -z` 通过）但经它请求 `google.com` 返回 `000`、`auth.openai.com/oauth/token` 仍是 403 且出口 IP 未变；1080 才给出 405/401。

# 为什么

- 端口在监听只证明有进程 bind 了这个 socket，不证明它背后有可用出站链路（节点未连上 / 规则走了直连 / inbound 与 outbound 配错都会这样）。
- 出口 IP 不变是"流量没走节点"的直接证据：本地 ISP IP（`<isp-egress-ip> CN Changsha`）出现在"经代理"的探测结果里，说明这条链路等于直连。
- `000` 是连接层失败，`403` 是目标侧的拒绝；两者都不能证明代理可用，只有目标端点给出正常语义的状态码（405/401/200）才算通。
- 多端口候选时这个差别直接决定后面所有配置：本会话把 `httpProxy` 指向 1080，而不是先探测到的 7897。

# 证据（会话切片命令 ↔ 结果）

- 端口探测：`nc -z -w 1 localhost <port>` → `listening: 7897`、`listening: 1080`（两个都在监听，无法区分）。
- 进程归属：`lsof -nP -iTCP:1080 -sTCP:LISTEN` → `sing-box 856 ... TCP ... (LISTEN)`。
- 经 7897：`curl -x http://localhost:7897` 打 `google.com` → `000`；`auth.openai.com/oauth/token` → `403`；`proxy egress: <isp-egress-ip> CN`（与直连同一个出口 IP）。
- 经 1080：`auth.openai.com/oauth/token -> 405`、`api.openai.com/v1/models -> 401`、`chatgpt.com/backend-api -> 401`。

# 边界 / 反例

- 405/401 也依赖目标端点本身可用；探测最好同时打一个"必然有响应"的端点（如 `/v1/models`）与一个业务端点，避免把目标站自身故障误判成代理问题。
- 出口 IP 相同的合法情形存在（代理就是本机直连出口、或目标走国内直连规则），此时判据要落在目标端点状态码上，而不是只看 IP 差异。
- 用 `nc -z -w` 在 macOS 上探不响应的端口可能长时间不返回（需 `-G`），探测本身要加超时；`timeout` 在 macOS 上不存在。

# 失败信号（未来命中即该想起本条）

- `nc -z` 有 listening 就写进配置 / 宣布"代理可用" → 补一次 `curl -x` 打真实目标。
- 换代理后现象一模一样（同样 403 / 同样超时）→ 先比对出口 IP，确认端口之间不是同一条链路。

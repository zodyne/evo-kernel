---
id: openai-oauth-403-region-block-not-account
type: lesson
status: validated
scope: global
domain: networking
tags: [openai, oauth, 403, region-block, proxy, chatgpt-plus]
triggers:
  - "OpenAI / ChatGPT 订阅接入报 403，正文含 unsupported_country_region"
  - "pi /login 选 OpenAI 后 OAuth 换 token 返回 403，怀疑账号没有 Plus / 订阅不能接"
  - "curl auth.openai.com/oauth/token 得 403，要判是出口 IP 地区限制还是账号问题"
  - "直连 openai 端点返回 000 / 403，换上代理后想验证地区限制是否解除"
  - "把 OAuth 403 直接当成『该订阅无法接入』的结论（失败信号）"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23073-c743-748f-9deb-3eda0e00de12
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [pi-ts-net-gateway-http-proxy-sing-box]
---

# 主张

`auth.openai.com/oauth/token` 的 **403（正文 `unsupported_country_region`）与账号/ChatGPT Plus 订阅状态无关，是出口 IP 被按地区拒绝**；判据是同一请求换一个能正常出站的代理出口后，响应从 403 变成 405/401（说明已到达端点，只是方法/鉴权不对），而直连和经"假代理"端口都还是 403。

# 为什么

- 403 由边缘按 IP 地区拒绝，请求根本没进到账号鉴权环节，因此看订阅、看 key 都解释不了它。
- 405 / 401 是端点真实响应（method not allowed / 未带凭据），出现它才说明地区层已通过。
- 实测直连出口是 `<isp-egress-ip> CN Changsha AS4837 CHINA UNICOM`，经 7897 端口出口 IP 不变，两者都 403；经 1080 才拿到 405/401。

# 证据（会话切片命令 ↔ 结果）

- 直连：`auth.openai.com/oauth/token -> 403`，`api.openai.com/v1/models -> 000`，`egress: <isp-egress-ip> CN ... CHINA UNICOM`。
- 经 `http://localhost:7897`：`auth.openai.com/oauth/token -> 403`，`api.openai.com/v1/models -> 000`，`proxy egress: <isp-egress-ip> CN`（出口 IP 没换）。
- 经 `http://localhost:1080`：`auth.openai.com/oauth/token -> 405`，`api.openai.com/v1/models -> 401`，`chatgpt.com/backend-api -> 401`。
- 落到配置：`~/.pi/agent/settings.json` 写入 `httpProxy = http://localhost:1080`（先 `cp` 备份）。

# 边界 / 反例

- 403 也可能真是账号封禁、key 失效或组织未验证；只有"同一时刻仅换出口、响应从 403 变 405/401"才能归因地区。单看 403 文案不足以定论，但 `unsupported_country_region` 这类字样已强烈指向地区层。
- 换出口后若仍是 403，先确认代理端口真的换了出口 IP（见 `proxy-port-listening-not-egress-verify-target-endpoint`），别把"端口在监听"当成出口已切换。
- 本会话只验证到"端点不再返回地区 403"，**没有验证 OAuth 登录流程走完**；"能接 Plus 订阅"仍需实际 `/login` 成功后才能宣布。

# 失败信号（未来命中即该想起本条）

- 看到 `403` + `unsupported_country_region` 就准备回答"订阅不能接 / 账号不行" → 先换出口复测。
- 配了 `httpProxy` 但 403 没变 → 大概率代理端口出口没变，回头测出口 IP。

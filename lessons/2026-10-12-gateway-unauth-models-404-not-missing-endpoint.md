---
id: gateway-unauth-models-404-not-missing-endpoint
type: lesson
status: candidate
scope: global
domain: api-design
tags: [curl, gateway, http-status, auth, v1-models]
triggers:
  - "未带 key 裸探 LLM 网关的 /v1/models 返回 404，准备判定网关不支持 OpenAI 兼容接口"
  - "同一主机同一路径带 key 后返回模型清单（失败信号：一次未鉴权探测得出的『端点不存在』结论）"
  - "评估 codex / nvim 插件是否接入某个第三方网关，先用 curl 列网关已有模型"
  - "探活结果里 401 与 404 混在一起，分不清哪个是路由不存在、哪个是缺鉴权"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:69550e14-2bf9-409f-b152-f7d4ccd0f8a0
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [nanoradar-native-codex-wire-no-bridge-needed, fix-api-config-via-local-harness-reference]
---

# 未鉴权探网关：`/v1/models` 的 404 不等于端点不存在

**主张**：对 LLM 网关做未带凭据的探活时，`/v1/models` 可能返回 404，而同一主机、同一路径带上 key 后返回模型清单；因此未鉴权时的 404 不能当作「网关没有该端点 / 不支持该协议」的证据，必须带上可用 key 复核后再下结论。同一次探活里 401（`/v1/messages`、`/v1/chat/completions`）与 404（`/v1/models`）并存，也说明状态码不能只按字面解读。

**证据（本会话命令 ↔ 结果）**：

- 不带 key：`u=https://nanoradar.tail7a2064.ts.net; for p in /v1/messages /v1/chat/completions /v1/models; do curl -s -m 8 -o /dev/null -w '%{http_code}' "$u$p"; done` → `/v1/messages 401 /v1/chat/completions 401 /v1/models 404`。
- 带 key（`k=$(tr -d '[:space:]' < ~/.config/claude-ds/key)`）再探同一路径：`curl -s … "$u/v1/models"` → `{"data":[{"id":"deepseek-chat","object":"model","created":1626777600,"owned_by":"deepseek","supported_…`（返回的是模型清单 JSON，不再是 404）。
- 同一 key 打 `POST /v1/chat/completions`（`"model":"deepseek-v4-flash"`）也返回正常 `{"id":"25dc59a3-…","object":"chat.completion",…}`，证明凭据与端点链路可用。

**边界 / 反例**：只实测了 nanoradar 网关（new-api）这一例，不同网关的鉴权中间件行为可能不同；反过来 401 也仅表示端点存在但缺鉴权，不能推出目标模型可用。本会话没有对未鉴权 `/v1/models` 为何是 404（而非 401）做源码级确认，只确认了「带 key 后同一路径可用」。

**失败信号（未来命中即该想起本条）**：用裸 curl 探网关时 `/v1/models` 404 就写「网关不支持 OpenAI 兼容 / 没有模型清单」→ 先补 key 重探，别把未鉴权探测的 404 当强证据。

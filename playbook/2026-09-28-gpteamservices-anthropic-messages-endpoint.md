---
id: gpteamservices-anthropic-messages-endpoint
type: fact
status: validated
scope: global
domain: llm-tooling
tags: [gpteamservices, gateway, anthropic-messages, sse, gpt-6-luna, apikey]
triggers:
  - "要给 Claude Code / 自建 router 增加 GPT 模型后端（gpt- 系列中转）"
  - "api.gpteamservices.com 该用 x-api-key 还是 Authorization 鉴权"
  - "gpt-5.5 经 gpteamservices 网关返回 503（失败信号：模型不可用）"
  - "想确认 gpteamservices 是否支持 Anthropic /v1/messages 的 SSE 流式事件"
  - "在 ~/.hermes/.env 里看到 GPTEAMS_API_KEY，不知道对应哪个端点"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:670ab1b1-9a36-45aa-bbbc-fa9fc5e6ec42
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [gateway-unknown-model-503-model-not-found, claude-code-nanoradar-gateway-settings]
---

# api.gpteamservices.com 是 Anthropic Messages 兼容的 GPT 中转（x-api-key 可用）

**主张**：`https://api.gpteamservices.com/v1` 提供 Anthropic Messages 兼容接口：
- `POST /v1/messages` 返回 Anthropic 风格 SSE（`event: message_start` / `data: {"type":"message_start",...}`）；
- 鉴权用 `x-api-key: $GPTEAMS_API_KEY`（key 在 `~/.hermes/.env`）；
- 实测模型名 `gpt-6-luna` 返回 200，`gpt-5.5` 返回 503。

**为什么**：要把 Claude Code 的辅助请求 / 自建 router 的模型流量指向 GPT 后端时，先要确认它说的是 Anthropic 协议、怎么鉴权、有哪些可用模型名。

**边界**：只验证了 `x-api-key` 分支（探测脚本同时试了 `Authorization`，切片里只留下 `x-api-key` 的结果）；`gpt-5.5` 的 503 原因未取到响应体，本条只记状态码、不断言原因（同批 `gpt-6-luna` 为 200）。模型可用性随时间与网关配置变化；探测 curl 经本机 HTTP 代理。

**证据（本会话命令 ↔ 结果）**：
- `curl .../v1/messages`（`x-api-key: $GPTEAMS_API_KEY`）→ `{"id":"resp_0779...","type":"message","role":"assistant",...}`。
- `curl -sS -N ...` → `event: message_start data: {"type":"message_start","message":{"id":"resp_070102cd...",...`。
- router 探针日志：`gpt-6-luna 200 gpt-5.5 503`；随后 `model=gpt-6-luna → gpt auth=key 200`。
- key 来源：`grep -rl 'GPTEAMS_API_KEY'` 命中 `~/.hermes/.env`（`GPTEAMS_API_KEY=***`，len 67）。

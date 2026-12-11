---
id: codex-third-party-responses-relay-pitfalls
type: bullet
status: validated
scope: global
domain: llm-tooling
tags: [codex, relay, 配置, 重试, websocket]
triggers:
  - "codex 接第三方 responses relay（如 api.gpteamservices.com）报 400 / 连接被 reset"
  - "relay 报 Hosted tool image_generation requires authorization"
  - "codex doctor 列出 network_access / disable_response_storage 为 unrecognized"
  - "standalone CLI 与 app-server daemon 版本不一致"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-20-09-31-18-226-ddto
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
related: [codex-ws-transport-proxy-disconnects, gpteamservices-anthropic-messages-endpoint]
---

# Codex 接第三方 responses relay 的五个配置坑：image_generation、network_access 位置、重试次数、supports_websockets、版本对齐

Codex 接第三方 responses relay（如 api.gpteamservices.com）的配置坑：1) relay (rustponsesapi) 不支持 image_generation 托管工具，请求带该 tool 会 400 'Hosted tool image_generation requires authorization...'；当前 codex 默认 features.image_generation=true，需显式 false。2) 顶层 network_access/windows_wsl_setup_acknowledged/disable_response_storage 已被新版 codex 忽略（doctor 会列 unrecognized）；沙箱联网要写 [sandbox_workspace_write] network_access=true。3) relay 间歇 'Our servers are currently overloaded'，codex 默认 5 次重试仅约 4 秒，建议 stream_max_retries=10、request_max_retries=6。4) 对不支持 WS 的 relay 要保持 model_providers.X.supports_websockets=false，否则 wss 连接被 reset。5) 版本要对齐：standalone CLI 与 app-server daemon 用 codex app-server daemon update 一起升（本次 0.142.5 vs 0.160.1 混用导致旧启动警告/元数据回退）。

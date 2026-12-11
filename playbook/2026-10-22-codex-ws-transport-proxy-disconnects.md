---
id: codex-ws-transport-proxy-disconnects
type: lesson
status: validated
scope: global
domain: llm-tooling
tags: [codex, websocket, responses_websockets_v2, proxy, reconnect, transport]
triggers:
  - "codex exec 输出里出现 ERROR: Reconnecting... 1/5 / 2/5，但最后又能答出来"
  - "给 codex 配了第三方中转后偶尔卡住/超时，准备怀疑 base_url 或 API key"
  - "codex 日志出现 stream_responses_websocket 或配置里有 responses_websockets_v2"
  - "同一中转 curl 直连 200，但 codex 会话时好时坏（失败信号：只测了非流式 HTTP）"
  - "想关掉 codex 的实验性 WebSocket 传输，让它回退到 HTTP/SSE"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:02047a06-f0a9-4258-80f8-a270d8572ad3
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [pi-ts-net-gateway-http-proxy-sing-box, searxng-all-engines-fail-check-outgoing-proxy]
---

# codex 的 `responses_websockets_v2` 经本机代理会反复断开，关掉该实验开关后重连归零

**主张**：codex-cli 0.142.5 在配置 `responses_websockets_v2 = true` 时走实验性 WebSocket 传输（日志 `model_client.stream_responses_websocket{model=gpt-6-luna wire_api=responses ...}`）。
同一份配置、同一个中转，**经本机代理（localhost:1080）时 WS 会话会断开**（一次 run 内 `disconnects: 2`，日志 `ERROR: Reconnecting... 1/5`），
**直连时 0 disconnect**；把 `responses_websockets_v2 = true` 改成 `false` 后，2/2 次运行 `reconnects: 0` 且正常返回。
所以这类"中转连不上/时好时坏"先按**传输层**分流，别先改 key、base_url 或模型名——同 key 的非流式 HTTP 与 WS 握手都是通的。

**为什么**：codex 内置自动重试（`Reconnecting... n/5`），WS 断流会被掩盖成"慢一点但最终能答"，
不数 `Reconnecting/disconnects` 就无法与"API 鉴权失败/网关不通"区分。

**证据（本会话命令 ↔ 结果）**：
- `### WS ON via proxy, run 2 (confirm)` → `disconnects: 2 pong tokens used pong`
- `### WS ON direct, run 2` → `disconnects: 0 pong tokens used pong`
- 关闭开关的对照臂（临时 CODEX_HOME，配置 `has ws off: True`）：
  `=== WS-off run 1 === reconnects: 0 ... pong`、`run 2 === reconnects: 0 ... pong`
- 恢复真实配置（WS 开、经代理）后仍见重试但都成功：
  `run1: reconnects=1 answer=pong OK run2: reconnects=2 ... run3: reconnects=0 ...`；
  6 次批量 `run1 retries=0 OK ... run3 retries=3 OK ... run6 retries=1 OK`
- 排除鉴权/路由：`auth.json key == GPTEAMS_API_KEY: SAME`；`/v1/models` 直连 `http=200`；`POST /responses` 直连 `http=200`；
  WS 握手直连与经代理都返回 `[handshake] HTTP/1.1 101 Switching Protocols`。

**边界 / 反例**：
- **重连 ≠ 失败**：WS 开、经代理的 run 最终都拿到 pong（`disconnects: 2` 后仍 `pong`；6 次 retries 0–3 全 OK）。
  症状是抖动、变慢、日志噪音，不是稳定不可用；判定"挂死"要有超时/无输出的证据。
- 样本小（每臂 1–2 次），SOCKS5 路径还出现 `socks1 FAIL / socks2 OK` 的不一致；
  不能推广成"WS 经任何代理必挂"，只能说本机这条代理路径上复现了断流。
- 握手 101 只证明 HTTP Upgrade 成功，**不证明长连接可用**；要跑完整一次请求才算数。
- 关 WS 只是让 codex 回退到 HTTP/SSE；本会话里 SSE 直连反而大面积失败（见 related 方向），
  "关 WS"和"走代理"要一起配，单关一个不解决全部问题。

**失败信号（未来命中即该想起本条）**：
codex 输出里出现 `ERROR: Reconnecting... n/5` 却最终有答案；或同一中转 curl 正常、codex 偶发卡住；
或日志里出现 `stream_responses_websocket` / `responses_websockets_v2`。

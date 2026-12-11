---
id: relay-sse-direct-truncation-proxy-stable
type: lesson
status: validated
scope: global
domain: networking
tags: [sse, streaming, proxy, curl, exit-code, relay, diagnosis]
triggers:
  - "中转 API 用 curl 测出 200，但客户端流式输出经常半截或超时"
  - "SSE / stream:true 请求偶发失败，curl 退出码却是 0、stderr 还是空的"
  - "给 codex / Claude Code 配第三方中转，准备只测 /v1/models 或非流式请求就下结论"
  - "同一 endpoint 直连和走代理表现不一致（失败信号：只测了一条路径）"
  - "new-api / gpteamservices 这类网关的流式可用性排查"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:02047a06-f0a9-4258-80f8-a270d8572ad3
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [gpteamservices-anthropic-messages-endpoint, streaming-protocol-snapshot-vs-delta]
---

# 非流式 200 不能证明流式可用：同一中转 SSE 直连可见 5 次中 4 次截断，经代理 6/6 完整

**主张**：判断一个中转"通不通"必须按 **(直连 / 走代理) × (非流式 / 流式)** 分开测。
本会话里 `api.gpteamservices.com` 用同一把 key：非流式 `POST /responses` 直连 `http=200`，
但 SSE 流式请求直连时可见 5 次中 4 次 FAIL（`rc=0`、stderr 为空、响应体在 JSON 中途结束，无完成事件），
同一时段经 `localhost:1080` 代理则 6/6 OK。**只看非流式 200 或 curl 退出码会把"流式不通"判成"中转正常"。**

**为什么**：流式响应提前结束时 curl 仍可能返回 0；失败信号只剩"响应体不完整"。
而不同传输路径（直连 vs 代理）对同一网关的流式表现可以相反，单路径测量无法归因。

**证据（本会话命令 ↔ 结果）**：
- 非流式直连：`=== minimal /v1/responses test (streaming off) === http=200 total=13.200429s`；
  `/v1/models` 直连 `http=200`；`POST /responses` 直连 `http=200 total=6.327542s`。
- SSE 直连 6 连测（逐条打印 rc 与 stderr）：
  `direct#1 FAIL rc=0 err= direct#2 FAIL rc=0 err= direct#3 OK rc=0 direct#4 FAIL rc=0 err= direct#5 FAIL rc=0 ...`
- 同一时段、同一 key 经代理：`proxy#1 OK ... proxy#2 OK ... proxy#3 OK ... proxy#4 OK ... proxy#5 OK ... proxy#6 OK`。
- 失败样本的响应体确实断在中间：`=== sse_d_1 tail === ..."frequency_penalty":0.0,"presence_penalty":0.0,"moderation":null,"model":"gpt-6-luna"`（无后续事件）。
- 排除 key 不一致：`auth.json key == GPTEAMS_API_KEY: SAME`。

**边界 / 反例**：
- 直连并非 100% 失败：可见的 5 次里仍有 1 次 OK；直连第 6 次的结果在切片里被截断，**不能写"直连必失败"**。
- 非流式直连只测了 1 次 200，没有重复成功率；失败机理（链路 MTU、中间设备、上游截断）未定位，本条只给现象与测法。
- 代理侧的 6/6 只覆盖这一时段、这一个 endpoint、这一条本机 sing-box 路径；换节点/换代理不可直接套用。
- 判定流式成功要看完整事件（如 `response.completed` / `[DONE]`），不要用 `curl` 退出码或首包 200 代替。

**失败信号（未来命中即该想起本条）**：
流式请求"偶发失败"但 rc 全是 0；日志/响应体末尾停在半个 JSON；
或"网关 curl 200 但客户端一直超时"——先补一条直连/代理的对照臂，再改配置。

---
id: hermes-usage-file-custom-provider-zero-cost
type: fact
status: validated
scope: global
domain: llm-tooling
tags: [hermes, usage, cost, custom-provider, observability]
triggers:
  - "用 hermes --usage-file 统计一次调用的花费"
  - "自定义 provider 下 estimated_cost_usd 一直是 0.0，想确认是不是真免费"
  - "usage JSON 里 cost_status 是 unknown、cost_source 是 none（失败信号：把 0 当成免费）"
  - "要核对一次 hermes -z 调用是否真的走了某个自定义 provider"
  - "按 usage 文件给自定义网关做成本报表"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [hermes-custom-provider-block-shape, gateway-models-list-is-not-session-model]
---

# hermes `--usage-file` 对自定义 provider 写 `cost_source: none`：0.0 不是免费

**主张**：用 `hermes --usage-file <path> -z ...` 跑一次自定义 provider（`custom:deepseek-internal`）的调用，落盘的 usage JSON 开头是 `{"estimated_cost_usd": 0.0, "cost_status": "unknown", "cost_source": "none", "input_tokens": 1…}`。这三个成本字段合起来表示「没有价格来源、成本未知」，**不是**「这次调用免费」。

**为什么**：自定义/中转端点不在 hermes 的价格表里，`cost_source: none` 是缺省占位；拿 `estimated_cost_usd == 0` 做花费统计，会把所有自定义 provider 的调用算成 0。可用的信号是 token 计数（`input_tokens` 等）；另外 `-z` 的回复本身能证明链路走通（本次 `OK`），这两者比 cost 字段可靠。

**边界 / 反例**：

- 只观测了一个自定义 provider + 一个模型（deepseek-v4-flash @ nanoradar 网关）；内置、有价目表的 provider 是否会填非零 cost，未验证。
- 切片把 JSON 尾部截断（只见前几个字段），本条不声称完整字段集或 schema；用前先自己 `jq .` 看实际结构。
- `cost_status: unknown` 的同时 `estimated_cost_usd` 为 0.0，这两个字段要并读；只看后者会得出相反结论。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ ~/.local/bin/hermes --help` → `usage: hermes [-h] [--version] [-z PROMPT] [--usage-file PATH] …`（`--usage-file` 是公开参数）。
- `$ rm -f /tmp/hermes-usage.json; ~/.local/bin/hermes --usage-file /tmp/hermes-usage.json -z "Reply with exactly: OK"` → `OK === usage === {   "estimated_cost_usd": 0.0,   "cost_status": "unknown",   "cost_source": "none",   "input_tokens": 1…`。
- 同一配置下：`$ ~/.local/bin/hermes config get providers` → `deepseek-internal: … key_env: NOVASKY_API_KEY api_mode: chat_comple…`；`$ ~/.local/bin/hermes config get providers.deepseek-internal.model` → `deepseek-v4-flash`（说明这是自定义 provider，不是内置计价端点）。

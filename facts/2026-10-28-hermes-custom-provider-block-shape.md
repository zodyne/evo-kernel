---
id: hermes-custom-provider-block-shape
type: fact
status: validated
scope: global
domain: llm-tooling
tags: [hermes, providers, config, key_env, custom-provider]
triggers:
  - "给 hermes 配 OpenAI 兼容的自建或中转端点（base_url + key）"
  - "hermes 报 Unknown provider，或自定义 provider 改完不生效（失败信号）"
  - "不确定 hermes 的 providers 块该写 base_url / key_env / model 哪几个键"
  - "想知道 model.provider 里 custom:<名字> 怎么引用自定义端点"
  - "想用 hermes config get 核对 provider 是否按预期解析"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-28
suppressed_by: null
schema_version: 1
related: [hermes-config-set-cannot-write-list-dict, hermes-config-get-one-key-per-call, codex-profile-env-key-must-be-exported]
---

# hermes 自定义端点：`providers.<slug>` 里写 base_url / key_env / api_mode，`model.provider` 用 `custom:<slug>`

**主张**：hermes 的自定义（OpenAI 兼容）端点是一个顶层 `providers.<slug>` 块，字段至少包括 `base_url`、`key_env`（写环境变量**名**，不写 key 值）、`api_mode`（本次观测到 `chat_completion...`）以及 `model.<model-name>.context_length`；调用侧在 `model.provider` 写 `custom:<slug>` 引用它，`model.default` 写模型名。写好后 `hermes config get providers` / `hermes config get providers.<slug>.model.<model>` 能读回解析后的值，可作为落盘核对手段。

**为什么**：`key_env` 是间接层——配置文件里只出现变量名，真实 key 留在 `.env`（配合 `codex-profile-env-key-must-be-exported` 的“dotenv 不等于已导出”问题一起看）。`context_length` 挂在**模型**下面而不是 provider 级，写错层级不会报错，只会让上下文窗口按默认值算；`provider` 少了 `custom:` 前缀则会被当成内置 provider 名（`Unknown provider`）。手改 YAML 是可行路径，因为 `hermes config set` 写不了 dict/list（见 `hermes-config-set-cannot-write-list-dict`）。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ ~/.local/bin/hermes config get providers` → `deepseek-internal: base_url: https://<tailscale-网关>/v1  key_env: NOVASKY_API_KEY  api_mode: chat_comple…`。
- `$ ~/.local/bin/hermes config get providers.deepseek-internal.model` → `deepseek-v4-flash`；再取该模型 → `deepseek-v4-flash: context_length: 1000000`。
- `$ rg -n '^model:|^  default:|^  provider:|^  base_url:|^  context_length:|^providers:' ~/.hermes/config.yaml` → `75: default: "deepseek-v4-flash"`、`108: provider: "custom:deepseek-internal"`、`112: base_url: "https://<…>"`。
- 端到端：`$ ~/.local/bin/hermes -z "Reply with exactly: OK"` → `OK`（说明该 provider 块被真正使用，而不只是语法上存在）。

**边界 / 反例**：

- `api_mode` 的完整取值被切片截断（只看到 `chat_comple…` 前缀），不要凭本条断言所有可选值。
- 只验证了 `providers.<slug>.model.<model>.context_length` 这一条路径；provider 级是否也接受 `context_length`、以及 `models:`（复数）是否为别名，未验证。
- 该端点是指向 tailscale 内网网关的；本轮 `-z` 成功只证明“配置形状对 + 该时刻网关可达”，不证明吞吐/稳定性（见 `nanoradar-gateway-throughput-time-of-day`）。

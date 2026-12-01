---
id: nanoradar-native-codex-wire-no-bridge-needed
type: fact
status: validated
scope: global
domain: codex-cli
tags: [codex, nanoradar, deepseek, responses-api, gateway]
triggers:
  - "评估 deepseek 能否接入 codex，要不要写 responses→chat 桥接代码"
  - "codex 接第三方网关前，先确认网关 /v1/models 有没有目标模型"
  - "想看 deepseek 模型在 codex 里发 shell 工具调用"
  - "nanoradar 网关原生 responses 协议与自写桥接的取舍"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: [claude-code-nanoradar-gateway-settings, gateway-unknown-model-503-model-not-found]
---

# nanoradar 网关接 codex：已有模型清单 + 跑通工具调用，无需桥接代码

**主张**：nanoradar 网关 `/v1/models` 直接列出 `deepseek-chat`、`deepseek-v4-pro` 等模型；本会话 codex-cli 0.156.1 用自定义 provider/catalog 指向该网关后端到端跑通——代理日志里能看到 codex 执行的 shell 工具调用。末条 assistant 的结论是：网关原生提供 Codex 的 wire 协议，不需要自写桥接代码。

## 证据（命令 ↔ 结果）

- `GET /v1/models` → `{"data":[{"id":"deepseek-chat","object":"model","created":1626777600,"owned_by":"de…`；单模型详情 → `{"id":"deepseek-v4-pro",…`
- `codex exec` 经自定义配置多次启动 → `OpenAI Codex v0.156.1 -------- workdir: /private/tmp/…`
- 本地记录代理日志 → `exec /bin/zsh -lc 'echo via-proxy' in /private/tmp/…`（模型发起的工具调用被执行）
- 末条 assistant（人判断）：`关键发现是：nanoradar 网关本身就原生提供 Codex 的 wire 协议` / `不需要写任何桥接代码`

## 边界

- 本会话的 `probe_responses.py` / `probe_codex_shapes.py` 输出在切片里被截断，"原生 wire 协议"的具体对拍断言未逐条可见；本条的可复核部分是「清单里有模型 + codex 经网关跑通工具调用」。
- 余额/预扣费 403 会中断后续大输入运行（见 `gateway-403-precharge-quota-not-context-limit`）。
- 别把本条扩成「所有 OpenAI 兼容网关都原生支持 codex wire 协议」。

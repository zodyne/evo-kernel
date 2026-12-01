---
id: claude-code-unrecognized-model-warning-benign
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, custom-model, third-party-backend, warning, gpt-6-luna]
triggers:
  - "用 claude -p --model gpt-6-luna 等非内置模型名跑 Claude Code，日志出现 [claude-code:unrecognized_model]"
  - "看到 unrecognized_model 以为是致命错误、要排查（失败信号：把日志警告当成请求失败）"
  - "想确认 Claude Code 能否把第三方模型名原样发给自定义 ANTHROPIC_BASE_URL"
  - "子代理日志（query_source=agent:builtin:Explore）报 unrecognized_model，不确定子代理是否真的执行了"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:670ab1b1-9a36-45aa-bbbc-fa9fc5e6ec42
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [claude-code-model-picker-min-version-gate, claude-code-classifier-request-fingerprint]
---

# [claude-code:unrecognized_model] 是警告不是错误：第三方模型名照常发出并执行

**主张**：Claude Code（2.1.281）对不在内置清单里的模型名只打一行
`[claude-code:unrecognized_model] {"model":"gpt-6-luna","query_source":"agent:builtin:Explore"}`，
**不阻断请求**：请求仍原样发往 `ANTHROPIC_BASE_URL`，后端照常执行（经 claude-router 时 `gpt-6-luna` 返回 200；带该日志的 Explore 子代理正常返回了结果）。

**为什么**：看到 `unrecognized_model` 容易当成模型名写错、调用被拒；实际上它只是客户端「这个名字不在我的模型清单里」的提示，能不能用取决于后端。排查时应看请求有没有真的发出、上游返回什么，而不是看到这行就下"模型不可用"的结论。

**边界**：锚定 2.1.281，覆盖 `query_source: sdk`（`claude -p`）与 `agent:builtin:Explore`（子代理）两种来源。不主张 `/model` 选择器里能选到这些自定义名（本会话未验证）；后端不认识该模型时仍会失败（对应地，`gpt-5.5` 在该网关返回 503）。

**证据（本会话命令 ↔ 结果）**：
- `[claude-code:unrecognized_model] {"model":"gpt-5.5","query_source":"sdk"} ... exit=0`，router 侧同一批记录到 `50 POST /v1/messages?beta=true`。
- `[claude-code:unrecognized_model] {"model":"gpt-6-luna","query_source":"agent:builtin:Explore"} 0 个 .tex 文件（子...` —— 子代理输出了真实结果。
- router 日志同批：`gpt-6-luna 200`。

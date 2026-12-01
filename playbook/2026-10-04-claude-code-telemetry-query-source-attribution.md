---
id: claude-code-telemetry-query-source-attribution
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-code, telemetry, attribution, query-source, base64, forensics]
triggers:
  - "要按来源归因 Claude Code 的模型调用量（auto 分类器 / 子代理 / 主循环），而不是只看按模型的总量"
  - "router/网关日志只有按 model 聚合的计数，分不出某批 claude-* 调用是谁打的（失败信号）"
  - "~/.claude/telemetry/1p_failed_events*.json 里的 event_data 字段是 base64，不知道能拿来做什么"
  - "解析 Claude Code 遥测事件时 KeyError: 'client_timestamp' 或 None 参与比较报 TypeError（失败信号）"
  - "想核对 workflow-subagent 这类来源有没有走 claude-* 模型"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:18e3ee13-8603-474b-b7ce-4d9b3f891bd0
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [claude-code-classifier-request-fingerprint, claude-router-per-session-routing-audit-via-log, claude-code-unrecognized-model-warning-benign]
---

# Claude Code 遥测事件 base64 解码后带 model × querySource，可做调用来源归因

**主张**：Claude Code 把内部埋点事件落在 `~/.claude/telemetry/1p_failed_events.*.json`，每行一个 JSON，
`event_data` 里的字符串字段是 **base64 编码**；解码后可对 `model` × `query_source` 做交叉计数，
把模型调用归因到来源（本会话解出 `agent:builtin:workflow-subagent`、`claude-sonnet-5` + `auto_…` 等）。
router / 网关日志只有「按 model 的总量」，debug 日志只有单次请求——这份遥测是第三路、带事件级来源维度的证据。

**为什么**：排查「订阅额度被谁吃掉」「主模型走网关为何 Anthropic 侧仍有量」时，
`model=claude-sonnet-5 → anthropic` 的计数分不清哪些是 auto 权限分类器、哪些是子代理/工作流。
只有把 model 与 query_source 交叉，才能回答「这批调用来自哪条路径」。

**证据（本会话命令 ↔ 结果）**：

- 不解码直接读单文件：`lines: 800` → `1 种事件  800  None`（字段全是不可读值，说明必须解码）。
- python + base64 解码 `*failed_events*.json` 全量：`可用事件 2983，跳过 2，会话 20`；
  `=== decoded model === [(None, 2854), ('confidential', 97), ('claude-sonnet-5', 18), …]`。
- 交叉计数：`=== querySource × model ===  45 ('confidential', 'agent:builtin:workflow-subagent')
  18 ('claude-sonnet-5', 'auto_…`。
- 解码必须容错：一批记录没有 `client_timestamp` 字段（`KeyError`，2985 条里跳过 2 条）；
  另有一次排序时 None 与 str 比较报 `TypeError: '<' not supported between …`。

**边界 / 反例**：

- 本会话里多数事件解出 `None`（2854/2983）、一部分是脱敏值 `confidential`（97 条），
  能解出具体模型名的只是少数（sonnet 18 条）——它是补充证据源，不是完整账本。
- 文件名里的 `failed_events` 表示这是本地上报失败/积压的事件文件，不是官方查询接口；
  字段随 CLI 版本漂移，复用前先抽样解码确认字段名。
- 只覆盖「带 model/query_source 的事件」；不主张所有内部事件都能这样归因。

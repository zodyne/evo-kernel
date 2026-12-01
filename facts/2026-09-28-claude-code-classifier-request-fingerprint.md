---
id: claude-code-classifier-request-fingerprint
type: fact
status: validated
scope: global
domain: claude-code
tags: [claude-code, auto-mode, classifier, request-fingerprint, headers, router]
triggers:
  - "自建 router/代理要识别 Claude Code 的 auto 权限分类器请求，单独路由或单独计费"
  - "请求日志里出现 tools=0、system 含 You are a security monitor 的请求，判断不出是谁发的（失败信号）"
  - "想按会话/子代理给 Claude Code 请求分流，但不知道有哪些请求头可用"
  - "Anthropic 侧额度持续被吃，要区分哪些请求来自分类器、哪些来自子代理"
  - "看到 x-claude-code-agent-id / cc_is_subagent 头不知道含义"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:670ab1b1-9a36-45aa-bbbc-fa9fc5e6ec42
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [claude-auto-mode-classifier-uses-own-model, claude-router-per-session-routing-audit-via-log]
---

# Claude Code 2.1.281 请求指纹：分类器 / 子代理 / 普通请求可按头与载荷区分

**主张**：要对 Claude Code 的 HTTP 流量做分流，可按以下特征识别请求类型（2.1.281 抓包）：
- 所有请求带 `x-claude-code-session-id`（会话内稳定，可用于按会话粘后端）。
- 子代理 / workflow 请求另带 `x-claude-code-agent-id`，且 `x-anthropic-billing-header` 里 `cc_is_subagent=true`。
- auto 权限分类器请求 `tools=0`、system 以 `You are a security monitor` 开头、不带 `x-claude-code-agent-id`。
claude-router 按这些特征把分类器流量单独标记为 `clf-main` / `clf-sub` 再路由（README 路由表里「辅助（auto 分类器等，tools=0）」与「子代理 / workflow agent（带 x-claude-code-agent-id）」各一行）。

**为什么**：分类器、子代理、主会话混在同一条本地回环连接里，只看 `model` 字段分不开（分类器也可以带着 `claude-sonnet-5` 发出来）；用载荷 + 头组合才能精确归因，再按类别送回不同后端。

**边界**：锚定 CLI 2.1.281（抓包 + router 实测）。头名与 system 文案是客户端实现细节，升级后需重测；`tools=0` 单独不足以定性分类器，要和 system 文案合看。

**证据（本会话命令 ↔ 结果）**：
- 抓包转发（cap3.mjs 转到 41777）打印 `xhdr: {'x-claude-code-session-id': '5e1b...'}`。
- `cap.jsonl` 中请求头 `x-anthropic-billing-header: cc_version=2.1.281.1e3; cc_entrypoint=sdk-cli; cc_is_subagent=true; ...`。
- README 路由表行：`| 辅助（auto 分类器等，tools=0） | ...`、`| 子代理 / workflow agent | 带 x-claude-code-agent-id | ...`；文档文本「其余请求中 system 含 You are a security monitor，且 ...」。
- 会话内 `evo capture`（切片命令行）明确记下该指纹；router 日志中分类器被单独标记：`clf-sub sid=bc71e2ab model=deepseek-v4-flash (rewrote claude-sonnet-5) → gateway`。

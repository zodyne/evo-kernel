---
id: claude-router-per-session-routing-audit-via-log
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-router, routing, log-audit, session-id, deepseek, gateway]
triggers:
  - "要证明某次 Claude Code 会话实际走 Anthropic 还是网关/第三方模型"
  - "router 配了按会话路由，但手上只有配置、没有请求级证据（失败信号）"
  - "router 日志量很大，想知道某个 session id 的主对话/辅助请求各走了哪个后端"
  - "怀疑主对话偷偷走了便宜模型，需要在日志里按 sid 归因"
  - "Claude Code 接了本地 router 后，要按 x-claude-code-session-id 逐会话核账"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:62610bf5-8c58-4780-bd2a-576e9e1f5360
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [claude-auto-mode-classifier-uses-own-model]
---

# claude-router 的路由别只看配置：按 sid 晒日志逐条对账

**主张**：claude-router（本机 `localhost:41777`，按请求头 `x-claude-code-session-id` 分会话路由）把**每个请求**写进
`~/Library/Logs/claude-router.log`，一行一条，含 `main`/`aux`、`sid=`、`model=`、`→ <后端>`、`auth=`。
要回答「这次会话的主对话到底走没走 DeepSeek」，直接 `rg 'sid=<sid>'` 再聚合即可，不用猜、也不用只信 router 配置。

## 证据（2026-09-24 本会话，命令 ↔ 结果）

- README 自述：`claude-router` 是回环上的模型路由器，「让**一个** Claude Code 进程同时用两个后端：按**会话**路由
  （请求头 `x-claude-code-session-id` …）」。
- 聚合本会话：`rg 'sid=62610bf5' ~/Library/Logs/claude-router.log | awk ...`
  → `sid=62610bf5  2 aux model=deepseek-v4-flash gateway  38 main model=claude-opus-5-5 anthropic  2026-09-24T02:00:42.077`
  （本会话共 40 条记录）。
- 原始行样例：`2026-09-24T02:02:16.100Z POST /v1/messages?beta=true main sid=62610bf5 model=claude-opus-5-5 → anthropic auth=bearer …`
- 末条 assistant 结论据此得出：主对话 38 次全走 Anthropic `claude-opus-5-5`，只有开头 2 次辅助请求走 DeepSeek 网关。

## 判据

1. 结论要写成「**按 sid 的请求级计数**」，而不是「router 配置写着按会话路由」——配置只描述意图，日志才是事实。
2. `main` 与 `aux` 要**分开数**：aux（摘要/分类等后台请求）走网关不代表主对话走了网关，混在一起数就会误判。
3. 日志路径在本机是 `~/Library/Logs/claude-router.log`；日志缺失时先查 router 服务本身（端口 41777 有没有在听），再下「没走 router」的结论。

## 边界 / 反例

- 本条只验证了「日志能按 sid 还原路由」；**没有**验证日志的轮转/保留时长，早于轮转窗口的会话可能需要另找取证路径。
- `sid` 是 Claude Code 的会话 id；新会话 id 变化后要换 grep key，别拿旧 sid 的计数当本次证据。

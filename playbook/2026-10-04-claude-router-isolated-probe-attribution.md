---
id: claude-router-isolated-probe-attribution
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-router, probe, isolation, attribution, log-delta, claude-code]
triggers:
  - "要在不污染主 router 日志/主会话流量的前提下测 Claude Code 的请求路由"
  - "探针流量混进主 log，计数分不清哪些是实验打的（失败信号）"
  - "要给一次 Claude Code 配置/环境变量 A/B 留下独立、可增量的请求证据"
  - "同一台机器上主 router 与探针 router 需要各自计数、互不干扰"
  - "实验收尾要确认探针端口已关闭、主 router 计数未被改写"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:18e3ee13-8603-474b-b7ce-4d9b3f891bd0
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [claude-router-per-session-routing-audit-via-log, claude-router-502-synthesized-vs-upstream, lsof-multi-port-comma-unknown-service]
---

# 测 Claude Code 路由别读主日志：起第二 router 实例 + 独立日志，用增量归因

**主张**：要验证「某个配置/环境变量改动是否改变了 Claude Code 的请求路由」，起**第二个 claude-router 实例**
（独立端口 + 独立日志文件），把探针会话的 `ANTHROPIC_BASE_URL` 指过去；每次实验前把旧日志 `mv` 走，
只统计本次增量。这样探针流量与主会话完全分离——主 router 的计数在实验前后保持不变（6210 → 6210），
可直接当隔离成立的对照。

**为什么**：主 router 日志里始终混着当前会话自己的流量（本会话自己就在持续打 sonnet 分类器），
拿主日志做 A/B 时实验组与既有流量无法分离；独立实例让「这次实验实际发了哪些请求」一一可核对。

**证据（本会话命令 ↔ 结果）**：

- 第二实例起来：`probe.log (41778) === 2026-09-22T07:49:14.808Z claude-router listening on http://localhost:4177…`。
- 只读本次增量（`mv probe.log probe.log.a` 后）：
  `=== 探针 B 的隔离流量（probe.log.a 增量）=== 2026-09-22T07:50:29.097Z POST /v1/messages?beta=true model=deepseek-v4-flash → gateway`。
- 主 router 不受污染：`主 router 的 sonnet 全量 = 6210 （改配置前是 6210）`。
- 收尾确认：`隔离 router 已停  curl: (7) Failed to connect to localhost port 41778`，主 router 41777 仍在。
- 同一手法复验新会话配置：opaque 命令成功执行，主 router `sonnet→anthropic 增量 = 0`、`gateway 增量 > 0`。

**边界 / 反例**：

- 锚定本机 claude-router 脚本与手工起的第二实例（非 launchd）；端口要挑未占用的
  （本会话用过 41778 / 41794 / 41999 等），收工前用 curl 确认已无监听。
- 只覆盖「请求路由」层证据；不主张能测到请求体内容级别。
- 探针会话必须用单独的 settings/env 把 `ANTHROPIC_BASE_URL` 指到隔离实例，否则请求仍会打主 router。

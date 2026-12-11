---
id: claude-router-502-synthesized-vs-upstream
type: lesson
status: validated
scope: global
domain: networking
tags: [claude-router, 502, ECONNRESET, undici, 日志统计]
triggers:
  - "Claude Code 报 502，准备在 claude-router 日志里数上游故障数"
  - "rg -c ' 502 ' 命中上千行，据此断定上游大面积 502（失败信号）"
  - "要区分『网关自己合成的 502』与『上游真返回的 HTTP 502』"
  - "网关 502 行后面跟的是 ECONNRESET / UND_ERR_SOCKET / This operation was aborted 这类错误 token"
  - "日志里 502 行带 auth= 却不见毫秒耗时（失败信号：不是上游透传行）"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ed92-a988-7008-b4b7-89b92e8982f6
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [claude-router-per-session-routing-audit-via-log, log-status-code-regex-matches-latency-digits, proxy-no-proxy-gap-enumerate-all-consumers]
---

# claude-router 的 502 计数里绝大多数是本地合成的，不是上游真返回的 HTTP 502

## 主张

`~/Library/Logs/claude-router.log` 里 ` 502 ` 的命中数不能当作上游故障数：本次 1710 行命中里只有 11 行是上游真返回并被透传的 HTTP 502，其余是 router 在上游连接层出错（ECONNRESET / UND_ERR_SOCKET / UND_ERR_CONNECT_TIMEOUT / ENOTFOUND / aborted）时自己合成 502 返回给客户端。本会话用「502 后紧跟毫秒耗时」的 `auth=\S+ 502 \d+ms` 作为透传行判据。

直接按 ` 502 ` 计数断言「上游大面积 502」会高估约两个数量级，排查方向也会随之跑偏（去上游找故障，而真实错误名在网关行里）。

## 证据（session 01a0ed92，日志覆盖 2026-09-21T01:40:01.597Z 起）

- `rg -c " 502 "` → `502 总数 = 1710`（行数）。
- `rg -c "auth=\S+ 502 \d+ms"` → `上游真返回 HTTP 502（透传）行数 = 11`；按日期×上游：09-21 gateway 2、09-25 gateway 8、09-25 gpt 1，anthropic 一条都没有。
- 502 后首个 token 分类（允许 auth= 可选）：`828 ECONNRESET`、`487 20: This operation was aborted`、`288 UND_ERR_SOCKET`、`236 UND_ERR_CONNECT_TIMEOUT`、`27 ENOTFOUND`。
- 按上游×状态码：`anthropic 502 = 832`、`gateway 502 = 165`、`gpt 502 = 1`——但真透传 502 为 0 条（anthropic），说明这 832 行不是上游 HTTP 502。
- 样本行：`2026-09-29T14:02:19.379Z POST /v1/messages?beta=true model=gpt-6-luna → gpt 502 20: This operation was aborted`。

## 为什么

router 在上游流建立/读取失败时统一用 502 当错误码返回，底层错误名写在状态码后；只有上游自己回了 HTTP 502 且被原样透传时，行里才带耗时。`rg -c` 统计的是「含 502 的行数」，与「上游 502 次数」不是同一口径。

## 边界

- 结论来自这一份日志与该版本的 claude-router；换网关或升级后要重新确认透传行的形状。
- 本日志混有两种行格式（带/不带 `auth=`），统计前先确认口径，见相关条目 `log-format-drift-optional-field-undercount`（同会话提案）。

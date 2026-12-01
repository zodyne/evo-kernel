---
id: claude-router-live-reads-settings-env-key-removal
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, claude-router, settings-json, env, gateway, gpteams]
triggers:
  - "要改 ~/.claude/settings.json 的 env（换模型 / 摘 key / 加变量）时机器上还有别的会话或子代理在跑"
  - "claude-router 日志里开始出现 → 500 no GPTEAMS_API_KEY / no NOVASKY_API_KEY"
  - "改完 settings.json 后其他会话突然大量 500、重试变慢（失败信号）"
  - "想知道 claude-router 的 env 是启动时定死还是每请求现读、要不要重启"
  - "误删了 settings.json env 里的网关 key 要止损"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0048ddfb-3703-45d6-9a0f-af339ce63e92
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [gpteamservices-anthropic-messages-endpoint, claude-code-nanoradar-gateway-settings]
---

# 主张

`claude-router` 从 `~/.claude/settings.json` 的 `env` 取上游 key，改文件后**不需要重启 router**：把 `GPTEAMS_API_KEY` 从 settings.json 摘掉，router 立刻对所有转发请求返回 `500 no GPTEAMS_API_KEY`——包括其他会话仍挂在 router 上的请求；把 key 单独补回即刻恢复。所以改这份文件前先确认没有别的会话/子代理仍依赖 router；它们不会因为文件变化自动换后端，只会被 router 的 500 拖慢/拖挂。

# 证据（本会话切片，命令 ↔ 结果）

- 会话中一次 settings.json 改写后，被删掉的 env 键：`removed: ['ANTHROPIC_BASE_URL', 'CLAUDE_CODE_SUBAGENT_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL_FORCE', 'CLAUDE_CODE_MAX_CONTE…']`（GPTEAMS_API_KEY 也在被摘之列）。
- `tail -25 ~/Library/Logs/claude-router.log` → `2026-10-10T02:56:35.265Z → 500 no GPTEAMS_API_KEY model=gpt-6-luna` 等一串 500。
- `grep -n 'no GPTEAMS_API_KEY' "$L" | head -1` → `57572:2026-10-10T02:56:21.141Z`：该错误在日志里**首次出现**的时间点与本次改写同时。
- `restore_gpt.py` 只补回这一个键 → `restored GPTEAMS_API_KEY only; env keys now: ['NO_PROXY', 'no_proxy', 'HTTP_PROXY', …]`，随后按“router health since restore（期望不再有新的 no GPTEAMS 行）”复核。
- 会话内 capture 对机制的原话：「router 每次请求都现读 settings.json env 里的 GPTEAMS_API_KEY/NOVASKY_API_KEY，摘掉 key 会让仍挂在 router 上的老会话（子代理/auto 分类器）立刻 500 重试」。

# 边界 / 反例

- 「每请求现读」来自会话内 capture 的断言 + 日志时间线佐证，本会话没有对 router 做“只改 key → 立刻观察”的单独对照，也没有插桩源码。
- 本会话只直接观察到 `GPTEAMS_API_KEY` 一个键；`NOVASKY_API_KEY` 同理（capture 提及）但未单独实测。
- 「老会话的 env 启动时定死、改文件不会让它们换后端」同样是 capture 表述，不是命令级证据。

# 与既有 capture 的关系

同会话过程里已有一条主张相同的 capture：`inbox/capture-2026-10-10-03-00-31-476-eyj2.md`。本条只是把它补成带 triggers 的提案；curate 时二选一（或合并），避免同一条经验入库两次。

# 失败信号（未来命中即该想起本条）

改完 `~/.claude/settings.json` 后 router 日志出现新的 `500 no <KEY>`、其他会话变慢或报错——先 diff 改动前后 settings.json 的 env 键集合，而不是去查网关上游。

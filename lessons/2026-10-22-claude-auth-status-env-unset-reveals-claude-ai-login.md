---
id: claude-auth-status-env-unset-reveals-claude-ai-login
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, auth, auth-status, environment-variables, claude-ai]
triggers:
  - "机器上配了 ANTHROPIC_API_KEY / ANTHROPIC_AUTH_TOKEN / ANTHROPIC_BASE_URL，想确认 Claude Code 的 claude.ai 订阅登录是否还在"
  - "claude auth status 显示 API key / 网关鉴权，分不清底层登录有没有被 env 覆盖"
  - "给 Claude Code 加第二个网关/启动器后，要验证原来的 claude.ai 登录没被破坏"
  - "排查 Claude Code 突然不走订阅额度 / 想知道 authMethod 的真实来源"
  - "要把 env 覆盖摘掉做一次无副作用的 auth 检查"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f12b8f28-2ff3-45ff-a69f-0ef7b039c5c1
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [claude-code-nanoradar-gateway-settings, claude-gateway-settings-connectors-disabled-warning]
---

# `claude auth status` 被 env 覆盖时，用 `env -u` 摘掉 key/token 才能看到底层 claude.ai 登录

**主张**：在同时配了网关凭据的机器上，`env -u ANTHROPIC_API_KEY -u ANTHROPIC_AUTH_TOKEN claude auth status` 本次输出 `loggedIn: true` + `authMethod: "claude.ai"`，说明底层 claude.ai 订阅登录仍然有效；要判断真实登录方式，先把 env 覆盖摘掉再查，不要只看默认的 `claude auth status`。

**为什么**：`claude auth status` 报的是**当前进程实际生效**的鉴权方式；`ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN` 这类 env 会覆盖或遮蔽已保存的 claude.ai 登录。`env -u` 只对这一次子进程生效，不改 settings、不注销账号，适合在配置网关/第二启动器后做无副作用的回归检查。

**证据（本会话切片，命令 ↔ 结果）**：
- `command -v claude` → `/Users/zodyne/.local/bin/claude`。
- `env -u ANTHROPIC_API_KEY -u ANTHROPIC_AUTH_TOKEN -u ANTHRO... claude auth status` → `{ "loggedIn": true, "authMethod": "claude.ai", ... }`（切片把 env 列表和 JSON 尾部截断；可见字段是 `loggedIn` 与 `authMethod`）。

**边界 / 反例**：
- 单次观测：只验证了“摘掉 env 后 `authMethod` 是 `claude.ai`”；**没有**采集带 env 时的同一输出，所以不能量化 env 覆盖前后到底差在哪。
- 这条只证明底层 claude.ai 登录存在，不证明网关 key 正确、也不证明没有 `apiKeyHelper` 等其它鉴权机制在生效。
- `env -u` 只影响当前命令；不要在结论里写成“已修改全局登录状态”。
- `claude auth status` 的字段和输出格式可能随版本变化，识别时以 `loggedIn` / `authMethod` 为准。

**失败信号（未来命中即该想起本条）**：`claude auth status` 显示 API key / 网关鉴权，就断言“claude.ai 订阅登录没了”；或配置第二启动器后不确定原来的订阅登录是否还在。

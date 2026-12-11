---
id: claude-mcp-get-status-authority
type: lesson
status: candidate
scope: global
domain: mcp
tags: [mcp, claude-code, oauth, status, diagnostics, craft]
triggers:
  - "怀疑某个 MCP server 没注册 / 找不到，准备 grep ~/.claude.json 或 mcp.json 就下结论"
  - "claude mcp get <name> 的 Status 显示 '! Needs authentication'，分不清是配置错还是只差授权（失败信号）"
  - "MCP 工具调不通，但配置文件里看起来已经写了这个 server"
  - "要给 HTTP MCP（Craft 这类）补一次 OAuth 登录，不确定 claude 里该跑哪条命令"
  - "grep 配置文件得到『没有这个 connector』，而 claude mcp get 报 Scope: User config（失败信号：两条通道结论相反）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [claude-code-global-mcp-registry-claude-json, pi-mcp-adapter-global-config-path]
---

# MCP server 是否注册、为什么调不通：看 `claude mcp get` 的 Scope/Status/Type，别拿 grep 配置文件的结论代替

**主张**：判断 Claude Code 里某个 MCP server 的注册与可用状态，权威入口是 `claude mcp get <name>`：它一次打印三行关键信息——`Scope: User config (available in all your projects)`（注册范围）、`Status: ! Needs authentication`（只差授权，不是没注册）、`Type: http`（传输类型）。看到 `! Needs authentication` 时，server 已经在用户级配置里注册好了，要补的是 OAuth：`claude mcp login <name>`（help 原文：`Authenticate with an MCP server (HTTP, SSE, or claude.ai connector)`），走浏览器授权；授权完成后同一条 `claude mcp get` 变成 `Status: ✔ Connected`。

**为什么**：本会话先用脚本 grep `~/.claude.json` / `mcp.json`，输出判定 `no Craft/GitLab connector`；紧接着 `claude mcp get craft` 却报 `Scope: User config` + `Status: ! Needs authentication`。也就是说，"配置文件里 grep 不到"和"没注册"是两件事——前者的结论会把人引向"重新添加 server"，而真正缺的只是一次登录。`Status` 这一行还把"注册缺失"和"未授权"分开了：`! Needs authentication` 永远不该被读成"配置错了"。登录本身是交互式的（本会话为此单开了一个 Rex 窗口跑授权，浏览器被拉起），无头环境里它不会自动完成。

**证据（切片命令 ↔ 结果）**：

1. 配置探测（grep 路线）：
   `python3 - <<'PY' ... for p in (h/'.claude.json', h/'.config...` → `.claude.json top-level craft http mcp.craft.do mcp.json : no Craft/GitLab connector`。
2. 同一天 `claude mcp get craft`（结论相反）：
   `Scope: User config (available in all your projects)`
   `Status: ! Needs authentication`
   `Type: http`。
3. 授权入口由 CLI 自述：
   `claude mcp login --help` → `Usage: claude mcp login [options] <name>` / `Authenticate with an MCP server (HTTP, SSE, or claude.ai connector)`。
4. 授权完成后复测（同一 `claude mcp get` 调用）：
   `Craft Status: ✔ Connected  GitLab no authenticated CLI session yet`。

**边界 / 反例**：

- 本条不断言 user-scope server 具体落在哪个文件（本会话 grep `.claude.json` / `mcp.json` 都没找到，位置未查明）；只主张"用 `claude mcp get` 查，不要用 grep 结果下否定结论"。
- `Status: ✔ Connected` 只说明授权通了，不等于某个具体工具调用一定成功（参数/权限仍可能错）；反过来 `! Needs authentication` 也不是网络故障。
- `claude mcp login` 要开浏览器，无人值守会话里必须给它一个能交互的窗口（本会话用的是 Rex `--keep-open` 窗格），别在纯 `-p` 流程里干等 stdin。
- 会话里 GitLab 一侧的对照是 `glab auth status` 报 `no authenticated CLI session yet`，但 `glab api <完整 endpoint>` 认证成功——跨工具时"status 子命令"的可信度要各自验证，本条只覆盖 `claude mcp get`。

**失败信号（未来命中即该想起本条）**：

- 你正准备说"这个 MCP server 没配"，证据只有 `grep -i craft ~/.claude.json` 的空结果。
- `claude mcp get` 明明打印了 `Scope: User config`，你却在找"怎么重新 add 一个 server"。
- 看到 `! Needs authentication` 就去改 `mcpServers` 配置，而不是跑 `claude mcp login`。

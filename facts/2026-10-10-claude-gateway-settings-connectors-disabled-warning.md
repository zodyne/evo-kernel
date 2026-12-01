---
id: claude-gateway-settings-connectors-disabled-warning
type: fact
status: validated
scope: global
domain: claude-code
tags: [claude-code, settings-json, gateway, auth, stderr]
triggers:
  - "claude -p --settings <网关配置> 的 stderr 出现 ⚠ claude.ai connectors are disabled because ANTHROPIC_API_KEY or another auth…"
  - "给 Claude Code 配了自定义 ANTHROPIC_BASE_URL/密钥后，看到这条警告以为配置失败（失败信号）"
  - "headless claude 探针 stderr 有警告但命令 exit 0，拿不准要不要排"
  - "要判断 Claude Code 这一跑到底算成功还是失败（有 stderr 警告时）"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0048ddfb-3703-45d6-9a0f-af339ce63e92
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [claude-code-nanoradar-gateway-settings, headless-claude-ultracode-via-settings-only]
---

# 主张

用自定义 settings 把 Claude Code 指向第三方网关（settings 里带 `ANTHROPIC_BASE_URL` + token/api key）后，headless 启动的 stderr 会固定打出 `⚠ claude.ai connectors are disabled because ANTHROPIC_API_KEY or another auth…`。这是「本实例改走 API key/token 认证、不再使用 claude.ai 连接器」的**预期提示**，不是失败：同一次命令 `exit 0`，子代理（Explore）也能正常返回结果。判断探针成败看 exit code / 返回 JSON，不要被这条 stderr 警告带偏。

# 证据（本会话切片，命令 ↔ 结果）

- 两次探针命令的结果里都出现该警告：`router log lines before: 57578  STDERR: ⚠ claude.ai connectors are disabled because ANTHROPIC_API_KEY or another auth…`；以及 `https://nanoradar.tail7a2064.ts.net  STDERR: ⚠ claude.ai connectors are disabled because ANTHROPIC_API_KEY or another au…`。
- 同一次命令拿到正常结果：`exit 0 result: The Explore subagent returned three file names from /private/tmp: - 1d72d5b7a11e85bfe7d5ea1d71095799…`。

# 边界 / 反例

- 切片里警告文案是截断的（结尾未完整捕获）；本条只保证「这串前缀出现 ≠ 失败」这一结论。
- 本会话的配置是 nanoradar 网关 + deepseek-v4-flash 一类组合；未验证不设 key/走 claude.ai 登录时该警告是否消失，也未逐版本核对文案。
- 不能反过来用「没有这条警告」证明走了 claude.ai 登录——本会话没有做该对照。

# 失败信号（未来命中即该想起本条）

headless claude 探针 stderr 出现 `claude.ai connectors are disabled`，第一反应是去查配置/认证——先看 exit code 与结果体，这条警告与失败不同义。

---
id: gateway-models-list-is-not-session-model
type: lesson
status: candidate
scope: global
domain: llm-routing
tags: [v1-models, claude-code, model-identity, gateway, env]
triggers:
  - "用户问『你是什么模型 / 检查你的模型版本』，准备用网关 /v1/models 的返回作答"
  - "curl \"$ANTHROPIC_BASE_URL/v1/models\" 返回的首条 id（如 deepseek-chat）与系统提示里的模型名不一致（失败信号：把清单当成当前路由模型）"
  - "要判定某次 Claude Code / harness 会话实际跑的是哪个模型，手上只有网关端点和 key"
  - "把 /v1/models 列出的通用别名（deepseek-chat 之类）当成会话真实模型名写进结论或报告"
  - "自查模型身份时只看了网关返回，没核对 harness 注入的 model 行与 ANTHROPIC_DEFAULT_*_MODEL（失败信号）"
created: 2026-10-18
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ec488088-7c90-40ce-a691-0ed8fd8b4ea2
last_verified: 2026-10-18
superseded_by: null
schema_version: 1
related: [gateway-unauth-models-404-not-missing-endpoint, claude-router-per-session-routing-audit-via-log, claude-settings-model-name-two-places]
---

# 网关 `/v1/models` 的清单不是「当前会话用的模型」

**主张**：`$ANTHROPIC_BASE_URL/v1/models` 返回的是网关侧的**可用模型目录**（含 `deepseek-chat` 这类通用/别名 id），它不携带「本次会话实际路由到哪个模型」的信息；据此回答「你现在是什么模型」会把目录条目误当成会话状态。会话模型应从 harness 注入的 model 名 + `ANTHROPIC_DEFAULT_{OPUS,SONNET,HAIKU}_MODEL` 这类环境变量取，再用模型名反查 `~/.claude/settings.json` / `settings.local.json` 交叉确认。

**证据（本会话命令 ↔ 结果）**：

- `curl -sS --max-time 6 -H "Authorization: Bearer $ANTHROPIC_API_KEY" "$ANTHROPIC_BASE_URL/v1/models" | head -c 1500` → 返回 `{"data":[{"id":"deepseek-chat","object":"model","created":1626777600,"owned_by":"deepseek","supported_endpoint_types":[…]…`（清单首条是 `deepseek-chat`）。
- `grep -rls "deepseek-v4-flash" ~/.claude/settings.local.json ~/.claude/settings.json "/Library/Application Support/ClaudeCode" 2>/dev/null; echo "---"` → 命中 `/Users/zodyne/.claude/settings.json` 与 `/Users/zodyne/.claude/settings.local.json`。
- 末条 assistant 结论：本会话模型是 `deepseek-v4-flash`（harness 注入的模型名，也是发给网关的请求模型名），`ANTHROPIC_DEFAULT_OPUS_MODEL` / `_SONNET_MODEL` / `_HAIKU_MODEL` 全部指向同一个 deepseek v4 flash 模型。

即：清单里可读到的 `deepseek-chat` 与会话真实模型名 `deepseek-v4-flash` 并不是同一个字符串，前者不能回答后者的问题。

**边界 / 反例**：

- 该次 curl 用 `head -c 1500` 截断了响应，**没有**核对完整清单里是否也列有 `deepseek-v4-flash`；本条只主张「首条/可见条目 ≠ 当前会话模型」，不主张「清单里一定没有实际模型」。
- 只实测了这一台机器上的一个网关（Claude Code 经自定义 `ANTHROPIC_BASE_URL`）；不同网关可能让 `/v1/models` 反映默认路由，但仍不能反映**按会话**路由的结果。
- grep 中 `/Library/Application Support/ClaudeCode` 因 `2>/dev/null` 吞掉了错误输出，未区分「无匹配」与「目录不存在」，故本条不用它作「配置不在该目录」的证据。
- 反过来，`ANTHROPIC_DEFAULT_*_MODEL` 也只是配置声明；若存在按会话路由（router 层改写），仍需请求级日志佐证实际后端。

**失败信号（未来命中即该想起本条）**：查「我在用什么模型」时，把 `/v1/models` 的某一个 id 直接写成答案 → 停下来，先读 harness 注入的 model 行与 `ANTHROPIC_DEFAULT_*_MODEL`，两者不一致时以「实际发出的请求模型名」为准并说明口径。

---
id: claude-settings-model-name-two-places
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, settings-json, model-config, anthropic-default-sonnet-model, model-settings, effort-level]
triggers:
  - '改 Claude Code 全局默认 sonnet 模型（如 claude-sonnet-5 → claude-sonnet-5-5）'
  - '只改了 ~/.claude/settings.json 的 env.ANTHROPIC_DEFAULT_SONNET_MODEL 之后，effortLevel 等 per-model 设置疑似没生效（失败信号：modelSettings 的键还是旧模型名）'
  - '核对 Claude Code 当前默认模型配置时，发现 env 与 modelSettings 两处出现不一致的模型 id（失败信号）'
  - '在 ~/.claude/settings.json 里只找到一处模型名就以为改完了'
  - '改完 Claude Code 配置需要一条不重启会话就能静态核对的命令'
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e7cc407e-c7a0-4c85-ad69-4898c97d5f88
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [claude-model-slash-command-global-default]
---

# Claude Code 的 sonnet 模型名在 ~/.claude/settings.json 里有两处，换版本要同步改

**主张**：`~/.claude/settings.json` 中 sonnet 模型 id 出现在两处——`env.ANTHROPIC_DEFAULT_SONNET_MODEL` 的值，以及 `modelSettings` 对象中按模型名索引的键。换 sonnet 版本（如 `claude-sonnet-5` → `claude-sonnet-5-5`）时必须两处同步改，改完用 `jq` 静态校验。

**为什么**：`env.ANTHROPIC_DEFAULT_SONNET_MODEL` 决定 sonnet 别名实际调用的模型；`modelSettings` 的键就是模型 id，per-model 设置（如 `effortLevel: "high"`）挂在键上。只改 env 不改键，per-model 配置就留在旧模型名下——文件仍是合法 JSON，不会报错，问题只能靠核对两处 id 是否一致发现。

**证据（session:e7cc407e 切片）**：

- 写/改文件：`/Users/zodyne/.claude/settings.json`
- 校验命令与结果：
  `jq empty ~/.claude/settings.json && echo "JSON OK" && jq -r '.env.ANTHROPIC_DEFAULT_SONNET_MODEL, .modelSettings' ~/.claude/settings.json`
  → `JSON OK claude-sonnet-5-5 {   "claude-sonnet-5-5": {     "effortLevel": "high"   },   "claude-opus-5-5": ...`
  （同一次输出里 `.env.ANTHROPIC_DEFAULT_SONNET_MODEL` 与 `.modelSettings` 的键都是 `claude-sonnet-5-5`，即同一模型 id 出现在两处。）
- 末条 assistant 记录本次两处改动：`env.ANTHROPIC_DEFAULT_SONNET_MODEL`: `claude-sonnet-5` → `claude-sonnet-5-5`；`modelSettings` 的 key 同步 `claude-sonnet-5` → `claude-sonnet-5-5`，`effortLevel: high` 保留。

**修法**：

- 用一条命令同时核两处：
  `jq -r '.env.ANTHROPIC_DEFAULT_SONNET_MODEL, (.modelSettings | keys[])' ~/.claude/settings.json`
- 改完先 `jq empty` 确认 JSON 合法，再确认 env 值与 modelSettings 里对应的键一致。

**边界 / 反例**：

- 本切片只有「两处都改、jq 通过」的正例，没有「只改一处」的实测后果；上面静默失配的机制是从 `modelSettings` 按模型名索引这一在切片输出里可见的结构推出的，不是本会话实测的失败。
- 本条只覆盖 sonnet；opus/其他别名是否同样有第二处、以及是否存在别的覆盖点，换模型前应同样 grep 模型名核对，不要直接外推。
- 运行中会话是否立即采用新配置属于生效时机问题，本会话证据不涉及。

**失败信号（未来命中即该想起本条）**：

- `env.ANTHROPIC_DEFAULT_SONNET_MODEL` 的值与 `modelSettings` 中 sonnet 相关键的模型名不一致。
- 在 `~/.claude/settings.json` 里只找到一处模型名、就认为换版本工作已结束。
- 换了默认模型后 per-model 设置（effortLevel 等）行为没有跟着变。

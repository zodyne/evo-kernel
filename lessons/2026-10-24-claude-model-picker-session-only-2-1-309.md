---
id: claude-model-picker-session-only-2-1-309
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, model-picker, settings-json, version-boundary]
triggers:
  - "Claude Code 2.1.309 用 /model 切模型后，会不会改 ~/.claude/settings.json 全局默认"
  - "看到 'Set model to ... for this session only'，想确认是否只影响当前会话"
  - "按旧版 'saved as your default' 推断 /model 会持久化（失败信号：版本行为已变）"
  - "同一台机器多会话切模型，担心全局默认互相覆盖（先确认版本）"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f97d1200-9c8a-416a-9900-a64aa7612d93
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [claude-model-slash-command-global-default]
---

# Claude Code 2.1.309 的 /model 选择器是会话级，不再提示 saved as default

**主张**：Claude Code 2.1.309 的 `/model` 交互选择器是**会话级**的：选中后提示 `Set model to gpt-6-sol for this session only`；同一次切换后，用户级 `~/.claude/settings.json` 的 mtime 仍是切换前的 `10-23 16:03`（切换发生在 `21:12–21:15` 本地），没有被这次 `/model` 改写。不要把 2.1.277 的 `saved as your default` 行为直接套到 2.1.309；判断某个版本是否持久化，先看该版本的 picker 提示和 `settings.json` mtime。

**为什么**：`/model` 的持久化范围是版本相关的行为。旧条目记录的是 2.1.277 的 `saved as your default` 行为；2.1.309 的提示已经变成 `for this session only`，且用户级 settings 没被写。继续按旧结论排查，会把「会话级切换」误判成「全局默认漂移」。

**证据（切片命令 ↔ 结果）**：
- `date -u +%H:%M:%S; tmux capture-pane ...` → `13:15:43 ❯ /model ⎿ Set model to gpt-6-sol for this session only`（UTC 13:15 = 本地 21:15）。
- `stat -f '%Sm %N' -t '%m-%d %H:%M' ~/.claude/settings.json ~/.claude.json; date '+now: %m-%d %H:%M'` → `10-23 16:03 /Users/zodyne/.claude/settings.json` 与 `10-23 21:21 /Users/zodyne/.claude...`（用户级 settings 停在 16:03；21:21 变动的是另一个文件 `~/.claude.json`）。
- 版本来源：`claude --version` → `2.1.309 (Claude Code)`。

**边界 / 反例**：
- 只观测了 2.1.309 的一次 `/model` 选择器切换；没有检查 `~/.config/claude-ds/settings.json` 这类自定义 `--settings` 文件是否被写，因此结论只覆盖「用户级 `~/.claude/settings.json` 未被改写」。
- mtime 精度只到分钟，且 `~/.claude/settings.json` 可能被其他进程改过；本条的依据是「21:15 切换后它仍是 16:03」，不是「它从未被改过」。
- 不否定旧条目在 2.1.277 上的观测；这是版本边界，不是对旧结论的全面反驳。`/model <name>`（带参数直接敲）的行为也未在本会话验证。

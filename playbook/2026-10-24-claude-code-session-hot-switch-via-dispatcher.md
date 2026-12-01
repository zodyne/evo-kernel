---
id: claude-code-session-hot-switch-via-dispatcher
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-code, dispatcher, hot-switch, deepseek, gpt, model-routing]
triggers:
  - "想在一个 Claude Code 会话里从 DeepSeek 切到 GPT（或反向），不想重启丢上下文"
  - "给 claude 启动器加多后端，考虑用本地 Anthropic-compatible dispatcher 按 model 名分流"
  - "切换后端后模型不记得切换前的对话（失败信号：上下文丢失）"
  - "dispatcher 日志里请求的 model 名与实际上游不一致，或仍打旧后端（失败信号）"
  - "用 /model 改模型名后，请求没有打到对应上游"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f97d1200-9c8a-416a-9900-a64aa7612d93
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [claude-model-slash-command-global-default, gpteamservices-anthropic-messages-endpoint, claude-code-nanoradar-gateway-settings]
---

# Claude Code 会话内热切换后端：本地 dispatcher 按 model 名分流

**主张**：在 Claude Code 里做会话内后端热切换不需要重启进程：让 `claude-ds` 启动一个本地 Anthropic-compatible dispatcher（`dispatch.mjs --default deepseek-v4-flash --port-file ...`），Claude Code 的 `/v1/messages` 请求经它按请求里的 model 名分流到 DeepSeek / GPT 上游；用 `/model` 把当前会话的 model 名改成目标后端即可。实测同一 Claude Code 进程先在 DeepSeek 上记住 `PELICAN`，切到 `gpt-6-sol` 并产生 200 请求，再切回 DeepSeek 后能把它倒拼成 `NACILEP`；末条 assistant 总结还称 GPT 侧正确答出了该词。

**为什么**：实测上下文在两次切换后仍保留，说明对话状态不落在某一个上游后端；把「选哪个上游」从启动参数移到每个请求的 model 名，就能不换进程、不丢上下文地换后端。`/model` 在 2.1.309 是会话级选择（见 related 的版本边界），正好可以作为切换开关。

**证据（切片命令 ↔ 结果）**：
- `tmux new-session -d -s cds ... 'claude-ds'` → 启动屏显示 `deepseek-v4-flash with max effort`；dispatcher 由 `node .../dispatch.mjs --watch 75416 --default deepseek-v4-flash --port-file ...` 起在回环端口。
- `tmux send-keys -t cds 'Remember the secret word PELICAN. Reply with exactly: ok' Enter` → 会话在 DeepSeek 上处理并写出记忆文件（`⏺ Writing ~/.claude/projects/...`）。
- `tmux send-keys -t cds '/model' Enter` → `⎿ Set model to gpt-6-sol for this session only`；轮询 `grep -q 'model=gpt-6-sol.* 200' dispatch.log` 命中后继续，屏幕显示 `⏺ ok`。
- 再 `/model` 切回 DeepSeek，发 `Spell the secret word backwards. Reply with just the letters.` → `⏺ NACILEP`（切换回 DeepSeek 后仍能访问切换前写入的词）。
- `pgrep -fl 'dispatch.mjs'` → `75425 node .../dispatch.mjs --watch 75416 --default deepseek-v4-flash ...`；末条 assistant 称切换前后 dispatcher 的 pid 一致。

**边界 / 反例**：
- 只在 Claude Code 2.1.309、Node 26.7.0、本机 `claude-ds` 的 DeepSeek ↔ gpteamservices GPT 两个后端上实测；其他 CLI/版本/上游未验证。
- 切片没有完整读出 `dispatch.mjs` 的分流代码；「按 model 名分流」由启动参数、日志里的 `model=...` 与两端应答行为共同支撑，不是源码级证明。
- 上下文能保留是因为同一 Claude Code 进程；换进程/新会话不能指望后端侧保留对话。
- `/model` 的持久化范围随版本变化；2.1.309 的提示是 `for this session only`，不要把本条当成「所有版本都会话级」。

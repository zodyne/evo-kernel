---
id: claude-code-scratch-memory-cleanup
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, test-hygiene, memory, scratch, cleanup]
triggers:
  - "跑完 Claude Code 交互测试后要清掉临时 cwd 的会话残留"
  - "在 ~/.claude/projects/<cwd-slug>/ 下看到测试写入的 memory/MEMORY.md / memory/<topic>.md"
  - "清理测试残留时不确定该删哪些文件（失败信号：想整目录 rm -rf）"
  - "测试用的 scratch 项目目录被复用，旧记忆仍被 recall（失败信号）"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f97d1200-9c8a-416a-9900-a64aa7612d93
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [claude-session-artifacts-locate-stray-script]
---

# 一次性 Claude Code 交互测试会留 session jsonl + memory 文件，收尾按目录清理

**主张**：在一次性 scratch cwd 里跑 Claude Code 交互测试、并让模型记住一个词时，会在 `~/.claude/projects/<cwd-slug>/` 下留下三类文件：`<session-id>.jsonl`、`memory/MEMORY.md`、以及模型按任务写入的 `memory/<topic>.md`（本例 `memory/secret-word-pelican.md`）。本例该目录只有这 3 个文件，测试收尾按目录删除即可；不要为了清一个测试会话去动整个 `~/.claude/projects/`。

**为什么**：交互测试让模型「记住」一个词时，Claude Code 会把它写进该项目的 memory 目录（切片里屏幕出现 `recalled 1 memory, wrote 2 me...`，随后 `find` 列出两个 memory 文件）。这些是测试产物，不是用户知识；留在项目 slug 下可能被后续同目录会话 recall。

**证据（切片命令 ↔ 结果）**：
- 交互会话屏幕：`⏺ Writing ~/.claude/projects/-private-tmp-claude-501--Users-z...`；随后 `Thought for 30s, read 1 file, recalled 1 memory, wrote 2 me...`。
- `d=~/.claude/projects/-private-tmp-claude-501--Users-zodyne-f97d1200-9c8a-416a-9900-a64aa7612d93-scratchpad; find "$d" -type f | sed "s#$d/##"` → `62a0487a-2d32-4aa0-999c-7c126e932259.jsonl`、`memory/secret-word-pelican.md`、`memory/MEMORY.md`。
- 同一命令末尾：`--- removing (only the 3 files...`，说明清理范围就是这 3 个文件。

**边界 / 反例**：
- 只观察了一个 scratch 项目、一次交互测试；不同 Claude Code 版本/是否启用 memory 可能写出不同的文件集合，清理前先 `find` 核对，不要照抄文件名。
- 这不是「所有 Claude Code 项目都会有 memory/」的断言；只有模型执行了记忆写入时才有。
- 删除 session jsonl 会丢失该测试会话的 transcript；如果要保留证据，先复制再删。不要碰非 scratch 的真实项目目录。

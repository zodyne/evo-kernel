---
id: evo-slice-requires-session-jsonl
type: lesson
status: candidate
scope: project:evo-kernel
domain: evo-kernel
tags: [evo-slice, cli-usage, fail-open, reflector, session]
triggers:
  - "用 evo slice 拉会话硬证据，手上只有 session_id，直接把它当位置参数传"
  - "evo slice 只打印 `usage: evo slice --session <jsonl> [--ids <session_id>]`，没有任何切片内容（失败信号）"
  - "脚本/后台 Reflector 按退出码判断 evo slice 是否成功（用法误用也是 exit 0，会被当成切片成功但 0 条证据）"
  - "要按会话蒸馏，但不知道 --session 要的是 jsonl 路径、--ids 又是什么"
created: 2026-09-18
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3a0-29e6-73b1-bdd8-c2e9d09f8226
last_verified: 2026-09-18
superseded_by: null
schema_version: 1
related: [research-only-session-empty-slice-zero-distill, evo-slice-normalize-toolname-case-and-path-field]
---

# `evo slice` 的会话数据源是 `--session <jsonl>`，裸传 session id 只会打印 usage

**主张**：`evo slice` 不接受把 session id 当位置参数。正确形式是 `evo slice --session <jsonl 路径> [--ids <session_id>]`；写成 `evo slice <session_id>` 不报错也不切片，只打印 `usage: evo slice --session <jsonl> [--ids <session_id>]`。

**为什么**：`--session` 指向**会话 transcript 文件**（pi 在 `~/.pi/agent/sessions/.../*.jsonl`，Claude 在 `~/.claude/projects/...`），是切片的真正数据源；`--ids` 只是可选的 session id 过滤位。两者混用时命令拿不到数据源，只能回落到 usage。而 evo 是 fail-open 契约（除 doctor 外所有命令所有路径 exit 0），该误用不会给出非零退出码——脚本或后台驱动若按退出码判断，会把"用法错误"记成"切片成功但 0 条证据"，与"该会话本来就没有硬证据"混为一谈。

**做法**
- 先拿到 jsonl 绝对路径（会话目录按 id 前缀 `ls`/`find`，或从 session 登记/`mdfind` 找），再 `evo slice --session <path> --ids <session_id>`；
- 验收看输出里有没有 `# 硬证据切片` / `## 命令 ↔ 结果`（及 `injected:` / `agentic-picked:` 头），不要只看退出码。

**边界/反例**
- 与 `research-only-session-empty-slice-zero-distill` 区分：那条是命令跑通、切片头正常但"命令 ↔ 结果（0 条）"；本条是参数层就停了，连切片头都不会出现。
- 手头只有 session id 时不要直接扔给 slice；先定位 jsonl。若会话登记里只有 id，可到会话目录扫文件名前缀。

**证据（session 01a0b3a0 切片，命令 ↔ 结果）**
- `cd /Users/zodyne/Dev/evo-kernel && evo slice 01a0b320-f54d-7528-b53f-009d31ed83ce 2>&1 | head -40` → 输出恰为 `usage: evo slice --session <jsonl> [--ids <session_id>]`，无任何切片内容。
- 切片未记录该命令的退出码；按 evo 自述契约（I1：除 doctor 外所有命令所有路径 exit 0）该误用同样 exit 0，故不能用退出码兜底。

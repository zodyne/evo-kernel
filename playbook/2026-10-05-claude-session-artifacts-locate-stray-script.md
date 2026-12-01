---
id: claude-session-artifacts-locate-stray-script
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-code, session, scratchpad, transcript, tmpdir, forensics]
triggers:
  - "机器上有个陌生的 python/脚本进程，要查它是哪个 Claude Code 会话起的、在算什么"
  - "想找某个 Claude Code 会话跑过的一次性脚本，手上只有会话 id"
  - "看到 /private/tmp/claude-501/<cwd-slug>/<session-id>/ 这层目录，不确定 scratchpad / tasks 是什么"
  - "要读另一个 Claude Code 会话的完整 transcript（~/.claude/projects/<cwd-slug>/<session-id>.jsonl）"
  - "排查出的进程/脚本需要归属到具体会话（失败信号：只有 pid，说不清谁起的）"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e17ce4a9-4862-4ecc-ac4a-b67f2682237a
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [claude-code-bash-timeout-background-task-output-path, claude-live-session-detection, live-session-transcript-snapshot-not-final]
---

# 另一个 Claude Code 会话的一次性脚本与上下文：`/private/tmp/claude-501/<cwd-slug>/<session-id>/` 与 `~/.claude/projects/<cwd-slug>/<session-id>.jsonl`

**主张**：Claude Code 把每个会话的临时产物放在 `/private/tmp/claude-501/<cwd-slug>/<session-id>/` 下——`scratchpad/` 是该会话的一次性脚本（旁边有 `__pycache__`），`tasks/<task-id>.output` 是后台任务的进度记录；该会话的完整 transcript 在 `~/.claude/projects/<cwd-slug>/<session-id>.jsonl`。两处用**同一对 key**（`<cwd-slug>` = 会话启动目录的 path-with-dashes 形式，`<session-id>` = 会话文件名）。要查「某个陌生进程/脚本是谁在跑、在算什么」，就按 mtime 在 scratchpad 里找最近写的脚本，再解析同一 session-id 的 transcript 确认它启动了什么。

**证据（本会话切片，命令 ↔ 结果）**：
- `ls -la /private/tmp/claude-501/-Users-zodyne-Dev-suc221-pointcloud-2-0/f79edd26-a6fa-481c-8983-0b579151bd81/scratchpad/` → 目录存在，含 `__pycache__` 与一个 1829B 的 `.py`（`drwxr-xr-x@ 7 zodyne wheel 224 Sep 22 11:21 __pycache__`）。
- 同一目录 `ls -lat | head -15` → `-rw-r--r--@ 1 zodyne wheel 2194 Sep 22 14:23 pregate.py`（按 mtime 直接拿到最近改动的脚本）。
- `T=~/.claude/projects/-Users-zodyne-Dev-suc221-pointcloud-2-0/f79edd26-a6fa-481c-8983-0b579151bd81.jsonl; ls -la $T` → `-rw-------@ 1 zodyne staff 11268014 Sep 22 14:27 …/f79edd26-….jsonl`（slug 与 session-id 和上一条路径逐段对应）。
- 用 python 逐行解析该 jsonl → `total lines 2458`，首条时间戳 `2026-09-22T06:24:32.661Z`（文件可解析、可做时间线）。
- `tasks/bife7qrrz.output` → `14:27:38  output=       0  journal=       8` / `14:28:03  output=       0  journal=       8`（该会话后台任务的进度行，两次读数 `output` 都是 0 ⇒ 当时没有 stdout 产出）。

**为什么**：`<cwd-slug>` 与 `<session-id>` 把 tmp 临时产物、后台任务输出和会话 transcript 三处缝在一起，所以可以从一个陌生 PID/脚本反向走到它的会话上下文（也能正向从会话 id 找到它写过哪些一次性脚本），不必靠猜或翻全盘。

**边界 / 反例**：
- 本切片里 `ps` 的父进程链输出被截断，「PID 80207 → 该 Claude 会话的 bash」这一步的原始命令行证据在切片中看不到（只有末条 assistant 的结论断言）；本条只对「路径存在、内容与 mtime 可读」负责，PID→会话的归属要自己复验。
- `claude-501` 前缀对应当前 uid（本机 501）；换用户/机器要按实际 uid 与系统 tmp 目录前缀调整。
- 这些目录属 Claude Code 内部实现，升版可能失效（同布局依赖见 related 三条）。
- `tasks/*.output` 里 `journal=` 字段的含义本切片未验证（两次读数都是 8），只把 `output= 0` 当「当时无 stdout 产出」的证据用。
- 被分析的会话可能仍在跑，transcript 是飞行中快照，读数结论要标时点（见 `live-session-transcript-snapshot-not-final`）。

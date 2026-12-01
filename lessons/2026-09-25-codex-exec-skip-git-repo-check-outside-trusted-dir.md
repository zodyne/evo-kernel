---
id: codex-exec-skip-git-repo-check-outside-trusted-dir
type: lesson
status: candidate
scope: global
domain: codex-cli
tags: [codex, codex-exec, trusted-directory, git-repo-check]
triggers:
  - "codex exec 在 /tmp 或 scratchpad 等非 git 目录启动即被拒（失败信号）"
  - "报 Not inside a trusted directory and --skip-git-repo-check was not specified"
  - "想无人值守地在非仓库目录里跑 codex exec"
  - "codex exec 输出里先出现 Reading additional input from stdin... 再拒绝运行"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# 非 git/非受信目录跑 `codex exec` 要加 `--skip-git-repo-check`

**主张**：`codex exec` 在非 git 仓库/非受信目录里会拒绝运行，报 `Not inside a trusted directory and --skip-git-repo-check was not specified.`；要在 scratch 目录做探针，必须显式加 `--skip-git-repo-check`，或把工作目录换成 git repo。

## 证据（命令 ↔ 结果）

- 在 `/private/tmp/claude-501/.../scratchpad` 下跑 `codex exec` →
  `Reading additional input from stdin... Not inside a trusted directory and --skip-git-repo-check was not specified. Shell…`（切片在此截断）
- 同会话后续多次 `codex exec` 在同一 scratchpad workdir 下打印 `OpenAI Codex v0.156.1 -------- workdir: /private/tmp/…`，即失败后得以继续执行。

## 边界

- 报错原句直接给出解法 flag；不要把这条读成「codex 完全不能在 /tmp 跑」。
- `Reading additional input from stdin...` 先出现不代表必失败，本会话它是拒绝前的前置输出，证据不足以单独成条。

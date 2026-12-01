---
id: claude-code-classifier-request-in-debug-log
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, auto-mode, classifier, debug-log, model-attribution, forensics]
triggers:
  - "要核对 Claude Code auto 权限分类器某次工具调用实际用的是哪个模型（请求级，而非总量）"
  - "router/网关日志里只看到按模型聚合的调用量，分不清哪些来自权限分类器（失败信号）"
  - "怀疑分类器实跑的模型与主模型或预期不一致，想拿逐次证据"
  - "想查 ~/.claude/debug/ 里有没有分类请求记录、latest 指向谁"
  - "只靠 env / settings.json 断言分类器走哪个模型，需要一个能不依赖配置推断的取数口径"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a89da945-5370-4f23-8fff-a1d670730afa
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [claude-auto-mode-classifier-uses-own-model, claude-router-per-session-routing-audit-via-log]
---

# auto 权限分类的请求级证据在 `~/.claude/debug/latest` 的 `classifier_request_started` 行里

**主张**：Claude Code 的 auto 权限分类每次调用都会在自己的 debug 日志里留一条
`classifier_request_started` 记录，字段含 `reqId=` / `tool=` / `model=`。要回答「这次工具调用
的分类到底用了哪个模型」，直接在 `~/.claude/debug/latest` 上抓这个事件即可；
router / 网关日志只能给「按模型的总量」，区分不出哪些调用是分类器打的，不能替代这条请求级证据。

**证据（切片命令 ↔ 结果）**：

- 命令（切片命令 9）：`D=~/.claude/debug/latest` →
  `rg -o 'classifier_request_started[^\n]{0,120}' "$D" | tail -5`（输出标题自述「分类器实跑证据」）
- 结果：`classifier_request_started reqId=03254646-983f-4458-bc62-2af65866afe6 tool=Bash model=deepsee…`
  —— 一条分类请求带 `reqId`（可与会话内单次调用对上）、`tool=Bash`（被分类的工具）、
  `model=…`（实跑模型，切片在此截断）。
- 旁证（切片命令 8）：`ls -lat ~/.claude/debug/` 列出按会话落盘的 debug 文件（约 35KB/份），
  说明 `latest` 指向最近一份会话日志，跨会话核对需按文件时间挑。

**判据 / 做法**：

1. 要归因「分类器花了谁的额度」，用 `rg -o 'classifier_request_started[^\n]*' ~/.claude/debug/latest`
   读 `model=` 字段，而不是从 env / settings.json 推断（相关条目已实测
   `CLAUDE_CODE_AUTO_MODE_MODEL` 在 CLI 2.1.277 无效）。
2. `tool=` 字段能把分类流量绑到具体工具调用上；只做总量统计时做不到这一点。
3. 读 `latest` 前先确认它对应的会话/时间；历史会话要按 `~/.claude/debug/` 下的文件名另挑。

**边界 / 反例**：

- 切片把 `model=` 的值截断在 `deepsee…`，**本条不据此断言分类器走的是哪家模型**，只主张
  「该日志逐条记录分类请求的 `tool=`/`model=`」这一取证路径；具体模型以完整行为准。
- 既有条目 `claude-auto-mode-classifier-uses-own-model`（human 级）主张分类固定走
  claude-sonnet-5；与本次 debug 切片并排复核时若发现 `model=` 是别的值，应按版本/环境
  给那条主张加限定，而不是直接采信任一侧。
- 未验证 debug 日志的保留时长与轮转行为；超出保留窗口的会话可能取不到。

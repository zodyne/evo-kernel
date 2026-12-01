---
id: claude-code-tool-results-recover-from-disk
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, tool-results, transcript, forensics, grep]
triggers:
  - "会话里工具输出（文档全文 / 网页正文 / 大文件读取）被截断或滚出上下文，要取回原文"
  - "要核对会话里引用过的某段原文，但它已不在当前上下文"
  - "排查 Claude Code 会话目录（~/.claude/projects/…）里都落了哪些产物"
  - "想按行号定位一段引用，却只能凭上下文复述（失败信号）"
  - "tool-results/ 下有 call_* 文件，不确定这是什么、能不能当证据用"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:09215dd4-0207-4706-aea2-fe3c981b0308
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# 滚出上下文的工具输出落在会话目录 `tool-results/` 下，可直接 grep 按行取回

**主张**：Claude Code 会把工具调用的结果落盘到该会话目录的 `tool-results/` 子目录：`~/.claude/projects/<cwd-slug>/<session-id>/tool-results/call_*`。某段工具输出被截断或滚出上下文后，不必重跑工具——直接 `grep -n` 这个文件就能按行号取回原文。

**证据（切片命令 ↔ 结果）**：

- 命令：`grep -n -i -A 12 "CLAUDE_CONFIG_DIR" /Users/zodyne/.claude/projects/-Users-zodyne/09215dd4-0207-4706-aea2-fe3c981b0308/tool-results/call_00_ET_Diz1inH`（切片把命令截到 150 字符，实际文件名比这长）
- 结果：`↳ 440:  On Windows, ~/.claude means %USERPROFILE%\.claude. To keep the home-directory files somewhere else, set [CLAU…`（切片把结果截到 120 字符）

第 440 行说明该文件里存的是一份长文档全文；这段官方文档来自更早的一次工具调用，已不在上下文里，是从落盘结果中检索回来的。

**边界**：只证明本会话目录里存在这样的工具结果文件且可 grep 回捞；未验证哪些工具 / 多长的输出会落盘、保留多久、是否每个会话都有该目录。复现时以该会话目录下实际列出的文件为准。

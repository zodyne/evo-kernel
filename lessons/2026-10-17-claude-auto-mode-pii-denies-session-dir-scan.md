---
id: claude-auto-mode-pii-denies-session-dir-scan
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, auto-mode, classifier, pii, session-dir, permission-denied]
triggers:
  - "要排查 Claude Code 会话目录 ~/.claude/projects/ 下有哪些会话或文件"
  - "命令只输出 Permission … denied by the Claude Code auto mode classifier. Reason: [PII Data Handling]（失败信号）"
  - "被分类器拒后想原样重试 ls/find 会话目录（失败信号：整条命令不执行）"
  - "已知某个会话 jsonl 路径，需要读它的内容"
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b2ad9003-85bb-4b7c-ab8d-4a9d864b56bd
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: []
---

# 批量扫 ~/.claude/projects 会被判 [PII Data Handling] 拒绝，直接读指定会话 jsonl

## 主张

Claude Code auto 模式下，批量列举/搜索 `~/.claude/projects/`（`ls -lat` 加 `find ~/.claude …`）会被分类器以 `[PII Data Handling]` 整条拒绝：`Permission for this action was denied by the Claude Code auto mode classifier. Reason: [PII Data Handling]`。这是策略拒绝，命令不执行，原样重试仍被拒；需要某个会话内容时，直接读已知的 `<session>.jsonl` 路径，不要先扫整个会话目录。

## 为什么

会话目录里是带个人信息/对话内容的 jsonl，分类器把「列举并筛选这些文件」单列成一类动作；认这个 reason 串才能把「被策略拦」与「命令/路径写错」分开，不在原样重试上浪费轮次。分析单个会话时，目标文件路径通常已由调用方给出（如 `--session <path>`），不需要目录级发现。

## 证据（切片命令 ↔ 结果）

- 命令（切片原样，尾部截断）：`echo "=== Claude Code 项目会话目录（按修改时间）==="; ls -lat ~/.claude/projects/ 2>/dev/null | head -15; echo; echo "=== 本周修改的会话文件 (10-12 之后) ==="; find ~/.claude…`
- 结果：`✗ Permission for this action was denied by the Claude Code auto mode classifier. Reason: [PII Data Handling] Listing and f…`
- 同一命令随后再次执行，仍返回同一条拒绝；两次都没有任何其它输出，说明整条命令未执行。

## 边界 / 反例

- 只验证了这条「列目录 + find 筛选会话文件」的复合命令；更窄的读取（如 `cat <已知 session>.jsonl`、只读单个 `tool-results` 文件）本次未测，不能据此说所有会话文件读取都被禁。
- reason 串与 Claude Code 版本/策略相关；识别特征是 `denied by the Claude Code auto mode classifier` 加 `Reason: [PII Data Handling]`，不要把它当稳定错误码。
- 拒绝是动作形态级的，不代表目录/文件不存在，也不代表文件不可读。

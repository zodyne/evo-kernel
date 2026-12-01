---
id: claude-code-hook-blocks-for-statement
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, hook, bash, for-loop, blocked-command]
triggers:
  - "Claude Code Bash 工具调用被拦下，结果只回显 ✗ Contains for_statement"
  - "要原样执行一条含 shell for 循环（for … do … done）的命令，担心中途被 hook 拦"
  - "命令带输出重定向（> file）却没有生成文件，先怀疑语法/权限问题（失败信号：实际是命令根本没执行）"
  - "给 agent 派『照抄执行这条命令』的任务，而命令里含 for 循环"
  - "Bash 调用被拦后想原样重发同一条含 for 循环的命令（失败信号）"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ab5b1012-be50-422a-b9b7-8e4accb23fa4
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [claude-code-classifier-blocks-python-heredoc-file-rewrite, claude-code-daemon-restart-classifier-block-hand-off, claude-auto-classifier-blocks-two-action-classes, bash-guard-block-skips-whole-command]
---

# Bash 命令含 for 循环被 hook 以 `Contains for_statement` 拦截：整条命令零执行，别当语法错或部分执行

## 主张

在本会话（Claude Code transcript 路径）的工具链里，Bash 调用若命令文本含 shell `for` 循环，会被 hook 直接拦下，
结果回显 `✗ Contains for_statement`；**命令完全不执行**——没有 stdout/stderr、重定向目标文件不会生成、`cat` 也不会跑。
它不是语法错误，也不是 auto mode classifier 那种权限驳回，而是执行前的文本规则拦截。

## 为什么

这类 hook 在命令进入 shell 之前做静态文本匹配（本例按 shell 语法节点名 `for_statement` 命中），
命中即拒绝整条命令，不存在「先跑一半」的可能。危险在于下游误判：命令是复合语句（循环 + 重定向 + `cat`），
从「没看到输出文件」只能推断出「哪一步失败」，而真实原因是最外层就没放行；
若按常规排查（查语法、查路径权限、查重定向写法）会整轮跑偏。

## 证据（切片命令 ↔ 结果，仅 1 条对照）

- 用户首条消息要求**原样不改引号**执行：
  `for f in $(ls -1 probe.log.a 2>/dev/null); do printf "%s\n" "$f" | tr "a-z" "A-Z"; done > marker-e.txt 2>&1; cat marker-e.txt`
- 工具结果：`✗ Contains for_statement`（无其他输出）。
- 末条 assistant 自述佐证零副作用："the command did **not** actually run. The Bash call was blocked by a hook with the
  message `Contains for_statement`, so no `marker-e.txt` was written and nothing was catted."

## 边界 / 反例

- 本切片里**没有**展示去掉 `for` 的等价改写是否放行，也没有标注这是 Claude Code 内置 hook 还是用户自定义 hook；
  仅有拦截消息文本与「整条未执行」这一事实可确认。
- 与 auto mode classifier 的驳回区分开：那条报 `Permission for this action was denied by the Claude Code auto mode classifier`
  或 `Blocked by classifier`（见 related 条目），可能允许「换个不可审形态再试」；本条是文本规则拦截，
  同一条命令原样重发结构上仍会被拦，应改写成不含 `for` 的等价形式（如 `printf '%s\n' probe.log.a | tr …` 或显式列出各次调用）。
- 与 pi 的 `bash-guard` 拦截同理：被拦即整条复合命令跳过，含 `rm -rf`/`mkdir` 等前置段也不会执行
  （见 `bash-guard-block-skips-whole-command`）；但触发规则和消息不同，别混用处置方式。
- 「原样重发仍被拦」「改写后放行」均为推断，本会话未做对照实验。

## 失败信号（未来命中即该想起本条）

- 工具结果只回 `✗ Contains for_statement`，命令里的重定向产物不存在，`ls` 也看不到新文件。
- 派发的任务是「照抄执行这条命令」而命令含 `for … do … done`：先确认拦截与否，不要假定已执行成功。

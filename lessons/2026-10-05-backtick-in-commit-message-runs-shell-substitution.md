---
id: backtick-in-commit-message-runs-shell-substitution
type: lesson
status: candidate
scope: global
domain: shell
tags: [shell, git, commit-message, backtick, quoting]
triggers:
  - "在 shell 里用 `git commit -m \"…\"` 写提交信息，消息里想引用反引号包起来的命令名/标识符"
  - "提交/推送命令的输出里出现 `command not found: <命令名>`，但 git 退出码仍为 0、提交照样成功（失败信号：命令替换已经执行过了）"
  - "`git log -1 --format=%B` 回读提交信息，发现要引用的命令名/标识符整段消失（失败信号）"
  - "已 push 的提交信息有误、需要修正（不能改写历史，只能补一条更正提交）"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [backtick-in-double-quoted-grep-pattern-breaks-shell, heredoc-in-and-chain, python-heredoc-nested-double-quote-syntax-error]
---

# 反引号写进 shell 传递的提交信息会先被执行：命令名被吃掉，提交却是成功的

**主张**：用 `git commit -m "…"`（外层为双引号、无保护）写提交信息时，消息里的反引号会**先被 shell 做命令替换**——
被包住的命令真的执行（本次输出 `command not found: filter-branch`），消息里那段文本被替换成空串；
而 `git commit` 与 `git push` 都**正常成功**（exit 0），所以丢字是静默的。提交信息要么走
`git commit -F - <<'EOF'`（引号 heredoc，禁止替换），要么整条消息用单引号包起来、不出现反引号。

## 证据（本会话切片，命令 ↔ 结果）

1. 一次「改 README + commit + push」的复合命令中，提交信息里用反引号引了命令名，输出：
   `ok: README 该节改为「已执行」 (eval):41: command not found: filter-branch (eval):41: command not found: filter-branch push ok`
   —— 两次命令替换都执行、都失败，提交仍 `push ok`。（`(eval):41` 是 harness 的 shell 求值行号。）
2. 回读提交信息（`git log -1 --format='%B' | head -8`）确认命令名已丢失。
3. 修正：`git commit -q -m 'docs: 更正上一条提交信息（反引号被 shell 吃掉，两处命令名丢失）…'`
   —— 已 push 的历史不动，用一条更正确认口径。

## 边界 / 反例

- 不是「反引号一律不能用」：在**加引号的 heredoc**（`<<'EOF'`）或用 `-F <文件>` 传消息时，
  反引号不会被替换。本条只针对「shell 先展开、再传给 `-m`」的写法。
- 触发与否的关键是**外层引号**：双引号内反引号触发命令替换，单引号内不触发。
  本次没有单独做「单引号 vs 双引号」的对照组，写法结论来自这次丢字事故本身。
- 命令替换**不一定报错**：反引号里的词若是本机存在的命令，会真的执行并把输出写进消息——
  `command not found` 这个失败信号只在命令名不存在时可见，不能因为没报错就当没发生。

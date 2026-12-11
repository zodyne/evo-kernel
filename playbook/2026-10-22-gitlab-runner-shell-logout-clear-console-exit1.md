---
id: gitlab-runner-shell-logout-clear-console-exit1
type: lesson
status: validated
scope: global
domain: ci-cd
tags: [gitlab-runner, shell-executor, bash-logout, clear-console, exit-code]
triggers:
  - "GitLab Runner 的 shell executor job 显示 failed，但脚本里的 pytest/测试全 passed、日志没有报错"
  - "Ubuntu runner 上 CI 作业在收尾阶段退出码 1，同一脚本用交互式 ssh 跑却成功"
  - "怀疑 ~/.bash_logout 里的 clear_console 在无 TTY 下返回 1 拖垮 set -e 的 job"
  - "shell executor 作业里出现 clear_console 退出码 1（失败信号）"
  - "想让 CI job 不执行登录 shell 的 .bash_logout 收尾脚本"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ea6c8191-f715-42ed-a8a3-ebb8741bc181
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
---

# GitLab Runner shell executor 的 job 被 `~/.bash_logout` 里的 `clear_console` 拖成 failed

**主张**：GitLab Runner 的 shell executor 用登录 shell 跑 job；job 结束时 bash 会执行
`~/.bash_logout`。Ubuntu 默认的 `.bash_logout` 在 `SHLVL=1` 时调用 `clear_console -q`，
无 TTY 时该命令返回 1；如果 job 脚本开了 `set -e`，这个收尾阶段的退出状态会把整个 job
判成 failed——即使 pytest 全过、日志里没有任何测试错误。修法是给 `clear_console`
加无 TTY 守卫（或 `|| true`）、从 `.bash_logout` 移除它，或改用非登录 shell 的 executor。

**为什么**：登录 shell 退出时 bash 会自动 source `~/.bash_logout`；`clear_console`
需要控制台，在 CI 的管道/无终端环境里失败；`set -e` 让这个非零状态传播成 job 的
退出码。于是失败发生在“脚本已经成功之后”，日志里只有正常的测试输出。

**证据（本会话命令 ↔ 结果）**
- 流水线 96 的 `unit-tests` job 513 → `status=failed`，但 job 日志里 pytest 输出正常。
- 在 runner 上直接跑：`/usr/bin/clear_console -q` → `clear_exit=1`。
- 复现收尾：`bash -c 'set -eo pipefail...'` 并 source `~/.bash_logout`（`SHLVL=1`）
  → `exit=1`。
- 备份并 patch `~/.bash_logout` 后，jobs 516/517 → `success`；后续 pipeline 98/99
  也全绿（`job 523 unit-tests ...`、`job 525 ... check succe...`）。

**边界 / 反例**
- 只影响会走登录 shell 收尾的执行方式（shell executor、手工 `bash -l`）；
  Docker executor 通常不会 source runner 用户的 `.bash_logout`。
- job 没开 `set -e` 时，`clear_console` 的 1 可能被忽略，不一定失败——所以这条
  只在“测试全过但 job failed”且日志无错时优先怀疑。
- Debian/Ubuntu 的默认 `.bash_logout` 才有这条 `clear_console`；其他发行版或
  自定义文件要按实际内容判断。
- 切片里 patch 的 `sed` 命令被截断，没显示最终写法；复现时先跑
  `bash -c 'set -e; source ~/.bash_logout; echo rc=$?'` 确认，再决定加
  `[ -t 0 ]` 守卫还是 `|| true`。

**失败信号（未来命中即该想起本条）**
- CI job 日志末尾没有报错、pytest 显示 passed，job 状态却是 failed。
- 同一脚本交互式 ssh 登录跑成功，runner 里跑就 exit 1。
- 在 `.bash_logout` 或 job 日志里看到 `clear_console`（或它返回 1）。

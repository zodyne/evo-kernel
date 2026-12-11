---
id: background-command-notification-is-not-completion
type: bullet
status: validated
scope: global
domain: harness-config
tags: [bash, 后台任务, 通知, 工具语义]
triggers:
  - "用 run_in_background 跑 `( 长任务 ) & sleep 2; echo started`，立刻收到 completed"
  - "拿到后台完成通知就以为重建/构建完成"
  - "要把通知对应到长任务真正的结束"
  - "后台任务日志里才有的结束标记"
created: 2026-10-23
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-23-01-28-11-301-lmyj
last_verified: 2026-10-23
superseded_by: null
schema_version: 1
related: []
---

# 后台命令的完成通知在启动命令返回时就发：`( 长任务 ) & sleep 2` 的通知不代表任务结束

Bash 工具 run_in_background 里写 '( 长任务 ) & sleep 2; echo started'：任务通知在启动命令返回时就发了(status completed)，并不代表长任务结束，会误以为重建完成。要让通知对应真正的结束，就把长任务本身作为后台命令的前台部分(bash script > log 2>&1; echo EXIT >> log)，再等那条通知；收到后仍要看日志里的结束标记。

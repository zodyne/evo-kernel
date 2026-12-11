---
id: git-config-count-per-process-excludes
type: bullet
status: validated
scope: global
domain: gitlab
tags: [git, excludesFile, 单进程配置, 未跟踪文件, 快照脚本]
triggers:
  - "发布/快照脚本因「工作区不干净」拒绝，而脏的是未跟踪的用户数据目录"
  - "不想移动用户数据，也不想改 .git/info/exclude"
  - "要临时屏蔽某批路径的 git status（失败信号：改了全局 config）"
  - "GIT_CONFIG_COUNT / GIT_CONFIG_KEY_0 怎么用"
created: 2026-10-23
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-23-02-41-01-191-g88a
last_verified: 2026-10-23
superseded_by: null
schema_version: 1
related: []
---

# 快照脚本把未跟踪文件算进「工作区不干净」时，用 GIT_CONFIG_COUNT 让 excludesFile 只对这一个进程生效

libsuc221/ci/snapshot_release.sh 的'工作区不干净'检查把未跟踪文件也算进去，用户 data/ 下有未跟踪的大数据目录就会拒绝。不要移动用户数据，也别改 .git/info/exclude；用环境变量只对这一个进程生效：GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.excludesFile GIT_CONFIG_VALUE_0=<含这些路径的文件>。

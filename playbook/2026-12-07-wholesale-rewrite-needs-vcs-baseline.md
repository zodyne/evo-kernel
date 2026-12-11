---
id: wholesale-rewrite-needs-vcs-baseline
type: lesson
status: validated
scope: global
domain: workflow
tags: [git, rewrite, baseline, rollback, refactor]
triggers:
  - "准备按新设计把某个项目/模块整体重写"
  - "git status 报 fatal: not a git repository（失败信号：目录根本不在版本控制下）"
  - "环境勘察第一步就发现目标目录没有 .git，但改造计划已经定了"
  - "重写/大改前要确认有没有可回滚的基线"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f0d-8a21-70a6-8dc1-78e111022374
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [scripted-tree-transform-explodes-revert-first, cleanup-untracked-via-trash-not-rm, git-mv-untracked-source-fatal]
---

# 整体重写前先确认目录在版本控制下：`git status` 可能直接 fatal

## 主张

「整体重写」的第一步不是读代码，而是确认有回滚基线：`git status --short --branch`。如果它返回 `fatal: not a git repository`，说明目标目录根本没有版本历史，此时整体重写是不可逆操作——先 `git init` + 首次 commit（或整目录快照）再动刀。

## 证据（2026-12-07 会话）

1. 会话第一条环境勘察：`pwd; git status --short --branch; rg --files --hidden -g '!.git' ...; ls -la`
   在 `/Users/zodyne/Dev/craft-doc-sync` 下输出：

   ```
   fatal: not a git repository (or any of the parent directories): .git
   src/watch.mjs
   src/
   ```

   → 该目录有源码（`src/`）但**不在版本控制下**。

2. 同一会话的结论（末条 assistant）：「实施时按新设计整体重写。新版方案只依据 `plan.md`、本机工具状态和接口约束，不把现有代码、命令或测试当作实施基础。」
   → 在无基线的前提下宣布整体重写。

## 规则 / 边界

1. 任何「整体重写 / 全量替换」计划，先跑 `git status --short --branch` 并把结果写进勘察结论；fatal 就是红灯，不是可忽略的噪声。
2. 目标目录非 git 时，先建立基线（`git init` + 首次 commit，或 tar/rsync 快照），再开始改写；否则旧实现一旦被覆盖就无参照可回放、无法 diff 归因。
3. 边界：本条只管「有没有基线」。`.gitignore` 该盖住什么、大二进制要不要入库，见 related 条目；基线本身也要能承受回滚（`rm` 掉的 untracked 文件 `git checkout` 救不回来）。

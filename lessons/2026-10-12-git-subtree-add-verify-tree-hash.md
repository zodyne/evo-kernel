---
id: git-subtree-add-verify-tree-hash
type: lesson
status: candidate
scope: global
domain: git
tags: [git, subtree, merge, tree-hash, verification, repo-consolidation]
triggers:
  - "把独立仓库并入主仓库子目录后，要证明并入的内容没丢没改"
  - "git subtree add 之后想找一个比逐文件 diff 更硬的内容一致性证据"
  - "git rev-parse HEAD:<子目录> 与被并入仓库末端的树哈希对不上（失败信号）"
  - "合并带历史的子仓库，不确定并入的是哪个版本的树"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a8d0ac1f-cecf-4353-9204-8cb68658420d
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [nested-repo-ignored-outer-git-status-clean]
---

# 子仓库并入后，用 `git rev-parse HEAD:<前缀>` 与原子仓库树哈希对账验证无损

## 主张

把独立仓库以子目录方式并入主仓库后，内容一致性一行命令就能对账：`git rev-parse HEAD:<subdir>` 应等于被并入仓库目标 ref 的树哈希（`git rev-parse <ref>^{tree}`）。相等即并入出的目录树与原仓库末端逐对象一致，比逐文件 diff 覆盖面更大、比肉眼核对更硬。本会话两侧都等于 `d05e5fb4db1bffbf4f817bba90c2fead3a1aeb01`。

## 为什么

git 的 tree 对象是内容寻址的：只要文件集合与每个 blob/子树的哈希都相同，tree hash 必然相同；任一文件内容或路径变化都会改变哈希。并入操作完成后，HEAD 下的子目录本身就是一个 tree 对象，可以直接与来源仓库的 tree 做相等比较。

## 证据（会话切片命令 ↔ 结果）

- 并入动作回显 `Added dir 'libsuc221'`（git subtree add 的典型输出），并入的是原 `libsuc221` 仓库的历史。
- 并入后执行 `echo "合并后 HEAD:libsuc221 = $(git rev-parse HEAD:libsuc221)"` → `合并后 HEAD:libsuc221 = d05e5fb4db1bffbf4f817bba90c2fead3a1aeb01`。
- 会话记录的来源值：「原分支末端的树 = d05e5fb4db1bffbf4f817bba90c2fead3a1aeb01」，两者逐字符相同。

## 边界 / 反例

- tree hash 只覆盖 git 跟踪的内容；被 `.gitignore` 排除的构建产物不在其中，需另外对账（见 `git-subtree-add-misses-ignored-artifacts`）。
- 若用 `--squash` 的 subtree add，内容树仍应一致，但来源历史不保留；哈希对账只证明内容，不证明历史。
- 来源端取树时用 `<ref>^{tree}`，避免把 annotated tag 对象与 commit 的树混淆。

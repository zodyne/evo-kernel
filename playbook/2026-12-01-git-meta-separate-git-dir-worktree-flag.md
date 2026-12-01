---
id: git-meta-separate-git-dir-worktree-flag
type: lesson
status: validated
scope: global
domain: git
tags: [git, git-dir, work-tree, bare-metadata, silent-empty-output]
triggers:
  - "在仓库里跑 git log / git status 没有任何输出或非 0，但目录里明显有提交历史与产物"
  - "ls -la 看不到 .git，却看到一个 .git-meta 目录（失败信号：git dir 不在默认位置）"
  - "要在这种仓库里 add / commit / diff / status，命令全都不认工作树"
  - "git 报 not a git repository，但 README 写明项目有版本历史、git log 也曾经能用"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309f-303d-7299-8ca5-45775531ab19
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [git-mv-untracked-source-fatal, git-worktree-detach-old-baseline]
---

# 仓库把 git dir 放在 `.git-meta` 时，所有 git 命令必须显式 `--git-dir` + `--work-tree`

**主张**：若工作树里没有 `.git`，而提交历史存在 `.git-meta/` 目录里，则每条 git 命令都必须写成
`git --git-dir=.git-meta --work-tree=. <subcommand>`（add/commit/diff/log/status 一视同仁）；
直接 `git log` / `git status` 会失败，而一旦带了 `2>/dev/null` 就退化成**静默空输出**。

## 为什么

这类布局常见于「源码目录要保持干净」或「元数据与工作树分离」的项目。默认 git 查找 `.git` 失败后，
`git log --oneline` 只是把 fatal 写到 stderr 并返回非 0；如果命令里带了 `2>/dev/null`（排障时几乎总会带），
现场就只剩「空结果」——很容易被读成「这个仓库没有历史」或「工作树没有改动」，据此写下的状态结论全错。
加上 `--work-tree=.` 这一半同样重要：只给 `--git-dir` 而不指工作树，`status`/`diff` 会以别处（通常是 git dir 的父级）
为工作树，报出的 dirty 列表与真实源码树无关。

## 边界

- 该 flag 组合对 `.git-meta` 这种命名成立；若 git dir 叫别的名字（`.gitdata`、`repo.git`），同一写法换目录名即可。
- 一旦 `cd` 到子目录执行，`--work-tree=.` 指向的就是子目录，路径会整体偏移；要么在仓库根执行，要么用绝对路径。
- 不要用 `GIT_DIR`/`GIT_WORK_TREE` 环境变量长期污染 shell —— 后续在别的仓库里跑 git 会静默套用错误的工作树。

## 证据（本会话切片，命令 ↔ 结果逐字）

```
$ cd /Users/zodyne/Dev/code-atlas && ls -la && echo "---GIT---" && git log --oneline -15 2>/dev/null && echo "---STATUS---" && git status --short | head
  ↳ ✗ total 72 drwxr-xr-x@  20 zodyne  staff    640 Dec  1 15:25 . ...（无 log 行、无 status 行：2>/dev/null 吞掉了 fatal）

$ cd /Users/zodyne/Dev/code-atlas && cat README.md && echo "=== GITFILE ===" && ls -la .git-meta | head
$ cd /Users/zodyne/Dev/code-atlas && git --git-dir=.git-meta --work-tree=. log --oneline -12 && echo "---STATUS---" && git --git-dir=.git-meta --work-tr...
  ↳ ac8b181 docs: record first real-target M1 run and G1-6 root cause 3ef8411 fix: verify FTS without the read-only backup r...
```

同一会话随后所有写操作都用该形式并成功落库：

```
$ git --git-dir=.git-meta --work-tree=. add src/code_atlas/retrieval/resolve.py ...
  ↳ [main e38a6e3] perf: batch call-edge resolution by traversal layer  3 files changed, 299 insertions(+), 30 deletions(-)
$ git --git-dir=.git-meta --work-tree=. add HANDOFF.md docs/blockers.md && git --git-dir=.git-meta --work-tree=. commit ...
  ↳ [main 11289c6] docs: record G1-6 batch resolution and final gate verification  2 files changed, 92 insertions(+), 10 deletions(-)
```

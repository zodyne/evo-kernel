---
id: rollback-to-pre-rework-verify-no-commit-first
type: lesson
status: candidate
scope: global
domain: git
tags: [git, rollback, reflog, history-rewrite, worktree, uncommitted]
triggers:
  - "用户要求『回退到某次改造之前，清理这个过程中产生的代码和版本记录』"
  - "准备对仓库跑 git reset --hard / rebase / filter-branch 来抹掉一次改造"
  - "工作区有几十个改动文件 + 上百个未跟踪文件，怀疑都属于某次失败改造"
  - "git status 很脏，但 git log 顶端提交时间停在改造开始之前（失败信号：改造可能从未提交）"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:5178270e-4b9b-4748-8c83-2e0f4567b2c7
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [backup-worktree-before-git-reset-hard, purge-file-from-published-git-history-procedure]
---

# 回退「某次改造」前先证明它从未进过提交：历史改写常是多余动作

## 主张

动手回退之前先回答一个问题：**这次改造有没有产生过提交？** 若 `git reflog --date=iso` 的 HEAD 记录停在改造开始之前，且 `git log --oneline --graph --all` 里所有分支的 tip 都不含改造的提交，那么"清理版本记录"这一步根本不需要执行——只剩下恢复工作树（`git checkout -- <已跟踪文件>` + 删除未跟踪产物），`git reset --hard` / rebase / filter-branch / force-push 全都不适用，也就没有历史被改坏、备份丢失、远端被覆盖的风险。

## 为什么

"回退某次改造"听起来必然要动历史，但改造常常只存在于工作区（改到一半、没 commit）。此时历史操作不但多余，还会顺手摧毁别的东西：`reset --hard` 会把工作树里**不属于这次改造**的改动一起拍平。先定性再动手，能把"重写历史"降级成"恢复文件"，工作量和风险都掉一个量级。

## 做法（顺序固定）

1. `git reflog -40 --date=iso` —— 看 HEAD 最近一次真实移动的时间点；
2. `git log --oneline -40 --graph --all | head -80` —— 看是否**所有**分支 tip 都在改造前；
3. `git branch -vv` —— 逐条看分支及其上游/落后领先，别只信当前分支；
4. `git remote -v` —— 有远端才谈得上 force-push 风险；
5. 把结论写成一句可引用的话（本会话："git 历史：无需改写——整个 UI 改造从未提交，reflog 和全部分支都没有相关提交"），再开始删文件。

## 证据（session 5178270e 切片，命令 ↔ 结果）

- `$ git reflog -40 --date=iso`
  ↳ `b31562d HEAD@{2026-10-11 20:15:55 +0800}: commit: docs: 订正 handbook/compass 的 5 处过时项(工具换代 + 已完成状态 + 口径变更)` —— HEAD 最近一次移动停在 10-11，而待清理的 UI 改造发生在 10-19～10-21（同切片 `ls -lt docs` 里 `ui-plan.md` 为 `Oct 21 03:46`）。
- `$ git log --oneline -40 --graph --all | head -80`
  ↳ `* b31562d docs: 订正 handbook/compass …` —— `--all` 的顶端仍是改造前的提交。
- `$ git branch -vv`
  ↳ `  core-extract             b1ad9cd docs(core): 修复 core/ 注释里 10 处既有断链引用` / `  feat/offline-analyzer    66f8992 docs: COMPASS/…` —— 各分支 tip 均为旧提交，无改造提交。
- `$ git remote -v; …` ↳ `---` 之后直接是 `stat` 输出（`remote -v` 无任何行）——本仓没有远端，连"要不要推"都不用判。
- 末条结论（据此执行清理，未做任何历史操作）：`git 历史：无需改写——整个 UI 改造从未提交，reflog 和全部分支都没有相关提交`。

## 边界 / 反例

- 本条只主张**判定顺序**，不主张 reflog 是完备证据：reflog 只覆盖本地保留的记录，可能被清理/压缩过。所以要和第 2、3 步（`--all` 的全分支 tip + 各分支上游）一起看，两者都指向"没有改造提交"才下结论。
- 若改造**确实提交过**（哪怕只有一个 commit），本条不适用：转为"备份工作树 → 决定 reset/rebase/重写历史"的流程（见 `backup-worktree-before-git-reset-hard`，已发布历史见 `purge-file-from-published-git-history-procedure`）。
- `git remote -v` 为空只说明本仓没有远端，不代表这类回退普遍不需要 push。

## 失败信号（未来命中即该想起本条）

- 用户说"清理版本记录"，第一反应就是 `git reset --hard` / `filter-branch`，却还没跑过 `git reflog` 和 `git log --all`。
- 报告里写"已回退并清理历史"，但拿不出任何一条证明改造曾被提交的证据。

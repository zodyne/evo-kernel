---
id: git-range-log-requires-existing-branch-name
type: lesson
status: candidate
scope: global
domain: git
tags: [git, branch, log-range, exit-128, unknown-revision]
triggers:
  - "要比较『某分支相对基线多了哪些提交』，随手写 git log main..<branch>"
  - "在陌生仓库里猜默认分支叫 main，命令以 exit 128 结束（失败信号）"
  - "分支区间命令报错/无输出，分不清是没差异还是 ref 名不存在"
  - "回退或合并前要确认当前在哪个分支、它的上游是谁"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:5178270e-4b9b-4748-8c83-2e0f4567b2c7
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [backup-worktree-before-git-reset-hard, branch-lineage-before-embedded-deployment]
---

# 写 `<base>..<branch>` 之前先用 `git branch -vv` 确认基线分支真的存在

## 主张

分支区间命令（`git log A..B`、`git rev-list A..B`、`git diff A..B`）里的 ref 名一旦写错或不存在，git 会直接 `exit 128`（unknown revision / ambiguous argument），**不会**退化成"两条分支没有差异"。所以在不熟的仓库里，先用 `git branch -vv` 枚举真实分支（连带上游与领先/落后），从列表里挑基线名再写区间；同时用 `git status --short --branch` 确认自己当前在哪条分支上，别把 `main`、`master`、`dev` 当成通用常量。

## 为什么

区间为空和 ref 不存在在输出上都不好看：前者是合法空结果（rc=0），后者是非零退出。把两者混为一谈会得出错误结论——"这条分支没有额外提交"可能与事实相反。一次 `git branch -vv` 的成本远低于重跑整条取证链。

## 证据（session 5178270e 切片，命令 ↔ 结果）

- `$ git log --format='%h %ad %s' --date=iso -15 && echo "--- 分支关系 ---" && git log --oneline main..hermes-optimize | head -`
  ↳ `✗ Exit code 128` —— 同一条链**前半段**的 `-15` 日志已正常打印（`b31562d 2026-10-11 …` / `f44fd44 2026-10-…`），失败发生在 `main..hermes-optimize` 这一段。
- `$ git branch -vv && echo "--- stash ---" && git stash list`
  ↳ `  core-extract             b1ad9cd docs(core): 修复 core/ 注释里 10 处既有断链引用` / `  feat/offline-analyzer    66f8992 docs: COMPASS/…` —— 真实分支名可从列表直接取。
- `$ git status --short --branch`（收尾）↳ `## hermes-optimize` —— 当前分支名与区间里用的右侧名一致，问题出在左侧基线名。

## 边界 / 反例

- 切片只给出 `exit 128` 与该链前半段成功，**没有**打印 git 的 fatal 文本，所以本条只主张"先枚举分支名、再写区间"这一顺序，不断言本次具体缺的是哪个 ref。
- 有远端时优先用上游名（`origin/dev` 这类，`git branch -vv` 会显示 tracking 关系），比猜本地分支更稳；远程名与分支前缀同名还会产生歧义（见 `git-remote-name-shadows-branch-prefix`）。
- 区分两种结果：`rc=0 且无输出`＝确实无差异；`rc=128` ＝ ref 名有问题，先修名字不要继续解释语义。

## 失败信号（未来命中即该想起本条）

- 分支比较命令非零退出，却把"没有输出"当成"没有差异"写进报告。
- 在陌生仓库里第一条分支比较命令直接写死 `main..`，跑挂了才去看 `git branch`。

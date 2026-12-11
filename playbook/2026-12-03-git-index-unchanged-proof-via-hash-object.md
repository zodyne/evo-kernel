---
id: git-index-unchanged-proof-via-hash-object
type: lesson
status: validated
scope: global
domain: version-control
tags: [git-index, hash-object, ls-files-stage, no-staging, delivery-proof]
triggers:
  - "任务要求『只改文件，不许 git add/commit』，交付时要证明暂存区没被动过"
  - "过程中手滑执行过 git add，事后想拿一个可核验的指纹确认索引没被污染（失败信号：只能口头说『我没暂存』）"
  - "多 agent 并行改同一仓库，要区分『工作区变了』和『索引变了』两件事"
  - "交付说明要写『未暂存、未提交』，手上只有 git status 的一屏文本，没有可前后对比的值"
  - "改动前后各取一次索引指纹做等值比较，不确定哪条命令算的是索引而不是工作区"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239f7-e328-7040-bfb4-b83c0e15a323
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [uncommitted-change-layers-staged-vs-worktree, git-add-n-untracked-into-diff-patch, git-diff-empty-for-untracked-file]
---
# 证明"没暂存"：`git ls-files --stage | git hash-object --stdin` 前后比对

## 主张

在"只改工作区、禁止 `git add`/`commit`"的任务里，用

```
git ls-files --stage | git hash-object --stdin
```

在改动前、收尾时各取一次哈希；两次相同即机械证明**索引未被修改**，比"我没有 add"的口头声明可核验。

## 为什么

- `git status --short` 是一屏随时间变化的状态描述，没法当"前后未变"的证据；一个 40 位哈希是可以直接贴进交付说明的等值判定。
- `ls-files --stage` 列的是索引里的 path+mode+blob，正好是 **staged 层**；管道给 `hash-object --stdin` 把它折成一个指纹，覆盖整个索引而不只是本次涉及的路径。
- 想顺手用 `git diff --check -- <路径>` 校验新文件是无效的：未跟踪文件不进 diff（见 related 条目），所以"diff 没输出"不等于"没问题"。

## 证据（切片命令 ↔ 结果）

同一会话内两次收尾命令都以该管道结束：

```
$ git --no-optional-locks status --short -- viewer; git rev-parse --show-toplevel; git ls-files --stage | git hash-object --stdin
$ git --no-optional-locks status --short -- viewer/packaging viewer/build_windows_exe.ps1; git ls-files --stage | git hash-object --stdin
  ↳ MM viewer/build_windows_exe.ps1  AM viewer/packaging/mmwave_pointcloud_viewer.spec  AM viewer/packaging/mmwave_viewer_console.spec ...
```

配合末条 assistant 的结论："Git 索引校验值未变，未暂存或提交"（前一次取到 `53c85b6de7a169c4f523ad540169007b1fb97d87`）。同一批命令里 `git status` 显示 `AM`（已 add 过的新文件）——说明该指纹用于判定"本轮没有再动索引"，而不是判定"索引干净"。

## 边界

- 指纹只覆盖**索引**；工作区改动仍需 `git status --short` / `git diff` 说明，两者是不同层（见 `uncommitted-change-layers-staged-vs-worktree`）。
- 哈希相等 = "索引相对基线没变"，**不等于**"索引是干净的"：若开工时索引里已有 staged 条目（如上例的 `AM`），相等只说明这轮没新增暂存。
- `--no-optional-locks` 只是让只读 git 查询不去抢 `index.lock`（并行 agent 场景少一类干扰），不影响指纹语义。
- 索引指纹不覆盖 `.git/info/exclude`、未跟踪文件内容等索引外状态。

## 证据链接

- 会话切片：`session:01a239f7-e328-7040-bfb4-b83c0e15a323`，命令块 1、6、8（三条 `git ls-files --stage | git hash-object --stdin`）与末条 assistant 原文。
- 约束来源：首条 user「Touch ONLY viewer/packaging/ and viewer/build_windows_exe.ps1; no git add/commit」。

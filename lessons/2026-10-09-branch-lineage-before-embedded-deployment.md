---
id: branch-lineage-before-embedded-deployment
type: lesson
status: candidate
scope: global
domain: release-engineering
tags: [git, branch-lineage, merge-base, merge-tree, versioning, embedded-release]
triggers:
  - "嵌入式库准备部署，但当前分支与 origin/dev 的代码谱系不清楚"
  - "板上库、分支版本号和上游提交互相对不上（失败信号）"
  - "想用 git log 或分支名推断代码基线，却不知道是否漏了并行提交"
  - "部署报告要解释为什么当前库不是 origin/dev 的直接产物"
  - "merge 前需要知道共同祖先、领先/落后提交和潜在冲突文件"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [doc-drift-fix-grep-by-concept, stamp-baseline-before-review]
---

# 嵌入式部署前要用共同祖先、提交差集和版本符号核对代码谱系，不能只看分支名

## 主张

要判断一份嵌入式库是否基于目标分支、是否漏了上游修正，应固定共同祖先，用 `git rev-list --left-right --count` 和 `git log <branch>..<upstream>` 看提交差集，再用 `git merge-tree`/目标文件 diff 查看冲突面；最后把库内版本符号与设备现有库、上游版本逐项对账。分支名或单个版本号都不足以证明代码谱系。

## 证据（会话切片中的命令 ↔ 结果）

- `git fetch` 后，`git log feat/pcf-mlp-only..origin/dev` 显示 `origin/dev` 仍有提交（包括调整点云参数并更新信号版本的提交）；`git rev-list --left-right --count` 与共同祖先 diff 被用于量化分叉。
- 部署报告由共同祖先对账得出：本分支相对 `origin/dev` 的基线落后 16 个提交，合并涉及 5 个冲突文件；这纠正了把 `main..feat` 的提交数直接当成“本次相对基线变更”的误读。
- 版本核对显示本库信号版本 `0x1002`、板上现有库 `0x1003`、`origin/dev` 方向为 `0x1005`；跟踪库也有板上 `0x100A`、本次 `v1.0.12/0x100C` 和 dev `v1.1.1/0x1101` 的差异。版本数字因此被用作谱系线索，而不是单独的证明。

## 边界

- `merge-tree` 和版本差异只能发现谱系/冲突风险，不能证明合并后的运行行为正确；仍需构建、接口、回放和目标设备验证。
- 版本号可能被硬编码、回退或未随提交更新；必须结合提交差集、源码/符号和构建产物核对。
- 上游分支的提交数随远端变化，报告应记录 fetch 时点、共同祖先和命令口径，避免日后数字漂移。

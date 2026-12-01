---
id: git-remote-name-shadows-branch-prefix
type: lesson
status: candidate
scope: global
domain: git
tags: [git, remote, refspec, ambiguous-argument, release-branch]
triggers:
  - "规划发布流程：远程叫 release，脚本建的本地分支又叫 release/main（远程名与分支前缀同名）"
  - "git rev-parse / rev-list / 发布脚本里取 release/main 报 fatal: ambiguous argument 'release/main': unknown revision or path not in the working tree（失败信号）"
  - "给仓库新增/改名发布远程，要选一个不与分支命名空间前缀撞车的远程名"
  - "推送输出显示 git push <remote> <branch>/<sub>，后续同一字符串既当本地分支又当 <remote>/<branch> 短名用"
  - "发布脚本在 ref 取值处莫名失败，但 git branch -a 里名字看着都在"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:ef7907c6-b843-4dc9-a9b5-471500e3382b
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [release-repo-push-verify-payload-and-remote-tip]
---

# 发布远程名不要和分支前缀同名：`remote=release` + 分支 `release/main` 会让 ref 短名二义

**主张**
把一个远程命名成 `release`，同时让发布快照建本地分支 `release/main`，`<remote>/<branch>` 和 `<branch>/<sub>` 两套短名就共用同一个字符串 `release/main`；脚本里按短名取 ref 会失败（本会话报 `fatal: ambiguous argument 'release/main'`）。收口办法是**只改远程名**（`release` → `publish`），分支名与脚本逻辑都不动，改完同一条命令立刻跑通。

**为什么**
git 的短名解析要在 `refs/heads/*`、`refs/remotes/*`、`refs/tags/*` 之间消歧。远程叫 `release` 时，任何 `release/<x>` 形式的字符串都可能被读成「远程 release 的 x 分支」，而发布脚本里的 `release/main` 恰好又是个真实的分支名——两个命名空间叠在同一串字符上。改远程名的成本是 0（推一次就完），改分支名要动脚本、钩子、文档、以及已推出去的 ref。

**证据（切片命令 ↔ 结果）**
- 旧状态下推送用的正是这种形状：`发布快照: vTEST -> 248162b5f23252a48932d1793921c942ca3d06cb 推送: git push release release/main vTEST`。
- 同一台机器上取 ref 失败：`libsuc221/ci/snapshot_release.sh vTEST` → `工作区不干净：发布快照只取已提交的 HEAD。先提交或清理。 fatal: Needed a single revision fatal: ambiguous argument 'release/main': unknown revision or path not in the working tree`。
- 处置：`git tag -d vTEST && git branch -D release/main && git remote rename release publish` → `Deleted tag 'vTEST' (was 05b01cc) Deleted branch release/main (was 248162b).`，remotes 变为 `local` / `publish`。
- 落库的提交直接写明动机：`[main aa02dd6] 发布远程改名 publish，避免与 release/main 短名歧义  3 files changed, 10 insertions(+), 10 deletions(-)`。
- 改完复跑同一条命令：`status_before=[] 发布快照: vTEST -> a03de2afb2dc73ed58eba2bc164cbf66f701e569 推送: git push publish release/main vTEST`，脚本走通。

**边界 / 反例**
- 这条的因果**没有做最小复现**：报错出现的那一轮里刚执行过 `git branch -D release/main`，所以「ambiguous argument」也可能只是 ref 真的不存在（脚本在脏工作区上提前 abort，没重建分支）。本条的硬事实是「同一 `release/main` 字符串在改远程名前后从失败变通过」+ 提交信息给出的判断；把它当命名建议，不要当成 git 解析规则的严格结论。
- 只影响「远程名 == 分支路径的某一级」这种撞名；远程叫 `origin`、分支叫 `release/main` 的常见组合不受影响（`origin/release/main` 与 `release/main` 不重）。
- 若团队已经习惯 `release` 这个远程名，替代做法是分支改名（`release/main` → `release_snapshot`），但那样要同步改钩子的放行规则与文档，成本更高。

**失败信号（未来命中即该想起本条）**
- 发布脚本/CI 里 `git rev-parse <x>/<y>` 报 `ambiguous argument` 且该名字一半是远程名。
- `git push <remote> <branch>/<sub>` 这种把自己分支名当 refspec 的写法出现在发布脚本里。
- 改名远程后同一命令行为变化，但分支/提交一个字节没动。

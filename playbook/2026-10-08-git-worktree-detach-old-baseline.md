---
id: git-worktree-detach-old-baseline
type: playbook
status: validated
scope: global
domain: git
tags: [git, worktree, ab-comparison, baseline, refactor]
triggers:
  - "重构/换实现后要拿旧版代码跑同一份数据做 A/B 对照"
  - "想确认某个编译告警/Overfull 是本次改动引入的还是 HEAD 本来就有"
  - "主工作区有未提交改动，不能 checkout/stash 去跑旧版"
  - "对照结论要附旧版实测数字（耗时/检出数），只有新版数字说不清差异"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f2f8911a-7432-4ac8-a0bc-e679b1d7e919
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# 用 `git worktree add --detach <临时目录> <rev>` 建旧版工作树做 A/B 对照，不碰主工作区

**主张**：要跑"旧版/HEAD 的实现"时，不要切当前工作区，用 `git worktree add -q --detach $S/wt_old <rev>` 在 scratch 目录拉一份指定 revision 的代码，在里面跑同一份数据；主工作区的改动与 checkout 完全不动，对照结果可直接写进报告。

**为什么**：重构中途工作区通常是脏的，checkout/stash 切换风险高、还会丢上下文。worktree 是独立目录，可以同时存在多个 revision，拿旧版编译/运行/取数都不干扰正在编辑的主树。

**证据（切片命令 ↔ 结果）**
- 旧处理链对照：`git worktree add -q --detach $S/wt_old HEAD && …` → `OLD 每帧耗时 137 ms | 总点数 1406 | 检出 1406/1650 | 误检 0 | 密集组检出/帧 21.1/26 | r_med 0.0120 r_max 0.070 …`。
- 同批数据的另一版对照：`HEAD | det/frame 28.1 | false 0 | pts 1406 | 143.5 ms/frame {'r_med': 0.012, …}` vs 新链路 `CASO (reference default) | frames 50 | truth/frame 33.0 | det/frame 10.7 | false 5 | pts 541 | 42.1 ms/frame`——用旧版实测数字定位了同步后"更快但检出大跌"。
- 构建基线对照：在隔离 worktree 里编译 HEAD 的 `ccm_design_report.tex`，用来判断 `Overfull \hbox …` 是本次改动引入还是 HEAD 本来就有。
- 指定历史 commit 跑测试：`WT=… && git worktree add -q --detach "$WT" 69958b… && …`，结果按该 commit 的用例集执行。

**边界 / 收尾**
- 每条 `worktree add` 都会在 `.git/worktrees` 与磁盘留下目录，收尾要 `git worktree remove`；本切片只看到创建、没看到清理动作（可能在切片截断处）。
- 临时树里以"跑"为主，不适合在上面继续开发（detached HEAD，提交会脱离分支）；对照完回到主树改。

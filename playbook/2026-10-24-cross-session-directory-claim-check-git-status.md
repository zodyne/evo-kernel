---
id: cross-session-directory-claim-check-git-status
type: playbook
status: validated
scope: global
domain: claude-code
tags: [cross-session, concurrency, git-status, coordination, worktree]
triggers:
  - "另一个 Claude Code 会话发来同仓并发协调消息，说它要改某个目录/文件"
  - "要回复并发会话『我没有这块任务 / 我不碰这些文件』"
  - "目标目录里有未跟踪文件，判断不清是本会话产物还是别的会话留下的"
  - "两个会话可能同时碰 app/CMakeLists.txt、tests/unit/CMakeLists.txt 这类共享构建入口（失败信号：谁都说自己没改）"
  - "回复完『互不重叠』后又发现同一批文件被改动（失败信号：声明缺少写操作证据）"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:71a82f01-4e8b-45b3-ae48-668d48e6979f
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [claude-live-session-detection, cross-session-sibling-clone-identity-check]
---

# 回复并发会话「我不碰这块」前，先用 git status + 目录列表核实占用

**主张**：另一会话发来「我正实现 app/scene 的 P3.2，已看到 DVR/FPS …」这类同仓并发协调消息时，先对目标仓跑 `git status --short --branch`、`git worktree list`、`ls -la` 目标目录，确认那些路径是「未跟踪 / 已修改但不是我改的」还是「本会话的任务」，再回复是否重叠；**目录里有未跟踪文件不构成「本会话在做这件事」的证据**。

**为什么**：并发协调要回答的是「谁在写」，而不是「目录里有没有东西」。未跟踪/已修改文件可能来自其他会话或更早的实验；把它们当成自己的任务范围，会导致两种错误——一是错误宣称占用，挡住对方；二是错误承诺「我会改这些共享入口」，直接撞车。本次用两条独立事实判定不冲突：本会话"写/改文件"段为空（零写操作），加上 `~/Dev/algommw-plus` 里 `app/driver/dvr_cache.hpp`、`tests/unit/test_app_dvr.cpp` 都是未跟踪状态（未进索引、非本会话提交），因此正确回复只是逐条声明不写的路径，而不是宣称这些文件归自己。

**证据（切片命令 ↔ 结果）**：
- `git -C ~/Dev/algommw-plus status --short --branch | head -60` → `## main`，`M tests/unit/CMakeLists.txt`、`?? app/driver/dvr_cache.hpp`、`?? graphify-out/`、`?? tests/unit/test_app_dvr.cpp`；`---worktrees---` 后续无额外工作树条目输出。
- `ls ~/Dev/algommw-plus` → 含 `app`；`ls -la ~/Dev/algommw-plus/app/driver/ ~/Dev/algommw-plus/tests/unit/test_app_dvr.cpp` → 两个文件都存在且有实际内容；`wc -l` → `dvr_cache.hpp` 120 行、`test_app_dvr.cpp` 57 行。
- `git -C ~/Dev/algommw-plus diff -- tests/unit/CMakeLists.txt` 被调用来核对那处 `M` 的具体改动。
- 切片"写/改文件"段为空；末条 assistant 回复「本会话（zodyne-39）在 `~/Dev/algommw-plus` 上没有 app/ 相关任务，也不会改动 `app/driver/*`、`app/main.cpp`、`app/CMakeLists.txt`、`tests/unit/CMakeLists.txt`」，并附「同时核实了工作树状态（main）」的表。

**边界 / 反例**：
- 「未跟踪」只证明未进索引，**不证明无人使用**：本次 `dvr_cache.hpp` / `test_app_dvr.cpp` 很可能正是并发会话的在制品。据此只能声明「我不写这些路径」，不能声明「这些文件没人用/可以删」。
- 本次是成功协调，没有出现撞车或返工，属预防性核对；若对方随后报告这些文件被改，说明该判据不够，需要再加归属证据（写前 mtime、进程、会话 id）才能判「谁在写」。
- 单个 `M tests/unit/CMakeLists.txt` 未做 diff 归属，无法排除是并发会话改的；声明范围应写成路径级「我不改」，不要写成「这处改动不是我」。

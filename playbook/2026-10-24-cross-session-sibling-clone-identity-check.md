---
id: cross-session-sibling-clone-identity-check
type: playbook
status: validated
scope: project:algommw
domain: git
tags: [git, clones, worktree, cross-session, repo-identity]
triggers:
  - "跨会话消息说『同仓』但没给绝对路径，要确认对方指的是哪一个本地克隆"
  - "~/Dev 下同时存在 algommw、algommw-plus、algommw-cc、algommw-core 等多个同项目目录"
  - "git status 显示的分支或改动集与预期不符（失败信号：可能查到了另一个克隆）"
  - "向另一个会话申明自己在哪个工作树/分支上工作，或判断两边改动是否会撞"
  - "以项目名（algommw）汇报状态，却没说清是哪个路径下的克隆"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:71a82f01-4e8b-45b3-ae48-668d48e6979f
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [cross-session-directory-claim-check-git-status, claude-live-session-detection]
---

# 同名兄弟克隆状态各异：跨会话「同仓」必须用绝对路径 + 各自 git status 锚定

**主张**：`~/Dev` 下同一项目可能有多份克隆（本次 `ls -d ~/Dev/algommw*` 列出 `algommw`、`algommw-cc`、`algommw-core`、`algommw-course`、`algommw-plus` 等至少 5 个），它们的当前分支与未提交改动完全不同（`algommw` 在 `hermes-optimize` 且多处 `M`；`algommw-plus` 在 `main` 且只有一处 `M` + 几个未跟踪新文件）。所以跨会话协调说「同仓」时，不能按项目名认仓：先 `ls -d ~/Dev/<proj>*` 枚举，再对候选路径逐个 `git -C <abs> status --short --branch` / `worktree list`，把结论锚定到绝对路径。

**为什么**：项目名相同不代表同一份工作副本。分支不同 → 改动集不同 → 「谁在改什么 / 会不会撞」的结论整体错位；把 A 克隆的 `git status` 当成 B 的，会在协调里给出错误的占用声明。本次所有后续核实（`ls app/driver/`、`git diff -- tests/unit/CMakeLists.txt`、`git log --oneline -5`）都定向到 `~/Dev/algommw-plus`，末条结论也只针对该路径，属于正确的锚定方式。

**证据（切片命令 ↔ 结果）**：
- `ls -d ~/Dev/algommw*` → `/Users/zodyne/Dev/algommw`、`algommw-cc`、`algommw-core`、`algommw-course`、…（输出末尾被截断，至少 5 个）。
- `git -C ~/Dev/algommw status --short --branch | head -40; git -C ~/Dev/algommw worktree list` → `## hermes-optimize`，`M .claude/CLAUDE.md`、`M bind/reflect.c`、`M core/include/core/chain/chain.h`、`M core/include/core/dpu/cf…`。
- `git -C ~/Dev/algommw-plus status --short --branch | head -60` → `## main`，`M tests/unit/CMakeLists.txt`、`?? app/driver/dvr_cache.hpp`、`?? graphify-out/`、`?? tests/unit/test_app_dvr.cpp`。
- 后续命令全部指向 plus：`ls ~/Dev/algommw-plus/app`、`ls -la ~/Dev/algommw-plus/app/driver/ ~/Dev/algommw-plus/tests/unit/test_app_dvr.cpp`、`git -C ~/Dev/algommw-plus diff`、`git -C ~/Dev/algommw-plus log --oneline -5` → `83d6dd2 feat(p3.1): pace playback by profile or FPS override`、`c38a4e1 feat(p3.0): …`。

**边界 / 反例**：
- 本次没有出现「查错克隆后返工」的实际错误，这是预防性核对；证据只到「多个同名目录 + 两个目录的分支/改动确实不同」这一层。
- `ls -d` 输出被截断，克隆总数与 `-cc`/`-core`/`-course` 的分支状态未核实；它们是否与 plus 共享历史/远端也未验证，不要据本条断言「只有 plus 是主线」。
- 若某克隆是 `git worktree` 而非独立克隆，`worktree list` 才是否占用判断依据；本次 `worktree list` 之后没有额外输出被切片保留，不能据此断言「没有别的 worktree」。

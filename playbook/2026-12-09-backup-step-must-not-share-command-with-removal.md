---
id: backup-step-must-not-share-command-with-removal
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, approval, destructive, backup, worktree]
triggers:
  - "清理 worktree / 分支 / 大目录前，想把『先存 patch 备份』和 `git worktree remove --force`、`git branch -D`、`rm -rf` 写进同一条命令"
  - "一条命令被 'User rejected dangerous command' 整条拒绝，还在猜里面的备份步骤有没有跑（失败信号：patch 文件不存在或 0 行）"
  - "不可逆清理要留证据（patch / 清单 / 报告），但清理本身可能被审批拒掉"
  - "被拒后想原样再发一次同一条复合命令（失败信号：又被拒，且仍然没有任何前置产物）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254d9-7f5d-70eb-a131-b3af063af17f
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [bash-guard-block-skips-whole-command, agent-worktree-verify-before-force-remove]
---

# 备份步骤不要和删除步骤写进同一条命令：整条被审批拒时，连 patch 都不会落地

**主张**
把"0) 先把 worktree 未提交改动存成 patch"和后续的 `git worktree remove --force` / `git branch -D` / `rm -rf` 串成一条命令，会被审批整条拒绝——安全的第 0 步也随之作废。把备份单独发一条（纯 `git diff > /tmp/x.patch`，只读+写临时文件），立刻通过并拿到 788 行 patch；删除确认之后再单独发。

**为什么**
审批/拦截的粒度是整条命令、发生在执行前，所以"打包"不会因为前面某段安全就放行，只会让安全段一起陪葬。拆开还带来定位价值：失败时能确定是"哪一步没跑"，而不是对一条被拒的长命令猜执行进度。

**证据（切片命令 ↔ 结果）**
- 打包版（以 `# 0) 保险:把 worktree 的未提交改动存成 patch(不进仓库)` 开头、后续接清理步骤）→ `✗ User rejected dangerous command: …`，整条未执行。
- 拆出备份后重发：`git -C .claude/worktrees/board-detmap diff > /tmp/board-detmap-20261208.patch` → `patch lines: 788`（备份落地）。
- 再发删除：`git worktree remove --force .claude/worktrees/board-detmap && git worktree remove --force .claude/worktrees/agent-a4ee…` → `git worktree list` 只剩主树；随后 `git branch -D feat/adcr-replay-export hermes-optimize research/dualrev-pointcloud worktree-agent-…` → 逐条 `Deleted branch … (was <sha>)`。

**边界 / 反例**
- 拆开**不保证**过批：同一会话里单独一条 `rm -rf .cache core/.cache .pytest_cache` 仍被拒。拆开的价值是"安全段不被连坐 + 失败可定位"，不是"绕过审批"。
- 顺序必须是先备份后删除；patch 只存未提交改动，删之前还要确认这些改动是否已在主树（见 related 的 worktree 条目），两者是不同判据。
- 被拒的命令整条没跑，所以别去找"半截产物"，也别据此判断目录已被删。

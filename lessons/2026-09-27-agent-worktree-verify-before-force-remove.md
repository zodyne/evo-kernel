---
id: agent-worktree-verify-before-force-remove
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [git, worktree, claude-code, subagent, cleanup]
triggers:
  - "清理 Claude Code 子代理留下的 .claude/worktrees/agent-* 工作树"
  - "准备跑 git worktree remove --force + git branch -D worktree-agent-* 删掉 agent 分支"
  - "担心 agent worktree 里有未合并改动被静默丢掉（失败信号：删完主树缺失测试/文件）"
  - "主树 tests/ 里的新文件只存在于某个 agent worktree"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:644ccb0a-4a5b-4a9f-893b-5eac3339d697
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [backup-worktree-before-git-reset-hard]
---

# 删 agent worktree 前先逐文件 cmp 确认改动已在主树

## 主张

Claude Code 子代理的 worktree（`.claude/worktrees/agent-*`）带独立分支 `worktree-agent-<hash>`；`git worktree remove --force` + `git branch -D` 会直接丢弃未合并改动且不报错。删除前先 `git -C <worktree> status --short --untracked-files=all` 列全改动（含未跟踪文件），再逐文件 `cmp -s <worktree>/<f> <main>/<f>`：修改内容相同、未跟踪文件主树也有，才 remove -f 并删分支。本例三个已改文件全部 same、`tests/test_frontend_capture.py` 主树也有，随后删 worktree/分支，主树回归通过。

## 证据（命令 ↔ 结果）

- worktree 状态：`M ccm_radar/capture.py M ccm_radar/frontend.py M ccm_radar/scene.py ?? tests/test_frontend_capture.py`。
- cmp 循环：`same ccm_radar/capture.py same ccm_radar/frontend.py same ccm_radar/scene.py ... same tests/test_frontend_capture.py`。
- `git worktree remove --force .claude/worktrees/agent-a8a1bc02bd3f77658 && git branch -D worktree-agent-a8a1bc02bd3f77658` → `Deleted branch worktree-agent-a8a1bc02bd3f77658 (was 84fc255)`；`git worktree list` 只剩主树。

## 反例 / 边界

- cmp 只证明内容相同，不代表改动已提交；主树那份若仍是未提交状态，后续 reset/clean 仍会丢。
- 若 worktree 有主树没有的独有改动，先在主树落地（apply / cherry-pick / 拷贝）再删。
- `remove --force` 对 dirty worktree 静默通过，所以校验只能自己先做，不能指望它拦。

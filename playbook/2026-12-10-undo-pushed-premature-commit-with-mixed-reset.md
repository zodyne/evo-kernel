---
id: undo-pushed-premature-commit-with-mixed-reset
type: lesson
status: validated
scope: global
domain: git
tags: [git, reset, force-with-lease, undo-commit, worktree]
triggers:
  - "刚 push 的提交不该有（提交早了 / 混进不属于本工单的文件），要撤掉但把改动全部留在工作区"
  - "撤销提交时不敢用 git reset --hard，怕把还没提交的改动一起拍平"
  - "本地已回退，但远端还带着那条提交，再 push 报 non-fast-forward（失败信号）"
  - "要 force push 回退一条共享分支，担心覆盖别人刚推上去的提交（失败信号：force-with-lease 报 stale info）"
  - "误提交已经推到 origin，想确认远端和本地是否都退回了同一个基线 sha"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25da1-ade9-7232-9400-839ff24dd34c
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [backup-worktree-before-git-reset-hard, purge-file-from-published-git-history-procedure, gitlab-protected-branch-rejects-force-push, release-repo-push-verify-payload-and-remote-tip]
---

# 撤销一条已 push 的误提交：`reset --mixed HEAD~1` 保改动，`push --force-with-lease=<branch>:<sha>` 退远端

**主张**：发现刚推上去的提交不该存在（提交早了、混进了不属于本工单的文件）时，用
`git reset --mixed HEAD~1` 把提交拆回工作区（**不要** `--hard`），再
`git push --force-with-lease=<branch>:<被撤销的sha> origin <branch>` 把远端退回父提交。
lease 写成「分支:期望的旧 sha」，远端不是那个 sha 就拒绝，避免覆盖别人新推的提交。

**为什么**：`--hard` 会连工作区改动一起拍平，撤销提交的成本立刻变成重做；`--mixed` 只移动 HEAD 与索引，
改动原样留在工作区，撤完就能按工单继续做。裸 `--force` 不校验远端当前值，在共享分支上等于给「覆盖别人提交」开口子；
带 `=<branch>:<sha>` 的 force-with-lease 把「我以为远端在哪」写进命令，别人已经推过就直接失败。

**证据（切片命令 ↔ 结果）**

- 误提交并推送：`git commit -q -F -` → `16ead83 feat(prism): v1.3 - dev audit and doc inventory implementations`
  （其下一条是 `1d0176c feat(prism): v1.2 …`）；随后 `git push -u origin feat/dev-governance` 成功，
  `git diff --stat origin/main...HEAD` 报 `25 files changed, 6620 …` —— 提交确实到了远端。
- 撤销提交、保留改动：`git reset --mixed HEAD~1` → `Unstaged changes after reset: M docs/Prism-Dev-Standards.md
  M docs/Prism-Doc-Governance.md M docs/Prism-Workflow-Archite…`（改动全部回到未暂存状态，没有丢失）。
- 回退远端：`git push --force-with-lease=feat/dev-governance:16ead83 origin feat/dev-governance` → 远端接受，
  提示创建 MR 的 URL（`…/merge_requests/new?merge_request[source_branch]=feat%2Fdev-governance`）。
  lease 能通过，说明推送前远端确实是 `16ead83`；推送后远端落到当前 HEAD（父提交），
  末条 assistant 也确认「本地与 origin 都在 `1d0176c`，10 个文件回到未提交状态」。

**边界 / 反例**

- 只在「这条分支上只有我的提交」时成立。lease 值必须是撤销前**远端真实**的 sha；写错或别人刚推过会报
  `stale info` 而拒绝——这是保护不是故障，先 `git fetch` 看清再决定是否重推。
- `main` / `release` 这类受保护分支会被服务端直接拒（见 `gitlab-protected-branch-rejects-force-push`），不该走本条。
- 已有人在 `16ead83` 之上继续工作（新分支、已开的 MR、review 评论）时不要撤销历史，改发一个新的 revert/fixup 提交。
- 本条不涉及把某个文件从历史里彻底清除（那是 `purge-file-from-published-git-history-procedure` 的范围）；
  也不替代「提交前核对工单基线」——本会话正是先提交后读工单才返工的。
- 切片里 `git log --oneline -1`（reset 之后那条）输出被截断，HEAD 落到父提交这一点由后续 force-with-lease 成功间接印证。

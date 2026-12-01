---
id: gitlab-protected-branch-rejects-force-push
type: lesson
status: candidate
scope: global
domain: git
tags: [gitlab, protected-branch, force-push, fast-forward, release-repo]
triggers:
  - "git push --force 到 GitLab 的 main/release 分支被拒，报 protected branch"
  - "本地树是对的，但远端历史要换成一条新的基线提交"
  - "发布仓库的 main 受保护，想重写历史却不想改保护设置"
  - "看到 remote: GitLab: You are not allowed to force push code to a protected branch（失败信号）"
  - "force-with-lease 也被保护分支拒绝，想确认是不是 lease 参数写错"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ea6c8191-f715-42ed-a8a3-ebb8741bc181
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [release-repo-push-verify-payload-and-remote-tip, purge-file-from-published-git-history-procedure]
---

# GitLab 保护分支拒绝 force push；要换发布基线就构造可 fast-forward 的提交

**主张**：GitLab 的保护分支（本次是发布仓库的 `main`）会在服务端拒绝
`git push --force`，返回 `remote: GitLab: You are not allowed to force push code to a
protected branch`；本地提交树再正确也没用。若需要替换发布线基线，要么先临时取消保护
（改完恢复），要么构造一个以当前远端 tip 为父的提交，让推送成为 fast-forward——本次
`release/main` 从 `fafefe8` 到 `18f53d5` 就是用 `git merge --ff-only` 成功的，不要反复 force。

**为什么**：保护规则按 ref 拒绝非快进更新，force / force-with-lease 都在这一层被拦；
fast-forward 提交保留远端已有历史，不需要改保护设置，也不会触发“重写受保护分支”的拒绝。

**证据（本会话命令 ↔ 结果）**
- `git push --force release main` → `remote: GitLab: You are not allowed to force push
  code to a protected branch`，退出码 1（连续两次尝试结果相同）。
- 重新生成提交后：`release/main = fafefe8a5316…`，`new commit = 18f…`；
  随后 `git merge --ff-only release/main` → `Updating fafefe8..18f53d5  Fast-forward`，
  再 push 到 dev 仓库成功。
- 同一发布仓库的维护动作（删远端 tag、fetch --prune）都正常，说明不是网络/权限整体故障，
  而是保护分支对 force 的针对性拒绝。

**边界 / 反例**
- 如果确实要丢弃远端历史（例如清除误入的敏感提交），fast-forward 不适用；需要临时
  unprotect 或走管理员流程，完成后恢复保护。
- 保护规则可能允许某些角色 force push；本次账号没有该权限，不能据此推断所有实例都拒绝。
- 切片里的 `git commit-tree` 命令被截断，没有显示完整 `-p` 参数；复现时用
  `git commit-tree <tree> -p <remote-tip>` 生成，再确认 `git merge-base --is-ancestor
  <remote-tip> <new-commit>` 为真。
- `--force-with-lease` 也过不了保护分支；被拒时不要先去调 lease 参数。

**失败信号（未来命中即该想起本条）**
- push 输出 `You are not allowed to force push code to a protected branch`。
- `git push --force-with-lease` 同样被拒，但普通 push/ff 推送正常。
- 本地 `git log` 与远端 tip 已分叉，仍想用 force 把远端“纠正”成自己的历史。

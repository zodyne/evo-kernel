---
id: git-ls-remote-not-found-vs-gh-auth
type: lesson
status: validated
scope: global
domain: git
tags: [git, ssh, remote, gh-cli, auth, diagnosis]
triggers:
  - "git ls-remote / git push 到 git@github.com:<owner>/<repo> 报 ERROR: Repository not found"
  - "`gh auth status` 显示已登录，就认为同一仓库的 SSH 远端可用（失败信号）"
  - "对同一条 ls-remote 反复重试，期望仓库名/权限问题自己消失"
  - "本地已 commit、要拿远端状态当证据，但还没单独验证过 SSH 通道"
  - "要区分『仓库名/归属写错』与『这把 SSH key 对该仓库无权限』"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f54-cb92-757e-98d6-c8885355c007
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [ssh-publickey-denied-try-existing-key-before-generating, github-wrong-owner-path-silent-not-found, git-push-verify-ls-remote-symref-and-cold-clone]
---

# `gh auth status` 绿不等于 `git@github.com:` 远端可达：ls-remote 报 Repository not found 时换通道，别重试

## 主张

`gh auth status --hostname github.com` 显示已登录，是 gh 自己的 token/keyring 通道；`git ls-remote git@github.com:<owner>/<repo>` 走的是 ssh 配置与 key。本次两条通道给出相反信号：`gh auth status` → `✓ Logged in to github.com account zodyne (keyring) / Active account: true / Git operations protocol: ssh`，但同一 remote（`git@github.com:epovnoah/algmmw.git`）的 `git ls-remote` 在会话里**两次**都返回 `ERROR: Repository not found. fatal: Could not read from remote repository.`。结论：远端可达性必须用 git 通道本身验证；`Repository not found` 只在 git 通道上复现，且同一 remote 重试不会改变结果，应转去核对 remote URL / 仓库归属 / 这把 key 的授权。

## 为什么

两个客户端不共享凭据来源：gh 用 keyring 里的 token，git 用 `~/.ssh` 的 key 与 ssh_config；「能登录 GitHub」只证明 token 有效，不蕴含「这把 SSH key 被目标仓库授权」（机制解释）。而 `Repository not found` 本身是模糊错误——仓库名/owner 写错与 key 无权限都可能落到同一句，所以只能靠换通道取证，而不是在 git 通道上加次数。

## 证据（切片命令 ↔ 结果）

- 提交前的远端探测：`GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=8' git ls-remote --symref origin HEAD refs/heads/research/dualrev-pointcloud refs/head…` → `✗ ERROR: Repository not found. fatal: Could not read from remote repository. Please make sure you have the correct access…`
- 同一时期 gh 侧认证：`GH_PROMPT_DISABLED=1 gh auth status --hostname github.com 2>&1` → `github.com ✓ Logged in to github.com account zodyne (keyring) - Active account: true - Git operations protocol: ssh`（同一条命令里还跑了 `gh repo view epovnoah/algmmw --json …`，切片把结果截断，无法引用）。
- remote 形态：`git remote get-url --push origin` → `git@github.com:epovnoah/al…`（SSH 协议，不是 https）。
- 本地已提交后再探测同一 remote：`branch=$(git branch --show-current); test "$branch" = 'research/dualrev-pointcloud'; GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=8' … git ls-remote …` → 仍是 `✗ ERROR: Repository not found.`（重试不改结果）。

## 边界 / 反例

- 切片**没有**保留 `gh repo view epovnoah/algmmw` 的输出，也没有任何 push 成功的记录（`git log -2` 只证明本地有 `6d27b77` / `ae3f8a7`）；因此本条不主张根因就是 SSH key 未授权，也不主张该仓库一定存在。
- `GIT_SSH_COMMAND` 里的 `BatchMode=yes -o ConnectTimeout=8` 只禁交互与限时，不改变权限判定；若换成 `ssh -T git@github.com` 得到 `Permission denied (publickey)`，那是另一类失败（见 related 条目），不能与本条混为一句。
- 本条不覆盖 https remote 的 403/凭据场景；https 侧失败形态不同，需单独取证。

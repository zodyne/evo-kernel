---
id: gitlab-migration-http-remote-needs-new-creds
type: lesson
status: validated
scope: global
domain: git
tags: [git, remote, gitlab, 迁移, 凭据, keychain, ssh]
triggers:
  - "GitLab 换机/换 IP 后，某个仓库 git ls-remote 报 could not read Username for 'http://<新IP>'"
  - "设置 GIT_TERMINAL_PROMPT=0 后 http remote 直接失败，ssh remote 却正常"
  - "批量改完一批仓库的 remote URL，要判断哪些还能推（失败信号：anonymous clone 成功就以为都通）"
  - "迁移后要把本机上百个 repo 的 origin 从旧实例指到新实例"
  - "macOS keychain 里只有旧主机名的 git 凭据，新实例没有"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [gitlab-migrate-verify-by-four-counts, gitlab-restore-backup-excludes-secrets-and-rb]
---

# GitLab 迁到新地址后，http remote 会因为「新主机没有凭据」失败：旧 IP 的 keychain 条目不会跟着走

## 主张

把一批 repo 的 origin 从 `http://<旧IP>:55211/x/y.git` 改成 `http://<新IP>:55211/x/y.git` 后，`git ls-remote` 会报 `fatal: could not read Username for 'http://<新IP>:55211': terminal prompts disabled`——凭据是按主机名/IP 存的（macOS 上是 `security find-internet-password -s <旧IP>` 那条 keychain 记录），换 IP 就等于没有凭据。迁移收尾应优先把 remote 换成 SSH（`git@<新IP>:ns/repo.git`），或给新 IP 重新存一份凭据；判断「remote 通不通」不能用匿名 clone 代替。

## 为什么

http remote 只在**匿名可读**时才无需凭据：本次 `git clone http://<gitlab-host>:55211/tangfuqiang/wtr10_mss.git` 成功（该项目 public），于是很容易误判「网络和 remote 都好了」。同一个实例上的私有项目在 `GIT_TERMINAL_PROMPT=0`（CI/agent 场景的常规设置）下不是弹提示、而是立即失败，且 `rc=0` 会被 shell 的后续语句吞掉，看起来像「命令没输出」。SSH remote 不受影响，因为认证走的是 key 文件，不依赖主机名绑定的凭据存储。

## 证据（切片命令 ↔ 结果）

- http remote 失败：`cd ~/Dev/spc865-firmware && GIT_TERMINAL_PROMPT=0 git ls-remote --heads origin` → `fatal: could not read Username for 'http://<gitlab-host>:55211': terminal prompts disabled rc=0`。
- 同一时刻 ssh remote 正常：`cd ~/Dev/afm761-dev …` → `--- ssh --- af9c0849144b`（拿到 head sha）。
- 旧主机有凭据、按主机名索引：`security find-internet-password -s <old-host>` → `keychain: "/Users/zodyne/Library/Keychains/login.keychain-db" version: 512 class: "inet" attributes: security: SecKeycha…`；`git config --global credential.helper` 为空（没有 helper 兜底）。
- 批量改写与验收：129 个 `.git` 里 12 个 origin 指向旧实例，逐个 `git remote set-url` 后 → `OK  ./afm761-dev  origin  git@<gitlab-host>:tangfuqiang/afm761.git`，最终 `remaining_44=       0`。
- 匿名 clone 会骗人：`git -c http.sslVerify=false clone --depth 1 http://<gitlab-host>:55211/tangfuqiang/wtr10_mss.git` → `Cloning into 'gl_clone_test'...` 成功（该仓库 public=6 之一）。

## 边界 / 反例

- `remaining_44=0` 只说明 URL 改完了，不代表每个 repo 都能 fetch——本次只对 ssh 的单个 repo 与一个 public 的 http repo 做了实证。
- 公开项目多的时候 http 是最省事的（无需 key）；只有私有项目才必须换 ssh 或补凭据。
- 改写脚本按 `git remote -v` 解析而不是 `sed -i .git/config`：submodule（`.gitmodules`）里的旧 URL 是另一处，本次扫过 `<old-host>` 的 `.gitmodules` → `done`（无命中），换环境要重扫。
- macOS 上 `git config --global credential.helper` 可能是空字符串，此时凭据由系统 keychain 直接供给；把 helper 设成 `osxkeychain` 不会自动迁移旧条目。

---
id: gitlab-ssh-host-key-pin-repo-local
type: lesson
status: validated
scope: global
domain: ssh
tags: [ssh, known_hosts, ssh-keyscan, host-key, gitlab, docker]
triggers:
  - "向局域网/容器里的 GitLab 走 SSH（非 22 端口）push，报 Host key verification failed"
  - "不想用 StrictHostKeyChecking=no，但 CI/agent 里必须非交互地信任主机密钥"
  - "要用 ssh-keyscan 的主机密钥和容器里 /etc/ssh/ssh_host_ed25519_key.pub 对指纹"
  - "只想让某一个仓库信任这台主机，不想污染全局 known_hosts"
  - "容器重建后 GitLab 的 SSH host key 变了，push 突然失败（失败信号）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [ssh-hostkeyalias-known-hosts-bare-name, gitlab-ssh-banner-reveals-push-namespace]
---

# 容器 GitLab 的 SSH 主机密钥：对完指纹后钉进仓库级 known_hosts，别全局关校验

## 主张

给容器里的 GitLab 配非交互 SSH push（本次是 `ssh://git@MacBook-Air.local:2222/root/prism.git`）时，
不要用 `StrictHostKeyChecking=no` 了事。可复核的做法是三步：
1. 从容器里取它实际发布的公钥（`/etc/ssh/ssh_host_ed25519_key.pub`，omnibus 还可能在 `/etc/gitlab/…`）；
2. 用 `ssh-keyscan -T 6 -t ed25519 -p <port> <host>` 取对端扫到的密钥，**比对指纹**；
3. 把该条目写进**仓库级** known_hosts，通过 `core.sshCommand` 的
   `-o UserKnownHostsFile=<repo 内文件> -o StrictHostKeyChecking=yes` 只让这个仓库信任它。

## 为什么

`StrictHostKeyChecking=no` 把「第一次见到的密钥」直接接受，等于放弃中间人防护，而且下次密钥变了也静默通过；
写全局 `~/.ssh/known_hosts` 则把一台会换 IP/会重建的容器主机钉给整台机器，轮换时到处报冲突。
仓库级 pin 同时满足：非交互（不用手输 yes）、范围最小（只影响这个 repo）、可轮换（删文件即可）。

## 证据（切片命令 ↔ 结果）

- 容器侧公钥指纹：
  `docker exec gitlab sh -c 'for f in /etc/gitlab/ssh_host_ed25519_key.pub /etc/s…'` →
  `Verified local container public host key candidates: /etc/ssh/ssh_host_ed25519_key.pub 256 SHA256:J3ITb/lUrwUMidIu9qfYzi…`
- 本机 SSH 代理里没有身份，排除了「认证失败被误当主机密钥失败」：
  `ssh-add -l` → `SSH runtime public identity count: 0`；`GitLab user public key count: 1`；
  随后确认 `Matching registered public key: /Users/zodyne/.ssh/id_ed25519.pub ; local private half present: True`。
- 扫描并按仓库固定：
  `names=$(ssh-keyscan -T 6 -t ed25519 -p 2222 MacBook-Air.local …)` →
  `Pinned the verified Docker SSH host key in Prism only.`
- 固定后 push 成功（走的就是 2222 的 SSH remote）：
  `[main 89975e0] chore(prism): bind Craft and GitLab project anchors … To s…`

## 边界 / 反例

- 切片没有展示 `core.sshCommand` 的完整字符串（命令体被截断），也没有逐字展示
  `ssh-keyscan` 与容器公钥的比对结果；「指纹一致」是由脚本成功收尾与后续 push 推断的，
  不是切片里的一行显式 `==`。
- 容器重建/`gitlab-ctl reconfigure` 可能重新生成 host key，届时 pin 会失效并报
  `Host key verification failed`——这是预期行为，重新对指纹即可，不要因此改回 `no`。
- 如果主机名本身会变（`MacBook-Air.local` 在 DHCP 网络里），pin 的条目也会跟着失效；
  优先用稳定名字，或用 `HostKeyAlias` 统一多条网络路径（见 related）。
- 本条的「只影响该仓库」依赖于 known_hosts 文件放在 repo 内且**不被提交**（本次在 `.git` 目录下）。

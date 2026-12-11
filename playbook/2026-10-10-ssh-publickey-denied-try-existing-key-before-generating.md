---
id: ssh-publickey-denied-try-existing-key-before-generating
type: lesson
status: validated
scope: global
domain: git
tags: [ssh, git, publickey, gitlab, key-management]
triggers:
  - "git clone git@内网主机报 Permission denied (publickey)"
  - "ssh-add -l 显示 no identities，第一反应是马上生成一把新 key"
  - "新生成专用私钥（id_ed25519_<项目>）后仍被服务器拒绝"
  - "想知道手上哪把私钥真正被服务器授权（用 ssh -T 探测）"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ff614c5a-1678-40ac-b380-c1c7db3645d5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
---

# Permission denied (publickey) 时先试已有私钥，新生成的 key 未被服务器注册必然被拒

## 主张（一句话）

内网 GitLab clone 报 `Permission denied (publickey)` 且 ssh-agent 为空时，先拿 `~/.ssh` 里已有的默认私钥做 `ssh -T git@host` 授权探测，再决定要不要生成新 key——新 key 只有在服务器侧注册后才有用，生成它不解决 clone 失败。

## 为什么

本会话的失败链：直接 clone 被拒 → `ssh-add -l` 显示 `The agent has no identities.` → 生成 `~/.ssh/id_ed25519_afm761` → 用 `-i` + `IdentitiesOnly=yes` 探测仍 `Permission denied (publickey,password).`。反证是：同一个主机上用已存在的默认 `~/.ssh/id_ed25519` 探测得到 `Welcome to GitLab, @tangfuqiang! exit=0`，随后 clone 成功。授权与否取决于服务器上的 authorized_keys，与 key 新旧无关。

## 证据（切片命令 ↔ 结果）

- `ssh -o BatchMode=yes ... git@<lan-ip>` → `Permission denied (publickey,...)`；`ssh-add -l` → `The agent has no identities.`
- `ls -la ~/.ssh/` 显示已有 `id_ed25519`；随后 `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_afm761` 生成新 key。
- `ssh -T -o BatchMode=yes -o IdentitiesOnly=yes -i ~/.ssh/id_ed25519_afm761 -o ConnectTimeout=8 git@<lan-ip>` → `Permission denied (publickey,password). exit=0`。
- `ssh -T -o BatchMode=yes ... git@<lan-ip>`（默认 key）→ `Welcome to GitLab, @tangfuqiang! exit=0`。
- `git clone --progress git@<lan-ip>:afm761/afm761.git .` → `Cloning into '.'... remote: Enumerating objects: 782`，成功。

## 边界 / 反例

- 若已有 key 也未被授权（例如账号从未上传过公钥），才需要生成新 key 并把公钥交给管理员注册；此时 `ssh -T` 的作用是把「key 不对」与「网络/端口不通」区分开。
- 用 `ssh -T git@host`（`BatchMode=yes`）做二值探测；不要用不带命令的 `ssh` 交互登录，`Pseudo-terminal will not be allocated` 之类的噪声会干扰判读。
- 生成专用 key 本身没错，但它是「注册流程」的一步，不是「重试 clone」的一步。

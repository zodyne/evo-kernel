---
id: ssh-g-full-ip-not-truncated-octets
type: lesson
status: validated
scope: global
domain: ssh
tags: [ssh, ssh-config, ip-literals, inet_aton, 远端开发机]
triggers:
  - "把 <win-host> 简写成 43.179 传给 ssh / ssh -G"
  - "ssh -G <host> 输出的 hostname 与预期 IP 不一样（失败信号：43.179 → 43.0.0.<179>）"
  - "ssh 目标端口不是 22（如 2222），但解析出的 hostname 是公网地址"
  - "要确认一条 ssh 命令到底连哪台机器、哪个用户、哪个端口"
  - "远程开发/打包机有 hostkeyalias 与自定义端口，准备按 IP 直连"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2355d-f9b0-774c-89d3-41fd0df95fbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [ssh-hostkeyalias-known-hosts-bare-name, ssh-port-flaky-ping-ok-retry-not-pivot]
---

# `ssh 43.179` 不是 `ssh <win-host>`：少段 IPv4 会被补零成另一个地址

## 主张

把 IPv4 写成少段形式（`43.179`）交给 ssh，会被按 inet_aton 的补零规则解析成 **`43.0.0.<179>`**，而不是 `<win-host>`。切片里两条 `ssh -G` 并排出现：`ssh -G 43.179` → `hostname 43.0.0.<179> port 22 user zodyne`；`ssh -G <win-host>` → `hostname <win-host> port 2222 user lycan hostkeyalias vm-afm761`。**主机地址一律写完整四段**；连远端开发机前用 `ssh -G <完整IP>` 核对 `hostname/port/user/hostkeyalias`。

## 为什么

这种简写不会报「无效主机」，它**静默变成一个合法但完全不同的目标**：本例是从局域网开发机（`lycan@<win-host>:2222`，hostkeyalias `vm-afm761`）漂到公网 `43.0.0.<179>:22`、用户还是本机默认的 `zodyne`。表现通常是连接超时/拒绝连接/主机密钥不符，很容易被归因成「机器没开」「端口封了」「known_hosts 坏了」，于是去 ping、换端口、删 known_hosts，而真正错的是地址本身少了两段。

## 证据（切片命令 ↔ 结果）

- `ssh -G 43.179 | rg '^(hostname|user|port|…)'`
  → `user zodyne hostname 43.0.0.<179> port 22 identityfile ~/.ssh/id_rsa …`
- `ssh -G <win-host> | rg '^(hostname|user|port|…)'`
  → `--- resolved SSH target --- user lycan hostname <win-host> port 2222 hostkeyalias vm-afm761`
- 两条目标同时出现在同一会话：前一条是错误简写，后一条才是实际要连的 Windows 开发机（后续 `remote.sync`/`remote.run` 全部走它）。

## 边界 / 反例

- `ssh -G` 只做配置解析、不建连；它能证明「解析到哪」，不能证明「连得通」，可达性要另测。
- 反过来，`~/.ssh/config` 里真有 `Host 43.179` 这类别名时，输出会来自别名而不是 IP 补零——所以判据不是「短名一定错」，而是「`ssh -G` 的 hostname/port 是否与预期目标一致」。
- 端口 2222 与 hostkeyalias 是这台机器的配置事实，不是通用约定；换机器要重新 `ssh -G` 确认。

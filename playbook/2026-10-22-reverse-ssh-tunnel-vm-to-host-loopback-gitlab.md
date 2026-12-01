---
id: reverse-ssh-tunnel-vm-to-host-loopback-gitlab
type: playbook
status: validated
scope: global
domain: ssh
tags: [ssh, reverse-tunnel, virtualbox-nat, gitlab, ssh-config]
triggers:
  - "VirtualBox/VMware NAT 里的 Windows 访问宿主机 GitLab SSH 报 Permission denied (publickey)"
  - "guest 能连 <lan-ip>:<port>，但同一把 key 只在宿主机本地能认证"
  - "宿主机服务只监听 localhost，NAT guest 用网关地址连不上或认证错"
  - "想给 VM 里的 git remote 一个稳定入口，不想把隧道端口写死进 URL"
  - "ssh -R 把宿主机 localhost:2222 映射到 guest 的 2223 后 git push 成功"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ea6c8191-f715-42ed-a8a3-ebb8741bc181
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [git-bundle-for-host-without-git-server-access]
---

# NAT guest 连宿主 GitLab SSH 被拒时，用 `ssh -R` 把宿主 loopback 端口映射到 guest

**主张**：当 NAT 里的 VM guest 用宿主网关地址（VirtualBox 的 `<lan-ip>:<port>`）连宿主机
GitLab SSH 一直 `Permission denied (publickey)`，而同一把 key 在宿主机本地能认证时，从宿主机
执行 `ssh -N -R <guest_port>:localhost:<host_port> <guest>`，让 guest 改连
`localhost:<guest_port>`。本次同一把 Windows key 经 `localhost:2223` 得到
“Welcome to GitLab”，随后 `git push` / 删分支都成功。再在 guest 的 `~/.ssh/config` 里配
`Host afm761-gitlab`（HostName localhost、Port 2223、IdentityFile …），git remote 用
`ssh://afm761-gitlab/...`，端口就不会散落在每个 URL 里。

**为什么**：`ssh -R` 把宿主机 loopback 上的服务映射到 guest 的 loopback；监听端在 guest，
所以 guest 用 `localhost` 就能到宿主服务，绕开 `<lan-ip>` 这条会命中错误 SSH 端点/认证
路径的链路。`-N` 表示只转发不执行远端命令；`ServerAliveInterval` / `ServerAliveCountMax`
用来防止空闲断开。

**证据（本会话命令 ↔ 结果）**
- Windows 直连：`ssh -p 2222 -i C:/Users/lycan/.ssh/id_ed25519_afm761_win
  -o IdentitiesOnly=yes -o BatchMode=yes git@<lan-ip>` → `Permission denied (publickey)`；
  换反斜杠路径、复制到简单路径、检查 `ssh -G` 后结果相同。
- 同一把 key 在 Mac 侧测本机 GitLab → 输出以 `W…` 开头（Welcome），没有 `Permission denied`，
  说明 key 本身有效，问题在 guest→`<lan-ip>` 这条路径。
- 宿主机起隧道：`ssh -N -R 2223:localhost:2222 -o BatchMode=yes
  -o ServerAliveInterval=30 -o ServerAliveCountMax=6 afm761-win`（后台运行）。
- guest 走隧道：`ssh -p 2223 -i C:\Users\lycan\.ssh\id_ed25519_afm761_win
  -o IdentitiesOnly=yes -o BatchMode=yes git@localhost` →
  `Warning: Permanently added '[localhost]:2223'`，随后别名测试输出
  `=== test alias === … Welcome to Gi…`。
- 通过别名推送：`To ssh://afm761-gitlab/root/afm761-dev.git  - [deleted]  debug/sync-test`，
  说明 git 侧也走通了。

**边界 / 反例**
- 这是绕开 guest→`<lan-ip>` 认证失败的一种路径；如果 guest 能直连且 key 正确，优先直连。
- 隧道进程必须活着；`-N` 不执行远端命令，断了要重连。会话最后选择按需脚本，
  不是 launchd 常驻。
- `-R` 默认只在 guest 的 loopback 监听；要绑其他接口得显式写 `-R *:<port>:...`，
  但会把服务暴露给 guest 所在网络，谨慎。
- 本例是 VirtualBox NAT 的 `<lan-ip>`；其他虚拟化平台的宿主网关地址不同。
- 切片没有证明 `<lan-ip>:2222` 上到底是哪个 SSH 服务，也没有给出直连失败的根因；
  本条只记录“同一把 key + 隧道端点能通”的可复现做法，不把原因写成定论。

**失败信号（未来命中即该想起本条）**
- guest 里 `ssh -T -p <port> git@<lan-ip>` 报 publickey，宿主机本地
  `ssh -T -p <port> git@localhost` 却欢迎。
- 换 key 路径/格式、重生成 key 都不改变 guest 的 publickey 拒绝。
- guest 改连 `localhost:<tunnel_port>` 后立刻得到 GitLab 欢迎语。

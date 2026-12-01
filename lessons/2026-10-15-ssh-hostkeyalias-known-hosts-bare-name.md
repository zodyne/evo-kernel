---
id: ssh-hostkeyalias-known-hosts-bare-name
type: lesson
status: candidate
scope: global
domain: ssh
tags: [ssh, known_hosts, host-key-verification, HostKeyAlias, 跳板]
triggers:
  - "ssh_config 用 HostKeyAlias 统一一台主机的多条网络路径，known_hosts 条目该按什么名字写"
  - "ssh 报 Host key verification failed，但 known_hosts 里明明有 [别名]:端口 条目（失败信号）"
  - "ssh -vv 输出里出现 debug1: using hostkeyalias: <别名>，怀疑别名与 known_hosts 查找键不一致"
  - "手工把条目写进 known_hosts 后 BatchMode 仍然验证失败（失败信号：写了等于没写）"
  - "同一台机器经局域网 IP / tailnet / 跳板两条以上路径连接，想共用一条 known_hosts 记录"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3ce6c19e-95ee-464a-a74f-e64b07b58eb1
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
---

# `HostKeyAlias` 生效时，known_hosts 查找键是**裸别名**，不是 `[别名]:端口`

**主张**：ssh_config 里给主机设了 `HostKeyAlias <别名>` 之后，known_hosts 要以 `<别名> <keytype> <key>` 的裸名形式建条目；写成 `[<别名>]:<端口>` 不参与匹配，表现为 `Host key verification failed`。

**为什么**：`HostKeyAlias` 的作用是把同一台机器经不同路径（局域网 IP、tailnet、跳板）连接时的 host key 身份统一成一个名字；设置后 ssh 用该别名作为 known_hosts 查找键。端口那层的 `[host]:port` 包装是给**真实主机名**用的，套在别名上就对不上。定位办法是让 ssh 打印它实际用的别名：`ssh -vv ... 2>&1 | grep -E "hostkeyalias|load_hostkeys|Host key"`。

**证据（session 3ce6c19e，命令 ↔ 结果）**
- 往 `~/.ssh/known_hosts` 追加 `[vm-afm761]:2222` 与 `[vm-afm761]:10022` 两条（先做了备份）→ `ssh -o BatchMode=yes afm761-win 'echo LAN_OK'` 返回 `Host key verification failed.`
- 同主机 `ssh -o BatchMode=yes -vv afm761-win 'echo OK'` 的 debug 输出：`21:debug1: using hostkeyalias: vm-afm761`、`22:debug1: load_hostkeys: fopen /Users/zodyne/.ssh/known_hosts2: No such file ...`——查找走的是别名。
- 处理：`grep -vE "^\[vm-afm761\]:" ~/.ssh/known_hosts > "$KH.tmp"`（当步 echo 自述为「清掉无效的方括号条目」），随后按裸名 `vm-afm761` 建条目；最终 known_hosts 的相关条目只剩 `26:vm-afm761 ssh-...`。
- 收尾：局域网路径的 `scp -q -o BatchMode=yes -o LogLevel=ERROR ...` 成功（切片记 `scp ok`）。

**边界/反例**
- 切片里每条命令的输出被截断，同一主机同时存在的 ecdsa/ed25519/rsa 记录等细节没看全；本条只对实际观察到的「方括号别名条目不通过、裸别名条目收尾」负责。
- 反过来，若一条连接**没有**设 `HostKeyAlias`，known_hosts 仍按 `[host]:port` 记录非 22 端口的条目，别把这条规则搬过去。

---
id: embedded-ssh-chdir-warning-not-login-failure
type: lesson
status: candidate
scope: global
domain: embedded
tags: [ssh, sshpass, embedded, zynq, chdir, login, misleading-warning]
triggers:
  - "ssh 登录嵌入式板/工控板后立刻出现 Could not chdir to home directory /home/root: No such file or directory"
  - "看到 Could not chdir ... 想先排查是不是登录失败或密码错误（失败信号：把登录后警告当成认证失败）"
  - "内网设备 root 没有 home 目录，ssh 登录后命令到底还能不能正常跑"
  - "同一批内网主机里有的报 Permission denied、有的报 chdir，要区分认证失败与登录后警告"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11e2b-c17a-73b1-b2ab-cda34080668a
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: []
---

# 嵌入式板上的 `Could not chdir to home directory` 是登录后警告，不是认证/连接失败

## 主张

以 root ssh 登录 `/home/root` 不存在的嵌入式板（本会话是 Zynq 雷达板）时，登录会成功并正常执行远程命令，但会话开始处固定打印一条：

```
Could not chdir to home directory /home/root: No such file or directory
```

它是 sshd 把 shell 的 cwd 切到用户 home 失败后的提示，与密码/密钥认证和 TCP 连接无关。不要因为它去查 sshd 配置、重配密钥或断定「连不上」；真正的认证失败长这样：`Permission denied (publickey,password)`。

## 为什么

设备 root 的 home 目录（如 `/home/root`）在镜像里根本没建，sshd 仍会放行登录、拉起 shell，只是 chdir 失败后留在 `/`。命令行交互与 `ssh host '<command>'` 都不受影响，因此把它当失败信号会白排查一轮认证问题，甚至放弃已经可用的登录。

## 证据（本会话命令 ↔ 结果）

- `sshpass -p '<口令>' ssh -o StrictHostKeyChecking=accept-new … root@<目标>` → `Warning: Permanently added '<目标>' …` 后紧跟 `Could not chdir to home directory /home/root: No such file or directory`，**同一条命令的后续输出是远程结果**（路由表等）。
- 连续三次同目标登录都带这条警告，且分别拿到了远程路由表、`/etc/network/interfaces`、家目录文件列表（`Cfar.cfg` 等）→ 警告不影响任何远程命令执行。
- 对照（同批尝试的另一台主机）：同样方式返回 `Permission denied (publickey,password)` —— 那才是认证失败；两者输出形态完全不同。
- 会话最终确实以该口令登录 `<目标>` 成功并完成设备画像。

## 边界 / 反例

- 只有「认证已过、shell 已拉起、命令输出正常」时才成立；若警告之后无任何远程输出、命令挂住或立刻断开，要另查（网络、sshd、shell 配置）。
- 不要凭这一条推断口令正确；口令正确性由后续远程命令的实际输出背书。
- 本机 sshpass 与 StrictHostKeyChecking 选项是会话里的取证手段，和本主张无关。

## 失败信号（未来命中即该想起本条）

- 一看到 `Could not chdir …` 就写「登录失败/密码不对」，或开始找 sshd 的 home 配置。
- 把 `Permission denied` 与 `Could not chdir` 混为一谈，导致对同一批主机的可用性判断整体推翻。
- 因为这条警告放弃已经能跑远程命令的会话。

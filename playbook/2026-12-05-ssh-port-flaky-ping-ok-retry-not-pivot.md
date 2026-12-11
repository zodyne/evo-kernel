---
id: ssh-port-flaky-ping-ok-retry-not-pivot
type: lesson
status: validated
scope: global
domain: networking
tags: [ssh, windows, 远程, transient-failure, diagnosis, retry]
triggers:
  - "ssh 到开发机报 Operation timed out / Connection refused / Host is down，准备判定机器离线或换方案"
  - "ping 通、但 SSH 端口连不上（失败信号：延迟 1ms 级而 ssh 255）"
  - "ssh -G <host> 显示的端口不是 22（如 2222），按默认端口试连失败"
  - "远程 MATLAB / 远程构建步骤做到一半断连，纠结要不要重做前面的步骤"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235ea-e83d-73b6-b1a4-4169b02460d8
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [device-unreachable-diagnose-route-before-network-mutation, scp-windows-drive-path-forward-slash]
---

# ping 通 + 单次 ssh 失败 ≠ 主机离线：先 `ssh -G` 核对端口，再重试，别急着换方案

## 主张

远端 Windows 开发机上，同一地址在十几分钟内先后报 `Operation timed out`、`Connection refused`、`Host is down`、`kex_exchange_identification: read: Connection reset by peer`，期间 `ping` 一直是 1.258 ms 正常回包，最后**未经任何修改**又返回 `CONNECTION_OK`。所以：单次 ssh 失败不能作为"机器挂了/网络不可用"的判据；先 `ssh -G <host>` 看生效配置（本例 `user lycan`、`port 2222`，而默认 22 试连失败），然后把远端步骤按幂等方式重试，而不是改架构或重做本地工作。

## 为什么

SSH 的失败文案对应的是不同层（TCP 超时/端口拒绝/主机不可达/握手被重置），但在 Wi-Fi + Windows OpenSSH 的组合下这些都可以由瞬时状态产生，且会互相切换；`ping` 只证明 ICMP 可达，不证明 2222 端口在听。若把一次 timeout 当归因结论，会白改网络配置或放弃远端 oracle；而远端 MATLAB 只是取真值的工具，重试成本远低于换方案。

## 证据（切片命令 ↔ 结果，逐字）

- `ssh -o BatchMode=yes -o ConnectTimeout=6 -o StrictHostKeyChecking=yes <win-host> 'echo CONNECTED'` → `✗ ssh: connect to host <win-host> port 2222: Operation timed out   Command exited with code 255`。
- 同一命令换更长超时：`... -o ConnectTimeout=8 ... 'echo CONNECTION_OK'` → `✗ ssh: connect to host <win-host> port 2222: Connection refused`；再一轮 → `✗ ssh: connect to host <win-host> port 2222: Host is down`；再一轮 → `✗ kex_exchange_identification: read: Connection reset by peer   Connection reset by <win-host> port 2222`。
- 同期网络层正常：`ping -c 2 -W 1000 <win-host>; route -n get <win-host> ...` → `PING <win-host> (<win-host>): 56 data bytes 64 bytes from <win-host>: icmp_seq=0 ttl=128 time=1.258 ms`。
- 端口来源可查而不是猜：`ssh -G <win-host> | rg '^(hostname|user|port|proxyjump|proxycommand) '; ssh -p 22 ...` → `user lycan hostname <win-host> port 2222 ssh`（同时 `ssh -p 22` 那条失败：`Pseudo-terminal will not be allocated because stdin is not a terminal`）。
- 最终自愈：`ssh ... <win-host> 'echo CONNECTION_OK'` → `CONNECTION_OK`，随后 MATLAB 取真值/回传 `.mat` 全部正常。

## 边界 / 反例

- 本条不解释故障根因（可能是 Wi-Fi、Windows sshd、休眠/唤醒），只主张"不要用单次 ssh 失败下结论"；若连续多轮、跨数小时都失败，就该按真离线处理。
- `ssh -G` 只回显客户端生效配置，不校验服务端是否在听该端口；端口对仍连不上时，用 `ping` + 端口探测区分"主机不在"和"服务没起"。
- 重试前要确认远端步骤幂等（同一临时目录、同名产物可覆盖），否则重试会叠加出重复文件；本会话的远端目录每轮复用同一个 `...\Temp\maw_adk_pi_20261202165010`，所以能直接重跑。
- 不要据此对生产/计费类远程操作做无脑重试：本条限定在"取真值/构建"这类可重放步骤。

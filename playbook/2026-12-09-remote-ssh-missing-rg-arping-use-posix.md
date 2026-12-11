---
id: remote-ssh-missing-rg-arping-use-posix
type: lesson
status: validated
scope: global
domain: shell
tags: [ssh, remote, rg, arping, posix, tooling, command-not-found]
triggers:
  - "把本机的 rg / arping / jq / nmap 直接写进 ssh 远端命令"
  - "远端命令输出里出现 bash: line 1: rg: command not found（失败信号：看着像那段没数据）"
  - "要在对端主机跑一段排查脚本，不确定它装了什么工具"
  - "自写改网/巡检脚本要在陌生 Linux 上跑，需要兼容无 rg、无 arping"
  - "远端返回的字段是空的，但同一条命令在本机跑正常（失败信号：工具缺失而非无数据）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f92-f502-71b6-8c5b-bca3f2bd6d9e
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [host-ip-change-app-env-still-pins-old-ip, ssh-redirect-runs-in-local-shell-not-remote]
---

# ssh 远端命令别默认有 `rg`/`arping`：远端缺工具会让那一段诊断静默空掉

**主张**：在 `ssh host '...'` 的远端脚本里只用 POSIX/系统自带工具（`grep`/`awk`/`ip`/`ss`/`nmcli`），或先 `command -v <tool>` 判存在再选实现。本会话这台 Ubuntu 22.04 上 `rg` 与 `arping` 都不存在：远端 `rg` 直接报 `bash: line 1: rg: command not found`，一段「DNS 解析结果」的采集就此变空；改网脚本的注释也明确写着 `无 arping`。

**为什么**：`rg`、`arping`、`jq` 这类工具属于「本机开发环境」而不是「任何 Linux 都有」，而远端片段常常写成一行长命令、输出又被后续 `awk`/`head` 截取，缺工具的报错很容易被当成「该字段为空/该主机没有相关配置」。判据缺失与数据缺失长得一样，是这类远程排查最隐蔽的假阴性来源；预检成本只有一次 `command -v`。

**证据**（session 01a23f92 切片，命令 ↔ 结果）：
- `sshpass -e ssh … 'echo "=== MAC ==="; <读网卡>; echo "=== DNS (resolved) ==="; rg …; echo "=== profile 1 ==="; …'` → 输出里 `=== DNS (resolved) === bash: line 1: rg: command not found`，紧接着的 `=== profile 1 === bash: line 1: …` 同样是命令缺失，对应字段全部为空。
- 同一轮排查里 `nmcli`/`ss`/`ip`/`awk` 的命令都正常返回（`enp0s31f6:ethernet:connected:Profile 1`、`LISTEN 0 1024 <local-resolver>%lo:53` 等），说明远端系统工具齐全，缺的只是本机那套增补工具。
- 脚本侧也确认了这个前提：把改 IP 脚本装到 `/root` 时输出 `已安装到 /root (无 arping)`——冲突预检只能退化成 `arp`/`ping`/`nc` 组合。

**边界 / 反例**：
- 缺工具通常是非 0 退出但**不中断**后续片段（一行 bash 里的多条命令），所以不能靠「命令整体失败」发现它；要显式 `command -v` 或看输出里有没有 `command not found`。
- 加 `2>/dev/null` 会把这类报错彻底吞掉，把「工具缺失」变成「零命中」——远端片段里对增补工具别顺手 `2>/dev/null`。
- 本条不主张「远端永远没有 rg」：有些机器装了；正解是探测后分支，而不是一律改用 grep。
- 与「本机 macOS 无 `timeout`」是同一类错误（把本机工具集当通用），但方向相反：那条是本机缺 GNU 工具，这条是远端缺本机增补工具。

**失败信号（未来命中即该想起本条）**：
- 远端输出里出现 `bash: line N: <tool>: command not found`，而结论里把对应字段当成「无数据」。
- 远端巡检脚本在本机能跑通、换一台 Linux 就少几列。
- 改网/巡检脚本把 `arping` 写成硬依赖，装到没有它的机器上后预检静默跳过。

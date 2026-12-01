---
id: launchd-agent-retire-bootout-archive-remove-plist
type: lesson
status: candidate
scope: global
domain: macos
tags: [launchd, launchctl, bootout, launchagents, plist, service-retirement, uninstall]
triggers:
  - "要彻底退役/停掉本机一个 launchd LaunchAgent 服务（gateway、watchdog、本地 router 这类）"
  - "launchctl bootout 返回成功但什么都没打印，就想据此宣布服务已清掉（失败信号）"
  - "删了 ~/.local/bin 里的启动 wrapper，但 which <cmd> 仍能找到入口（失败信号）"
  - "重新登录/重启后已退役的本地服务又自己起来（失败信号）"
  - "清理某工具残留时要决定 ~/Library/LaunchAgents 里的 plist 该删、该留还是先备份"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:8ceb1bec-aa5b-48f4-bfdc-169fcb5afa39
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [launchctl-list-print-diagnose-job, launchd-service-rebootstrap-after-dir-move, retired-service-leaves-dangling-monitor-probe]
---

# 退役 launchd LaunchAgent = bootout + 备份并删除 plist + 删 wrapper + 三面验收

## 主张

`launchctl bootout gui/<uid>/<label>` 只是把当前 GUI 会话里的 job 注销/停掉，**静默无输出**，而且
**plist 文件原样留在 `~/Library/LaunchAgents`**、`~/.local/bin` 里的 wrapper 也还在。所以"退役一个 launchd 服务"
必须按顺序做完四件事，缺一件都不算完成：

1. `launchctl bootout gui/$(id -u)/<label>`（label 从 plist 的 `Label` 或文件名取；多个 job 逐个 bootout）；
2. 把 plist 与 wrapper `cp` 到退役目录，**`ls` 确认副本已在盘上**；
3. `rm` 掉 `~/Library/LaunchAgents/*.plist` 与 PATH 里的 wrapper；
4. 三面验收：`ls ~/Library/LaunchAgents` 无该 label、`which <cmd>` 退出码 1、`pgrep -fl <name>` 退出码 1。

## 为什么

bootout 的成功信号只有"没有输出"，看不出 plist 还在、wrapper 还在；只要 plist 留在 LaunchAgents，
文件层面的残留就没清掉，而 wrapper 留在 PATH 里意味着 `which hermes` 仍旧命中。反过来，先 `rm` 再想备份
就不可逆了——所以顺序必须是"备份 → 核对 → 删除"，本次正是先 `cp` 到 `~/.hermes/retired-runtime-20261027/`、
`ls -la` 看到 `total 48` 的副本清单后，才执行 `rm`。

## 证据（本会话命令 ↔ 结果）

- `id -u` → `501`；`launchctl bootout gui/501/ai.hermes.gateway`、`launchctl bootout gui/501/ai.hermes.watchdog`
  → 均 `(Bash completed with no output)`（无回执，无法据此判断 plist 是否已处理）。
- `launchctl print gui/$(id -u)/ai.hermes.gateway`（停之前想查状态）在本会话被 auto 分类器超时挡掉、没跑成；
  之后改用 `launchctl list` 全局列表——输出很长，靠它判"label 已消失"还得再 grep。
- `mkdir -p /Users/zodyne/.hermes/retired-runtime-20261027` + `cp` 两个 plist 与
  `~/.local/bin/hermes{, -acp, -agent}` → 无输出；`ls -la .../retired-runtime-20261027/` → `total 48` 且列出副本
  ——**备份已落盘**这一步有回执。
- `rm ~/Library/LaunchAgents/ai.hermes.gateway.plist ...watchdog.plist`、`rm ~/.local/bin/hermes{,-acp,-agent}`
  → 无输出。
- 三面验收全部有回执：`ls /Users/zodyne/Library/LaunchAgents` → 列表里已无 `ai.hermes.*`；
  `which hermes hermes-acp hermes-agent` → `Exit code 1` + `hermes not found / hermes-acp not found / hermes-agent not found`；
  `pgrep -fl hermes` → `Exit code 1`（无匹配）；`ls ~/.local/bin` → 不再列出 hermes 三件套。

## 边界 / 反例

- 本会话**未验证**"只 bootout 不删 plist，下次登录是否会被 launchd 重新加载"——按 launchd 语义推断会，
  但没有本次实测证据；本条只主张"plist 是必须显式处理的持久化文件"这一点（bootout 后它确实还在）。
- 只覆盖用户级 `gui/<uid>` LaunchAgent；系统级 `LaunchDaemons` 需要 sudo 与 `system/<label>` domain，本次未涉及。
- 有 `KeepAlive`/`RunAtLoad` 的 job，bootout 后若有子进程（如本次的 searxng-mcp）要按进程名再确认；
  `pgrep -fl <name>` 的 `-f` 会匹配命令行里含该串的包装 shell，exit 1 可作"无残留进程"的负证据，exit 0 需复核 comm。
- 归档目录放在被退役产品自己的数据目录里（`~/.hermes/retired-runtime-<date>/`）便于随数据一起保留；
  若要连数据一起删，归档目录必须挪出该目录树。

## 失败信号（未来命中即该想起本条）

- `which <cmd>` 还能找到刚"删掉"的工具 → 只删了 wrapper 的一部分或 PATH 里还有别的副本。
- `ls ~/Library/LaunchAgents` 里仍有 `<label>.plist`，但你已经宣布退役完成。
- 重启后同一服务又起来了 → 当初只 bootout，没删 plist。
- 退役报告里只有"已 bootout"，没有任何 plist/wrapper/进程三面的验收输出。

---
id: ip-change-script-self-rollback-read-own-log
type: lesson
status: validated
scope: global
domain: device-debugging
tags: [systemd-run, rollback, network-change, log-verification, nmcli, remote-ops]
triggers:
  - "systemd-run / systemctl start 返回 Running as unit，就准备汇报变更已完成"
  - "远端改完 IP 后目标地址连不上或 ssh 超时，怀疑脚本压根没跑"
  - "自写的变更脚本带自检和自动回滚，要判断它这次是成功还是自己退回去了"
  - "日志尾出现 rolled back 时间戳（失败信号：变更被脚本自己撤销）"
  - "用一次性 unit 跑会改网络配置的脚本，怕 ssh 断掉看不到结果"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f92-f502-71b6-8c5b-bca3f2bd6d9e
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [ip-takeover-check-address-free-before-assign, host-ip-change-app-env-still-pins-old-ip]
---

# `systemd-run` 的 `Running as unit … LAUNCHED` 只证明单元启动了；带自动回滚的脚本会静默把变更撤回去，判生效必须读它自己的日志

**主张**：用 `systemd-run` 起一次性单元执行改网/改配置脚本时，命令返回 `Running as unit: setip201.service` + `LAUNCHED` **不是**变更成功的证据——它只说明单元被启动。脚本若自带「改完自检，不通就回滚」，失败路径会回到原状且没有任何非 0 退出（真正的退出码在单元里，ssh 侧看不到）。判定生效要做两件事：`tail` 脚本自己的日志找 `rolled back`/成功时间戳，再回读接口地址或目标端口。

**为什么**：把「单元已启动」当成「变更已落地」，会让下一步的失败（连不上新 IP）被误诊成「网络还没起来 / 再等一会儿」，于是重复等待、重复重启同一个脚本。回滚是脚本的正常收尾动作，不是异常，所以 ssh 命令本身 rc=0、日志也确有内容——唯一的区别只在那几行 `rolled back` 文本里。

**证据**（session 01a23f92 切片，命令 ↔ 结果）：
- 启动成功：上传并 `systemd-run` 后 → `[sudo] password for pudgetang: Running as unit: setip201.service LAUNCHED --- 等 15s ---`。
- 但目标地址没起来：`ssh -o ConnectTimeout=8 … <new-ip>` → `ssh: connect to host <new-ip> port 22: Operation timed out`；端口循环 → `<new-ip>: 22 不通`。
- 脚本自己的日志说明原因：`ssh … 'echo nanoradar | sudo -S -k tail -14 /root/set-ip-201.log'` → `[sudo] password for pudgetang: enp0s31f6 UP <old-ip>/24 === rolled back 2026-12-04T13:48:07+08:00 ===`——IP 已经退回 `.44`。
- 改脚本后重跑同一单元才真实生效：`[sudo] password … Running as unit: setip201.service --- 等 20s ---`，随后 `enp0s31f6 UP <new-ip>/24 … DNS: OK`，并能用密钥登录到 `.201`。

**边界 / 反例**：
- 本条不解释第一次回滚的触发条件（切片只给了日志尾，没给脚本判定分支）；引用时只能说「它回滚了」，不能说「因为某原因回滚」。
- 反方向也有坑：日志里有 `Connection successfully activated` / `UP <新地址>` 也可能只是中间态，脚本随后的自检仍可能回滚——所以要读**尾部的结论行**，而不是开头几行。
- 等待时长不能替代验证：本会话 `等 15s` 与 `等 20s` 都是人为等待，真正的判据只有「回读地址 + 目标端口/登录」。
- 若脚本没有独立日志（只写 stdout/journal），要先改成落盘日志再跑，否则 ssh 一断就失去全部证据。

**失败信号（未来命中即该想起本条）**：
- 汇报「已用 systemd-run 改好 IP」，但没有任何一次对被改主机的回读（`ip -4 -br a`、`nc`、`ssh`）。
- 改完连不上，第一反应是「再等久一点 / 再跑一次」，而没有去 tail 脚本自己的日志。
- 日志里出现 `rolled back` / 旧的 `UP <旧地址>` 行，却被当成上一次运行的残留而忽略。

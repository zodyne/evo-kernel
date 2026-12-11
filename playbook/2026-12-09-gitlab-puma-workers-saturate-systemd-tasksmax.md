---
id: gitlab-puma-workers-saturate-systemd-tasksmax
type: lesson
status: validated
scope: global
domain: gitlab-ops
tags: [gitlab, puma, systemd, tasksmax, fork, backup, 多核]
triggers:
  - "GitLab omnibus 装在高核数机器上，TasksCurrent 顶到 TasksMax（如 4915/4915），gitlab-backup 跑到一半失败"
  - "ps -u git 看到一堆 bundle 进程每个 nlwp 都是 40+，机器核数是 3 位数"
  - "gitlab-backup create 报 omnibus-ctl 的 Ruby backtrace，日志里没有明确的磁盘/权限错误"
  - "想给 GitLab 服务加 TasksMax，不知道是改 unit 还是改 /etc/gitlab/gitlab.rb"
  - "改完 puma worker 数后要判断是否真的生效（失败信号：只看到 gitlab-ctl reconfigure rc=0）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [gitlab-restore-backup-excludes-secrets-and-rb]
---

# 高核数机器上 GitLab 的 puma worker 数 × 每 worker 线程数会顶满 systemd TasksMax，备份随之失败

## 主张

GitLab omnibus 的 puma 默认按核数起 worker。核数上三位数时，`worker × ~43 线程/worker` 直接把 `gitlab-runsvdir.service` 的 `TasksMax` 顶满（实测 `TasksCurrent=4915 TasksMax=4915`，即打满无余量），此后 fork 失败、`gitlab-backup create` 挂掉。修法是两头一起调：`/etc/gitlab/gitlab.rb` 里 `puma["worker_processes"] = 8`，系统侧把 `TasksMax` 抬到 65535，`gitlab-ctl reconfigure` 后必须用 `TasksCurrent` 与 `ps -o nlwp` 双指标复验，而不是只看 reconfigure 的 rc。

## 为什么

`TasksMax` 是 cgroup 的**任务数**上限，不是内存或 CPU 上限；puma 每个 worker 是「1 进程 + 几十条 Ruby 线程」，所以 worker 数按核数线性涨、线程数再乘一个 40 量级的系数。4915 这种默认值在大核数机器上等于「刚好够跑起来、一点余量都没有」——平时不报错，一旦备份/迁移这类会临时 fork 的作业上来就撞墙，而且报错是 Ruby 侧的 backtrace，看不出是 cgroup 计数问题。

## 证据（切片命令 ↔ 结果）

- 打满：`systemctl show gitlab-runsvdir` 类探测 → `===UNIT=== ExecStart=/opt/gitlab/embedded/bin/runsvdir-start TasksMax=4915 ===SHOW=== TasksCurrent=4915 TasksMax=4915 Li`。
- 线程系数：`ps -u git -o pid,nlwp,…` → `2342172   43 bundle`（同批多行一致，gitaly 那条是 `112`）。
- 备份侧症状：`最新备份已 54h 未更新（阈值 36h）`；`gitlab-backup` 输出里出现 `from /opt/gitlab/embedded/lib/ruby/gems/3.0.0/gems/omnibus-ctl-0.6.0/lib/omnibus-ctl.rb:746:in 'run'` 的 backtrace（无磁盘/权限类错误）。
- 改法落盘：写进 `/etc/gitlab/gitlab.rb` 的注释原文 `# 104 核机器 puma 默认起 104 个 worker（约 4400 线程），会撞 systemd TasksMax=4915 导致 fork 失败、备份挂掉 puma["worker_processes"] = `，配合 systemd drop-in 的 `[Service] TasksMax=65535`。
- 前后对比：`READY after ~50s: 200 ===PUMA=== workers=8 workers 8 ===TASKS=== TasksCurrent=719 TasksMax=65535 65535 git threads: 304`。
- 持久化后复验：`===持久化配置=== puma["worker_processes"] = 8 [Service] TasksMax=65535 ===模拟 cron 原命令=== rc=0 cost=65s`；随后真实 `gitlab-backup` 走到 `Deleting backups/tmp ... done`。

## 边界 / 反例

- 「fork 失败导致备份挂掉」这条因果来自当时写进 `gitlab.rb` 的归因注释；切片里有打满的硬数字和改后能跑通的前后对比，但**没有单独做「只改 worker 数不改 TasksMax」的对照复现**，归因强度是「前后对比」而非「受控实验」。
- 把 `TasksMax` 抬到 `infinity`/65535 是兜底，不是优化：worker 数仍然应该按实际并发压下去（8 个 worker 在这台机器上 TasksCurrent 只到 719）。
- 改完只看 `gitlab-ctl reconfigure` 的 rc=0 会漏判：本次生效证据是 `workers=8` 与 `TasksCurrent=719`，reconfigure 的 `WARN: This release of Cinc Client became end of life` 只是噪声。

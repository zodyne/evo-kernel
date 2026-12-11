---
id: ssh-redirect-runs-in-local-shell-not-remote
type: lesson
status: validated
scope: global
domain: shell
tags: [ssh, 重定向, sudo, 大文件传输, 失败信号]
triggers:
  - "写 `ssh host 'sudo cat 大文件' > /远端/路径`，命令 0.7 秒就报 No such file or directory"
  - "通过 ssh 从远端 sudo 读 root-only 文件做传输，想一次写成一条命令"
  - "复制 5GB 级备份文件到另一台机器，纠结用 scp 还是 ssh 管道（scp 读不到 root:600 的原文件）"
  - "ssh 命令带重定向，输出文件出现在本机而不是目标机上"
  - "同一个重定向写法在本地跑得好，套上 ssh 就立刻失败（失败信号：耗时只有零点几秒）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [remote-ssh-missing-rg-arping-use-posix]
---

# `ssh host 'cmd' > /path` 里的 `>` 由**本机** shell 执行：目标在远端就得把写文件搬进远端

## 主张

`ssh host 'sudo cat f' > /target/x` 中 `ssh` 只负责把远端 stdout 搬回本地，`>` 是本地 shell 的重定向，`/target/x` 必须在本机存在。把远端路径写在这里，表现为**毫秒级**失败（`bash: /target/x: No such file or directory`，real 0m0.7s 量级），而不是传输到一半断掉。要落到远端磁盘，就得让写文件这一步发生在远端：远端 shell 里重定向、`| ssh host2 'cat > /target/x'`、或 `tee`。

## 为什么

失败得「太早」是最好用的判据：0.x 秒 + 一条本地 bash 的 ENOENT，说明远端那条 `sudo cat` 可能根本没被调用，也没传过一个字节。相反，真传输失败会出现在几十秒之后并带 `Connection reset` / 进度信息。这条容易误判成「远端目录不存在」，于是去远端反复 mkdir，白绕一圈。

## 证据（切片命令 ↔ 结果）

- 失败（重定向落在本地）：`time (printf '%s\n' 'nanoradar' | ssh -i ~/.ssh/id_ed25519 … pudgetang@<gitlab-host> "sudo -S -p '' cat /var/opt/gitlab/backups/17…' > /mnt/nano/tmp/gitlab-migrate/latest_backup.tar)`
  → `✗ bash: /mnt/nano/tmp/gitlab-migrate/latest_backup.tar: No such file or directory  real 0m0.738s`（0.738 秒，一个字节没传；`/mnt/nano` 在 43.91 上，不在发起命令的 Mac 上）。
- 成功（写文件在远端）：同样是 `… | ssh … 'sudo cat /var/opt/gitlab/backups/17…'`，结果 `real 0m55.897s`、`total 5.4G`；再跑一次 `real 0m50.676s`，落盘 `-rw-rw-r-- 1 nanoradar nanoradar 5.3G Dec  2 15:18 /mnt/nano/gitlab-migrate/1…`——文件属主是远端普通用户，说明写入发生在远端而不是本地重定向。
- 同一会话里另一路走的是「远端 `bash -c` 里重定向」：`ssh … "sudo -S -p '' bash -c 'tar czf /mnt/nano/gi…'"` → `BACKUP_OK`。

## 边界 / 反例

- 传输速率不是本条要证明的东西：5.3G / 51–56s（≈100 MB/s）只是这一对机器的链路能力，别当通用值。
- 如果目标路径在本机确实存在（比如先 `mkdir -p /mnt/nano/...` 于本机），本地重定向语法上没错，但会把数据写在本机——「命令成功但文件不在预期机器上」是同一根因的另一种表现。
- `scp` 不能替代这条：源文件是 `root:600`（`/var/opt/gitlab/backups/` 下的备份 tar），scp 以普通用户读不到，必须先 `sudo cat`。
- 用 `| ssh host2 'cat > /target'` 时，`target` 的属主/权限由 host2 上的登录用户决定；要 root 属主就得在远端加 `sudo bash -c`，别指望重定向帮忙。

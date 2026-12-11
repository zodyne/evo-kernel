---
id: msmtp-logfile-permission-denied-use-syslog
type: lesson
status: validated
scope: global
domain: mail
tags: [msmtp, apparmor, logfile, cron, 邮件告警, journalctl]
triggers:
  - "msmtp 报 cannot log to /var/log/msmtp.log: cannot open: Permission denied，但文件属主已经是 root"
  - "msmtp 发信 rc=0 却查不到日志、也确认不了到底投递了没有"
  - "给 cron 告警脚本接腾讯企业邮 / SMTP，用 /etc/msmtprc 且 logfile 指向 /var/log"
  - "想用 journalctl 找 msmtp 的投递记录，不确定要按哪个 identifier 过滤"
  - "msmtp 建了日志文件但一直是 0 字节"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: []
---

# msmtp 的 `logfile` 别指 `/var/log/msmtp.log`：改成 `syslog` 后用 `journalctl -t msmtp` 看投递

## 主张

把 msmtp 的 `logfile` 指向 `/var/log/msmtp.log` 时，即使该文件已存在且属主是 root，msmtp 仍报 `msmtp: cannot log to /var/log/msmtp.log: cannot open: Permission denied`，日志始终 0 字节、投递结果无从查证。改成 `logfile syslog` 后同一条发信 rc=0，记录落进 journal，用 `journalctl -t msmtp` 就能看到 host/port 与投递结果。

## 为什么

同批探测里 `ls -l /usr/bin/msmtp` 顺手打出了 `68 profiles are loaded. 62 profiles are in enforce mode.`——这台机器上 AppArmor 在跑，msmtp 的文件写入受 profile 路径限制，而不是受 Unix uid/属主限制。所以「把文件 chown 给发送用户」「先 touch 好日志文件」这类围绕权限位的修法都不解决问题；换日志 sink（syslog → journald）直接绕开被限制的路径。

## 证据（切片命令 ↔ 结果）

- 文件存在但为空：`ls -l /var/log/msmtp.log` → `ls: cannot access '/var/log/msmtp.log': No such file or directory log_ok -rw------- 1 root root 0 Dec  2 15:42 /var/log/`（建出来后 0 字节、`root:root 600`）。
- 失败原文：`===RESEND=== msmtp: cannot log to /var/log/msmtp.log: cannot open: Permission denied msmtp: log info was: host=smtp.exma…`——连 `log info` 都写不进去。
- AppArmor 在场：`ls -l /usr/bin/msmtp` 同批输出 `# group: syslog user::rwx group::rwx other::r-x 68 profiles are loaded. 62 profiles are in enforce mode.    /usr/bin/msm…`。
- 改法：`sed -i "s#^logfile…` → 复查配置成为 `syslog`，随后 `LOG_MAIL host           smtp.exmail.qq.com port           465 ===TEST=== rc=0`。
- 事后可查：`journalctl -t msmtp` → `-- Logs begin at Thu 2026-06-18 06:04:48 CST, end at Sat 2026-12-05 09:43:49 CST. -- Dec 05 09:43:46 nanoradar msmtp[275…`。

## 边界 / 反例

- 「是 AppArmor 拦的」这一步是**同批输出的旁证**（profile 计数 + 路径级拒绝），没有单独跑 `aa-complain` / 查 `/etc/apparmor.d/usr.bin.msmtp` 确认；但改 `logfile syslog` 后立刻 rc=0 这一点是硬的。
- `logfile syslog` 要求系统有 journald（systemd 系发行版默认有）；纯 rsyslog 老系统上对应的是 `/var/log/mail.log` 那一路，写法不能照抄。
- 走 syslog 后 `msmtprc` 里不要再留 `logfile ~/.msmtp.log` 的旧行，否则还是会在用户目录写一份（本条证据未覆盖该分支）。
- 这条只管「日志写不进去」；发信本身失败（认证/端口）的报错是另一类，`journalctl -t msmtp` 里会显示 `host=` 之后的 smtp 状态码。

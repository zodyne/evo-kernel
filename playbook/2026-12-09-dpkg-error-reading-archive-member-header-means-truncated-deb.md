---
id: dpkg-error-reading-archive-member-header-means-truncated-deb
type: lesson
status: validated
scope: global
domain: linux-packaging
tags: [dpkg, apt, deb, 截断, 大文件下载, gitlab]
triggers:
  - "apt-get install ./x.deb 报 E: Error reading archive member header，想查依赖/源"
  - "dpkg 报 read, still have N to read but none left"
  - "用 curl 下 1GB 级 deb 后直接装，装到一半报包格式错误"
  - "装本地 deb 前想先确认文件是不是拿全了（失败信号：只看 ls 有文件就装）"
  - "GitLab omnibus 这类大 deb 装失败，分不清是包坏了还是系统不满足"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [download-http-200-incomplete-verify-sha256, gitlab-restore-backup-excludes-secrets-and-rb]
---

# `E: Error reading archive member header` = deb 被截断，不是依赖问题：装前用 `dpkg-deb --info` 校验

## 主张

`apt-get install ./pkg.deb` 报 `E: Error reading archive member header`（常与 `E: read, still have N to read but none left` 一起出现）时，根因是**这个 deb 文件本身不完整**（下载被中断/被截断），不是依赖缺失、不是源配置、也不是 dpkg 版本问题。判据与验法是 `dpkg-deb --info <deb>`：能读出 `size <N> bytes` 与实际文件字节数一致才算拿全，然后再装一次就过。

## 为什么

dpkg 先解析 `ar` 归档头再逐成员解包；文件尾部缺失时控制成员能读、数据成员读不完，报错点落在「archive member header」上，看起来像包格式坏了。而 apt 的 `Reading package lists...` 那几行会把人往「源/依赖」方向带。此时任何 `apt-get -f install`、换源、`dpkg --configure -a` 都是在修一个坏文件，必然无效——本次就是下载中断留下的半截包。

## 证据（切片命令 ↔ 结果）

1. 装半截包失败：`sudo bash -c 'cd /mnt/nano/gitlab-migrate && dpkg -i …'` 的日志 → `Reading package lists... E: read, still have 38 to read but none left E: Error reading archive member header E: Could no…`。
2. 断点证据：中途 `ls -l` 是 `-rw-r--r-- 1 root root 1049624576 Dec  2 13:52 …/gitlab-ce_16.6.0-ce.0_amd64.deb`——比完整体积少了约 44 MB。
3. 校验（完整重下后）：`dpkg-deb --info gitlab-ce_16.6.0-ce.0_amd64.deb` → ` new Debian package, version 2.0.  size 1093498038 bytes: control archive=1773432 bytes.      437 bytes,    14 lines`；实际文件也是 `1093498038`。
4. 再装即过：`DEBIAN_FRONTEND=noninteractive … dpkg -i` → `Processing triggers for libc-bin (2.31-0ubuntu9.18) ... Processing triggers for systemd (245.4-4ubuntu3.24) ...`，随后 `gitlab-ctl status` 全 `run:`。

## 边界 / 反例

- 只有控制成员也坏（`dpkg-deb --info` 自己就报错）时才是真包格式问题；本条覆盖的是「info 能读、装的时候数据成员读不完」这一类。
- 字节数一致仍不排除内容被中间代理替换，强校验要用上游 SHA-256（见 `download-http-200-incomplete-verify-sha256`）。
- 大 deb 必须能续传/并发重下（本次最终改用 aria2c 多连接才拿全），单流 curl 的 `-m` 超时会把文件停在任意位置——这属于下载侧问题，不要混进来当 dpkg 问题排查。
- `gitlab-ce` 装完还要 `gitlab-ctl reconfigure`；`Processing triggers` 只是 dpkg 阶段的成功信号，不等于服务可用。

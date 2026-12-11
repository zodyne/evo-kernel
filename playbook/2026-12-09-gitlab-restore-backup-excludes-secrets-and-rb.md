---
id: gitlab-restore-backup-excludes-secrets-and-rb
type: lesson
status: validated
scope: global
domain: gitlab-ops
tags: [gitlab, backup, restore, secrets, 迁移, gitlab-secrets.json]
triggers:
  - "要把 GitLab 实例整体迁到另一台机器，正在拷 gitlab_backup.tar"
  - "restore 输出里有 are not included in this backup 的告警"
  - "迁移后 runner token / CI 变量 / 容器镜像凭据解不开，怀疑还原不完整"
  - "想确认 gitlab-backup create 的 tar 里到底装了什么（失败信号：只看到 tar 名就以为齐了）"
  - "只备份了 /var/opt/gitlab/backups 就以为能做灾难恢复"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [gitlab-migrate-verify-by-four-counts, gitlab-migration-http-remote-needs-new-creds]
---

# `gitlab-backup` 的 tar 不含 `gitlab.rb` 与 `gitlab-secrets.json`：迁移必须单独拷这两份

## 主张

`gitlab-backup create` 产出的 `<ts>_<date>_<ver>_gitlab_backup.tar` 只含数据库与仓库等数据目录（top-level：`backup_information.yml`、`db/`、`repositories/`…），**不含** `/etc/gitlab/gitlab.rb` 与 `/etc/gitlab/gitlab-secrets.json`；restore 自己也会打印 `are not included in this backup` 的告警。所以整机迁移 = tar + 这两份配置一起搬，缺一份都还原不出等价实例。

## 为什么

`gitlab-secrets.json` 里装的是 `gitlab_workhorse`、`gitlab_rails.db_key_base` 之类的加解密材料；`gitlab.rb` 里是 `external_url`、`backup_path`、smtp 等实例级配置。数据目录还原得再完整，加了密的列（CI 变量、token、runner 认证）没有同一份 secrets 就解不开；`external_url` 不改则新机仍指向旧地址。这也是为什么「文件拷完了」和「实例迁完了」是两件事。

## 证据（切片命令 ↔ 结果）

- tar 内容清单（无 secrets 无 rb）：`tar -xOf …_gitlab_backup.tar backup_information.yml` 与 `tar -tf` 类探测 → `--- top entries --- backup_information.yml db/ db/database.sql.gz repositories/ repositories/@snippets/ repositories/@sn…`。
- 元信息：`name: Etc/UTC   time: 2026-11-24 18:00:24.648123948 Z :gitlab_version: 16.6.0 :tar_version: tar (GNU tar) 1.34`——版本必须对齐（新旧实例都是 16.6.0）。
- restore 自带告警：`restore_rc=0 and are not included in this backup. You`。
- 迁移流程确实单独拷了两份：`cat /etc/gitlab/gitlab-secrets.json` → 落成 `-rw-rw-r-- 1 nanoradar nanoradar 19053 Dec  2 13:42 /mnt/nano/gitlab-migrate/gitlab-secrets.json keys: ['gitlab_workhors…`；配置侧写入后复查 → `===CONFIG=== external_url "http://<gitlab-host>:55211"  gitlab_rails["manage_backup_path"] = true`。
- 还原完成后能力面正常：`git clone http://<gitlab-host>:55211/tangfuqiang/wtr10_mss.git` 成功、`ssh -T git@<gitlab-host>` → `Welcome to GitLab, @tangfuqiang!`。

## 边界 / 反例

- 本条证据覆盖「备份里确实没有这两份」与「迁移时单独拷了它们」；**没有**做「不拷 secrets 会怎样」的对照实验，因果强度是「机制 + 告警原文 + 迁移后可用」。
- 只在同版本（16.6.0 → 16.6.0）上验证过；跨大版本 restore 官方要求先升到目标版本再还原，本条不覆盖。
- `gitlab.rb` 里如果写死了旧 IP（`external_url`），即使 secrets 对了，clone 地址、邮件里的链接仍会指向旧机——改完要 `gitlab-ctl reconfigure`。
- 备份 tar 落在 `/var/opt/gitlab/backups/`（`git:600` 权限目录）时，普通用户 scp 读不到，需要 `sudo cat` 之类的手段，别把它当成备份缺失。

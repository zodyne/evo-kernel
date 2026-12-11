---
id: gitlab-migrate-verify-by-four-counts
type: lesson
status: validated
scope: global
domain: gitlab-ops
tags: [gitlab, 迁移, 验收, gitlab-rails-runner, 对账]
triggers:
  - "GitLab 实例迁移/还原完，准备宣布『迁完了』"
  - "只验证了新站点 /users/sign_in 返回 200 就想收工（失败信号：登录页能开≠数据到了）"
  - "要拿一组可比对的数字证明迁出端与迁入端是同一批数据"
  - "对账时纠结用磁盘字节数还是对象计数（失败信号：字节数差 6% 就判迁移失败）"
  - "需要在内网 GitLab 上数 users/projects/groups/keys，但没有 admin token"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a234b7-6dbb-74bd-b666-4489ff66d82a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [gitlab-restore-backup-excludes-secrets-and-rb, gitlab-migration-http-remote-needs-new-creds]
---

# GitLab 迁移的验收口径是「users / projects / groups / keys 四元组 + latest_event」，不是磁盘字节数

## 主张

判 GitLab 迁移是否完成，用一次 `gitlab-rails runner` 打出 `users/projects/groups/keys` 四元组（再带一个内容时间戳如 `latest_event`），在迁出端和迁入端**逐位相相等**；同时用 `gitlab-rake gitlab:check` 全 `yes` 兜底。别拿 `/var/opt/gitlab` 的 `du` 字节数当等值判据——本次两台机器 251 个仓库目录对上了，但磁盘占用差约 6%（5,639,605,794 vs 5,290,473,825），字节数不等而数据是同一批。

## 为什么

登录页 200、`/explore` 200 只能说明 puma/nginx 起来了；`du` 字节数受仓库 GC/打包（packfile 重排）、日志、临时文件影响，天然不可比。而「对象计数 + 最新事件时间」是内容层的指纹：少了项目、少了用户、或还原停在中途，这四项里至少一项会掉，且它们不依赖页面登录会话，`gitlab-rails runner` 直接在实例内数。

## 证据（切片命令 ↔ 结果）

- 迁出端（43.44）：`gitlab-rails runner` 计数 → `===COUNTS=== users=23 projects=125 groups=25 keys=12`。
- 迁入端（43.91）还原后：`signin=200 explore=200 users=23 projects=125 groups=25 keys=12 public=6`——四元组逐项相等。
- 换一次口径复核（含内容时间戳）：`users=23 projects=125 groups=25 keys=12 latest_event=2026-11-25 08:17:57 UTC latest_commit_activity=2026-11-25 08:17:57`（与迁出端 `latest_event=2026-11-25 08:17:57 UTC` 一致）。
- 仓库一致性兜底：`gitlab-rake gitlab:c…` → `207/157 ... yes 3/158 ... yes 191/159 ... yes …`（逐项 `yes`）。
- 字节数不可比的反例：`44 repos: 251 5639605794` vs `91 repos: 251 5290473825`（目录数相同、字节数差 ~6%）。

## 边界 / 反例

- `keys`（SSH key）数相等只说明记录在，不代表私钥可用；本次另外用 `ssh -T git@<gitlab-host>` → `Welcome to GitLab, @tangfuqiang!` 与 `git clone` 走了一次真实认证。
- 四元组相等不等于每个仓库的文件都完好；强校验要再 `git fsck` 或抽样 clone（本次只抽样 clone 了一个公开项目）。
- 这套数字在**迁移前后都没有新写入**时才有判别力：迁出端一旦停服还继续被 push，计数会单边漂移。
- 实例规模不同（几百个项目以上）时 `gitlab-rails runner` 会偏慢，但仍是唯一不依赖 token 的计数入口。

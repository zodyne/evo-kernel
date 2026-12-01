---
id: docker-gitlab-rails-queries-local-instance-only
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, docker, gitlab-rails, instance-identity, diagnosis]
triggers:
  - "用 docker exec <容器> gitlab-rails runner 查项目/用户/runner 数量，得到 0 或 nil，准备判定「仓库/项目不存在」"
  - "同一台机器上既有本机 GitLab 容器（localhost:8929）又有局域网 GitLab（<lan-ip>:55211），要确认在查哪一台"
  - "git push 到内网 GitLab 的行为与容器里查到的状态对不上（失败信号：count/项目列表矛盾）"
  - "想绕过 API 直接翻 GitLab 数据库核对项目、可见性、提交数"
  - "排查 GitLab 权限/runner/项目缺失，手上同时有 SSH 远程、容器、网页三个入口"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ef7907c6-b843-4dc9-a9b5-471500e3382b
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [gitlab-private-project-api-404-not-missing, gitlab-version-from-help-page-embedded-json]
---

# `docker exec <容器> gitlab-rails runner` 只查本机实例的库，不能用来否证远端 GitLab 的项目状态

**主张**
本机 docker 里的 `gitlab` 容器和局域网那台 GitLab（`<lan-ip>:55211`）是两个完全独立的实例，各有自己的库。`docker exec gitlab gitlab-rails runner '…Project.count…'` 只读**本机实例**的数据：本次它返回 `count=0` / `projects=0`，而同一时刻远端 API（带 token）能列出 167 个项目、其中 `tangfuqiang/pcf_bundle_v2` 的 id=158。拿 `count=0` 去推「项目不存在」会直接得出错误结论。

**为什么**
`gitlab-rails runner` 是在容器里的 Rails 进程上执行，连的是容器自己的 PostgreSQL；它和远端实例之间没有任何共享。而且「项目不存在」和「这个实例还没有任何项目」在计数上长得一样（都是 0），一旦把它当存在性证据，后面的排查方向（重建项目、换 namespace、查权限）全是错的。

**证据（切片命令 ↔ 结果）**
- 本机容器侧：`docker exec gitlab gitlab-rails runner 'puts "count=#{Project.count}"; Project.limit(20).each { … }'` → `count=0`；另一条 `puts "runners=…groups=…projects=…"` → `runners=0 groups=0 projects=0`。
- 容器自身身份：`puts "version=#{Gitlab::VERSION}"; puts "users=#{User.count}"` → `version=18.11.12 users=2 user root admin=true user GitLabDuo admin=false`（只有 root 与一个 Duo 账号）。
- 远端侧同一时刻（`git credential fill` 取凭据后请求 API）：`---project--- { "id": 158, "path_with_namespace": "tangfuqiang/pcf_bundle_v2", "default_branch": "main", … }`；`---projects--- 167 tangfuqiang/ucm221-release … 163 tangfuqiang/afm761 … 158 tangfuqiang…`。
- 两者确实不同机：`lsof -nP -iTCP:55211` → `no local listener on 55211`，而 `arp -a | grep <lan-ip>` 有邻居项（<lan-ip> 在局域网，不是本机端口转发）。
- 本机实例的库后来才出现自己的项目，进一步说明不是同一份数据：`project=root/pcf_bundle_v2 default=main visibility=private branches=adaptive-mlp,board-timing,main … commits=134`（路径是 `root/…` 而非 `tangfuqiang/…`）。

**边界 / 反例**
- 如果目标仓库本来就托管在本机容器里（`ssh://git@localhost:2222/root/<repo>.git` 这类），`gitlab-rails runner` 就是最直接的查询手段，本条不适用。
- 容器名不一定叫 `gitlab`；`docker ps` 里可能有多个 GitLab 实例，先按端口/卷确认哪一个承载目标项目。
- `gitlab-rails runner` 对多行 Ruby 很挑（本次多次出现 `Please specify a valid ruby command or the path of a script to run.` 与 `undefined method … for nil`）；能一行写完就别写多行，失败了先怀疑命令封装而不是数据。
- 结论以「实例身份三件套」为准：`Gitlab::VERSION`、目标 `full_path` 是否存在、监听地址/端口。三者对不上就说明查错实例了。

**失败信号（未来命中即该想起本条）**
- `Project.count` / `projects=0` 与网页或 API 上刚看到的项目列表矛盾。
- 容器里 `find_by_full_path('<namespace>/<repo>')` 返回 nil，但 `git push`/网页能访问该仓库。
- 本机实例里的项目路径是 `root/...`，而远端 URL 里是 `tangfuqiang/...`。

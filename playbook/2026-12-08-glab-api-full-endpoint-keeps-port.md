---
id: glab-api-full-endpoint-keeps-port
type: lesson
status: validated
scope: global
domain: gitlab
tags: [glab, gitlab-cli, self-managed, port, api]
triggers:
  - "自建 GitLab 跑在非标准端口（如 8929），用 glab api 访问报 connection refused"
  - "glab api --hostname <裸 IP> 连不上，准备怀疑 token、代理或防火墙（失败信号）"
  - "给 glab 配 self-managed 实例，拿不准该用 --hostname 还是完整 URL"
  - "同一台 GitLab 用 curl 能通，用 glab 报 connection refused"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [docker-gitlab-rails-queries-local-instance-only, glab-subcommand-unrecognized-remote-host-use-api]
---

# `glab api --hostname <裸 IP>` 连不上非标准端口实例：把完整 `http://host:port/api/v4/...` 当位置参数

## 主张

自建 GitLab 监听了非标准端口时，`glab api --hostname <裸 IP>` 会在建连阶段失败（本次 `connection refused`）；
把**完整 base URL** 作为位置参数传给 `glab api`（`glab api http://<loopback>:8929/api/v4/version`）就通了。
端口是 endpoint 的一部分：不要只给 `--hostname` 让 CLI 按默认 scheme/端口去猜。

## 为什么

`--hostname` 覆盖的是主机名，不是完整 endpoint。省略端口时 glab 按默认端口建连，而实例只监听 8929；
失败发生在 TCP 建连，不在认证，所以报错里没有 token/权限线索，容易误判成凭据或网络问题。
本次先把两种调用放进同一个脚本对照，才把变量收敛到「端口有没有带上」。

## 证据（切片命令 ↔ 结果）

- 同一次探测里的两组 case：
  `cases = [(['api','--hostname','<loopback>','version'],'portless flag'), (['api','http://127.0.…` →
  `portless flag: connection refused full endpoint: HTTP authentication verified, version 18.11.12`
  （前者 `connection refused`，后者认证通过并返回实例版本 18.11.12）。
- 之后所有 API 读写都改用完整 URL：
  `base='http://<loopback>:8929/api/v4'` + `glab api "$base/projects/3"` →
  `{ "id": 3, "path_with_namespace": "root/prism", "visibility": "private", "empty_repo": true, … }`。
- 认证状态另用 `glab auth status` 查过（host 参数在切片里被截断）：先返回
  `GitLab no authenticated CLI session yet`，说明「有配置」与「连得上」是两件事。

## 边界 / 反例

- 切片没有记录 glab 实际尝试的默认端口（443/80），只记录了 `connection refused`；因此本条不断言
  「`--hostname` 一律丢端口」，只主张：**裸主机名失败时，改用完整 URL 可立即区分是端口问题还是凭据问题**。
- 如果实例就在 443/80，`--hostname` 可能本来可用；先用 `glab auth status --hostname <host:port>` 核对配置。
- 完整 URL 只解决 endpoint；权限仍由 token scope 决定（本次 token 是 `read_api`，只能读）。

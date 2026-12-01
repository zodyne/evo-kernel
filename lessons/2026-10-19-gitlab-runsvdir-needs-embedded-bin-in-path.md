---
id: gitlab-runsvdir-needs-embedded-bin-in-path
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, omnibus, runit, runsvdir, chpst, path]
triggers:
  - "手动起 /opt/gitlab/embedded/bin/runsvdir -P /opt/gitlab/service 之后没有任何服务进程"
  - "GitLab 服务目录里的 run 脚本报 ./run: 2: exec: chpst: not found"
  - "gitlab-ctl 还没就位（.gitlab-installed 缺失 / reconfigure 未跑），要在容器里手工拉起 omnibus 服务树"
  - "sv status 一片 down，runsvdir 子进程是 <defunct>"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:37b4c28f-2d95-46aa-8d78-bc71e9244275
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: []
---

手工跑 GitLab omnibus 的 `runsvdir` 前必须先把 `/opt/gitlab/embedded/bin` 放进 PATH；否则每个服务目录的 `run` 脚本 `exec chpst` 直接失败，服务树一个进程都起不来，而 `runsvdir` 本身不会因此报错退出。

## 证据

1. 不带 PATH 起：`timeout 6 /opt/gitlab/embedded/bin/runsvdir -P /opt/gitlab/service` → `./run: 2: exec: chpst: not found`（每条服务一行，重复刷）。
2. 带上 PATH 起：`docker exec -d gitlab sh -c 'export PATH=/opt/gitlab/embedded/bin:/opt/gitlab/bin:$PATH; exec /opt/gitlab/embedded/bin/runsvdir -P /opt/gitlab/service'` → `ps` 里出现 `44107 /opt/gitlab/embedded/bin/...` 子进程，`sv status /opt/gitlab/service/*` 正常返回状态。

## 边界

- 正常路径走 `gitlab-ctl`，它会自己设好 PATH，不会踩这个坑；本条只针对"绕过 gitlab-ctl 手工起服务树"（omnibus 包刚装完、`/etc/gitlab/.gitlab-installed` 还没就位、`gitlab-ctl reconfigure` 还没跑过的那段窗口）。
- 用 `docker exec` 前台跑 `runsvdir` 会因父进程退出留下 `<defunct>`（本会话见到 43785/44016 两个僵尸），要用 `docker exec -d` 起，起完再用 `sv status` 验，而不是只看 `pgrep runsvdir` 命中就算成功。

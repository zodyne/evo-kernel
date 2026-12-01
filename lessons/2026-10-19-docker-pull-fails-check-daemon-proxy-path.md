---
id: docker-pull-fails-check-daemon-proxy-path
type: lesson
status: candidate
scope: global
domain: docker
tags: [docker, registry, proxy, pull, docker-desktop]
triggers:
  - "docker pull 报 failed to resolve reference \"docker.io/library/<img>:latest\": failed to do request: Head https://registry-1.docker.io"
  - "buildx imagetools inspect 能拿到清单，但 docker pull 同一个镜像失败（失败信号：client 侧通、daemon 侧不通）"
  - "宿主 curl hub.docker.com /v2/repositories API 正常，但 docker pull busybox / docker run --platform 都在 resolve reference 处失败"
  - "Docker Desktop 上想确认 registry 出网到底走哪条代理"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:37b4c28f-2d95-46aa-8d78-bc71e9244275
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [2026-09-16-docker-image-arch-label-misleading-verify-uname]
---

`docker pull` 失败、但 `buildx imagetools inspect` 和宿主 `curl` 到 Hub API 都成功时，故障域在 **daemon 侧的 registry 出网通道**，不是 DNS/外网全断，也不是镜像名写错——先看 `docker info` 的 proxy 行，别急着重装 Docker Desktop 或改 DNS。

## 证据（同一会话、同一台机器）

1. client 侧能拿到清单：`docker buildx imagetools inspect gitlab/gitlab-ce:latest` → `Name: docker.io/gitlab/gitlab-ce...`（正常返回 manifest 信息）。
2. 宿主到 Hub 通：`curl 'https://hub.docker.com/v2/repositories/gitlab/gitlab-ce/tags?page_size=100&ordering=last_updated'` → 返回 tag 列表（`latest`、`19.5.0-ce.0` 等，含 archs/arm64 体积）。
3. daemon 出网指向 Docker Desktop 内建代理：`docker info | grep -iE 'proxy|registry'` → `HTTP Proxy: http.docker.internal:3128`、`HTTPS Proxy: http.docker.internal:3128`。
4. daemon 侧拉取全挂：`docker pull busybox:latest` → `Error response from daemon: failed to resolve reference "docker.io/library/busybox:latest": failed to do request: Head ...`；`docker run --rm --platform linux/amd64 ...` 同样卡在这条 resolve reference 上。

结论：`buildx imagetools inspect` 走 client 网络栈，`pull`/`run` 走 daemon 网络栈，两者结果相反就把问题钉死在 daemon 这条通道上（本机情况下是 `http.docker.internal:3128` 这一跳）。

## 边界

本会话**没有修好** daemon 代理：最终是靠宿主侧把产物下载下来（`curl` 分段拿 `.deb` → `docker cp` → 容器内 `apt-get install <本地 deb>`）绕过 pull，不是靠改代理。所以这条只主张"5 分钟内把故障域定位到 daemon"，不要读成"改代理即可修复"。

反例：如果 `buildx imagetools inspect` 也失败，那问题可能在 client 的 DNS/代理，本条的判据不适用。

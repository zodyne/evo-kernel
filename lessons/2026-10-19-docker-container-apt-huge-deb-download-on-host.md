---
id: docker-container-apt-huge-deb-download-on-host
type: lesson
status: candidate
scope: global
domain: docker
tags: [docker, apt, deb, rosetta, 大文件下载, gitlab]
triggers:
  - "容器内 apt-get install 一个 1GB+ 的 deb（GitLab omnibus 这种），进度长时间停在十几 MB"
  - "容器里下载大包反复失败或反复归零，想改在宿主侧下好再塞进去"
  - "ps 里 apt-get 前面挂着 /run/rosetta/rosetta（x86_64 镜像在 Apple Silicon 上被模拟）"
  - "想拆开『装得慢』到底卡在网络还是解包"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:37b4c28f-2d95-46aa-8d78-bc71e9244275
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [2026-09-16-docker-image-arch-label-misleading-verify-uname, docker-pull-fails-check-daemon-proxy-path]
---

容器内 `apt-get install` 超大 deb 卡住时，把 deb 移到**宿主**下载（可代理、可分段、可续传、可 sha256 校验），再 `docker cp` 进容器用 `apt-get install -y --no-install-recommends /var/cache/apt/archives/<deb>` 装本地包；这样安装阶段与容器网络解耦，剩下的只有解包/配置。

## 证据（GitLab CE 18.11.12，约 1.4GB）

1. 容器内跑安装脚本，跑了很久仍停着：`docker exec gitlab sh -c 'du -sh /opt/gitlab; du -sh /var/lib/dpkg; df -h /'` → `12M /var/lib/dpkg`（几乎没推进）。
2. 容器是 x86_64（模拟运行）：`ps` 里能看到 `1492 /run/rosetta/rosetta /usr/bin/apt-get`；另一容器 `docker exec searxng uname -m` → `x86_64`。
3. 宿主下载进度可测、可续：`total_bytes=465084416 percent=32.2% elapsed=920s rate=493KB/s eta=32min18s`。
4. 宿主侧先校验：`shasum -a 256 <deb>` → `06b9222...c34c1b6`。
5. 装入容器后从本地 deb 安装：`docker exec -d ... apt-get install -y --no-install-recommends /var/cache/apt/archives/gitlab-ce_18.11.12-ce.0_amd64.deb`，随后 `dpkg --configure -a`、`gitlab-ctl reconfigure` 都走完；容器最终 `Up ... (healthy)`，`curl --noproxy '*'` 访问 8929 返回 200。

## 边界

不要把这条读成"Rosetta 让 apt 变慢 N 倍"：本会话"慢"里同时混着**容器内网络不可代理**这一层（容器里 `env | grep -i proxy` → `none`，apt 走的是 USTC 镜像 + packages.gitlab.com 直连），两者无法从现有数据里拆开归因。本条只主张工程做法——把下载搬到宿主、把解包留在容器——以及在容器内重跑安装脚本属于无效重试。

反例：deb 只有几十 MB 且容器网络通畅时，直接在容器里 `apt-get install` 更省事，不必绕这一圈。

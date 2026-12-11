---
id: docker-pull-timeout-use-ubuntu-base-rootfs-tarball
type: lesson
status: validated
scope: global
domain: docker
tags: [docker, registry, rootfs, ubuntu-base, offline-build, sha256]
triggers:
  - "`docker pull --platform linux/amd64 ubuntu:22.04` 一直卡在 Pulling from library/ubuntu 然后 Command timed out"
  - "换 mirror.gcr.io 拉同一个基础镜像，同样 125s 拉不完（失败信号：换镜像站没解决问题）"
  - "要在 Apple Silicon 上做出 linux/amd64 的构建镜像，但 registry 通道不通"
  - "想用 ubuntu-base 的 tar.gz 当 Dockerfile 基础层，不确定从哪拿、怎么确认完整"
  - "以 ubuntu-base 起的容器里 curl/git 走 https 报证书错误（失败信号：精简 rootfs 没有 ca-certificates）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23afc-39b2-77e9-bcc0-8e3d70f8f378
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [docker-pull-fails-check-daemon-proxy-path, docker-run-client-timeout-container-keeps-running]
---

# pull 不动基础镜像时，用 cdimage 的 `ubuntu-base` rootfs tarball 当基础层（并自己校验 sha256）

## 主张

在这台机器上 `docker pull ubuntu:22.04` 走 daemon 的 registry 通道，125s 内都下不完（`mirror.gcr.io` 同样超时）；
但 `https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-amd64.tar.gz` 能拿到，
落盘后**在宿主机算 sha256 并与官方值对账**（本次 `242cd8898b33…`，与发行页 `sha256:04cb1bd95…` 一致），
再把它当作 Dockerfile 的基础层 / `docker import` 源，配 `--platform linux/amd64` 就能在 arm64 Mac 上得到可运行的 amd64 构建镜像。
代价是精简 rootfs 里没有 `ca-certificates`，后续任何 https 拉取要先补。

## 为什么

`docker pull` 的失败域在 daemon 侧出网（见 related），而 `cdimage.ubuntu.com` 与普通 curl 同一条链路，可达性好得多；
`ubuntu-base` 就是官方最小 rootfs，语义上等价于 `ubuntu:22.04` 的内容基础，只是不带 apt 缓存/证书/工具。
关键区别是：tarball 下载可断点、可在宿主机校验哈希，而 pull 失败时你既看不到进度也无从验证。

## 证据（切片命令 ↔ 结果）

- `docker pull --platform linux/amd64 ubuntu:22.04` → `✗ 22.04: Pulling from library/ubuntu … 4725194cdf49: Download complete … Command timed out af…`。
- `docker pull --platform linux/amd64 mirror.gcr.io/library/ubuntu:22.04` → `✗ 22.04: Pulling from library/ubuntu … Command timed out after 125 seconds`。
- 备选源探测：`for u in … 'https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-amd…'` →
  `--- Docker base alternatives ---` 下该 URL 有响应（同批 curl 到 armkeil/blob、github/cmake 均 `curl: (28)` 超时）。
- 落盘+校验：`python3 fetch-sdk-assets.py --direct --jobs 8 ubuntu` →
  `242cd8898b33ea806ef5f13b1076ed7c76f9f989d18384452f7166692438ff1a  ubuntu-base-22.04.5-base-amd64.tar.gz  sha256:04cb1bd95…`。
- 以此为基的镜像可用：`docker run --rm --pull=never --platform linux/amd64 maw0101-base:sdk-manual-22.04-amd64 /bin/sh -c 'ls -l /etc/ssl/certs/ca-certificates.crt; dpkg-query …'`
  → `ls: cannot access '/etc/ssl/certs/ca-certificates.crt': No such file or directory` / `dpkg-query: no packages found matching …`
  （镜像存在、shell 可执行，同时暴露缺证书这件事）。

## 边界 / 反例

- 不是所有 pull 失败都该走这条路：先分清 `failed to resolve reference …` / `failed to do request`（daemon 代理路径，见 related）
  与本次的 `Pulling … Command timed out`（能连上下到一半）；前者优先查代理，后者才考虑绕开 registry。
- `ubuntu-base` 里没有包索引缓存，`apt-get update` 仍需能出网；本次后续步骤照样要做镜像/源替换，不是"拿到 tarball 就万事大吉"。
- 该 tarball 是 amd64 的；要 arm64 基础层得换 `-arm64` 变体，别混用（`--platform` 只影响拉取/执行，不改变 tarball 架构）。

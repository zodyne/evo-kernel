---
id: embedded-platform-image-arch-mismatch
type: fact
status: validated
scope: global
domain: tooling
tags: [docker, embedded-platform, arm64, platform, toolchain]
triggers:
  - "用 embedded-platform:unified 容器跑交叉工具链探针"
  - "docker run 报 Unable to find image locally，但 docker images 里明明有（失败信号）"
  - "想加 --platform linux/amd64 解决架构问题"
  - "容器里 uname -m 与 docker image inspect 的架构对不上"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
---

# embedded-platform:unified 不要加 --platform：元数据 arm64，容器内实际 x86_64

## 主张

`embedded-platform:unified` 不要加 `--platform`：镜像元数据是 `linux/arm64`，容器内 `uname -m` 实际是 `x86_64`；指定 `--platform linux/amd64` 会因本地没有 amd64 镜像而 `exit=125`（Unable to find image ... locally）。

## 为什么

镜像的 metadata 与内部真实架构不一致（本机这份容器实际以 x86_64 运行）。加 `--platform linux/amd64` 会让 docker 去找一个本地不存在的 amd64 变体，直接失败；不加 platform 直接跑反而正常出探针结果。

## 证据（切片命令 ↔ 结果）

- `docker image inspect embedded-platform:unified --format '{{.Os}}/{{.Architecture}} {{.Variant}}'` → `linux/arm64 v8`。
- `docker run --rm embedded-platform:unified bash -c '. /etc/os-release; ...'` → `container OS: Ubuntu 20.04.6 LTS (x86_64)`。
- 带 `--platform linux/amd64` 的重跑 → `exit=125 ... Unable to find image 'embedded-platform:unified' locally`。
- 结论写入 `docs/01-cpp-standard-and-toolchains.md` §1：「镜像元数据标的是 linux/arm64，但 uname -m 实际是 x86_64。所以不要加 --platform…」。

## 边界

- 针对本机这份 12.4 GB 的 `embedded-platform:unified`（2026-09-30 快照，7e462d4ec637）；镜像重建/重新导入后需复核。
- 容器里跑 ARM 交叉编译器（arm-linux-gnueabihf-g++ 等）不影响本结论——那是交叉工具链，与宿主容器架构是两回事。

---
id: docker-bind-mount-macos-system-path-copy-into-scratch
type: lesson
status: validated
scope: global
domain: docker
tags: [docker, bind-mount, macos, fonts, file-sharing, libreoffice]
triggers:
  - "docker run 用 -v / --mount 挂宿主目录，daemon 报 invalid mount config for type \"bind\": bind source path does not exist，但宿主上 ls 明明存在"
  - "要把 macOS 的 /System/Library/Fonts 喂给 Linux 容器做字体替换或渲染"
  - "容器里跑 LibreOffice / pandoc / headless 排版工具，需要宿主系统字体"
  - "Apple Silicon 上 Docker Desktop 挂载失败，怀疑路径不在文件共享白名单里"
  - "想把一批宿主文件交给容器，但不想改变宿主目录结构"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239ca-ce74-75ce-8eef-5d181559f30f
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [docker-recipe-paths-must-be-container-paths, docker-container-apt-huge-deb-download-on-host]
---

# Docker 挂 macOS /System/Library 会报 "bind source path does not exist"：先把文件 cp 进工作区再挂

## 主张

`docker run --mount type=bind,src=/System/Library/Fonts/...` 会直接失败，报
`docker: Error response from daemon: invalid mount config for type "bind": bind source path does not exist: /System/Libra…`——
尽管该路径在宿主上确实存在。原因是 daemon 跑在 Linux VM 里，只看得见 Docker 文件共享范围内的路径，`/System` 不在其中。
正确做法：`mkdir -p "$scratch/fonts" && cp /System/Library/Fonts/Supplemental/Georgia*.ttf "$scratch/fonts/"`，
把需要的文件先复制进工作区（本次是 `$PWD/.ppt-review.XXXXXX`）再挂载该工作区。

## 证据（切片命令 ↔ 结果）

- 失败：`docker run -d --rm --name ppt-review-natalie-nibv1d --mount "type=bind,src=$s…"` → `✗ docker: Error response from daemon: invalid mount config for type "bind": bind source path does not exist: /System/Libra…`。
- 改法：下一条命令里 `mkdir -p "$scratch/render" "$scratch/fonts"; cp /System/Library/Fonts/Supplemental/Georgia*.ttf "$scratch/fon…"`，容器当即起来并返回 id `828a8feab114ede5e22489fdee3385af9a9c9c89e17ddcccaf6e5493f9680488`。
- 起来后确实在跑：`docker ps --filter name=ppt-review-natalie-nibv1d` 有该容器，`renderer.log` 里开始出现 `Get:1 http://ports.ubuntu.com/…` 这类容器内下载。

## 为什么

`bind source path does not exist` 这句话极容易被读成「我路径拼错了」，于是浪费时间在核对宿主路径；真实原因是宿主路径集与 VM 内可见路径集不同，存在性检查发生在 VM 侧。把文件复制到工作区（一个已共享的目录）里，等于把「宿主路径」转换成「VM 可见路径」，一次就通。

## 边界 / 反例

- 本次只观测到 `/System/Library/...` 这一类；没有验证改 Docker Desktop 文件共享设置能否直接挂 `/System`。
- 反过来说：`~/Desktop`、`$PWD` 下的路径本次可挂（scratch 就在 `~/Desktop/糖糖比赛` 下），别把本条推广成「macOS 上 bind mount 全都不可用」。
- 复制大目录（如整套字体库）会拖慢启动；只需要几个 ttf 时按 glob 精确复制。

## 失败信号

- `invalid mount config ... bind source path does not exist` 且该路径在宿主 `ls` 可见。
- 换成 `--mount type=bind` 后仍然同样报错（说明不是语法问题，是可见性问题）。

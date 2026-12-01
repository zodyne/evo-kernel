---
id: docker-find-program-app-bundle-silent-build
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, docker, macos, find-program, silent-failure, build]
triggers:
  - "macOS 上 CMake 用 find_program 定位 docker，构建退出码 0 但 out/ 里找不到任何目标产物（.o/.xer5f/.appimage）"
  - "cmake --build 输出里出现 [com.docker.backend] 字样（失败信号）"
  - "CMakeCache.txt 里 xxx_DOCKER_EXE 指向 /Applications/docker.app/Contents/MacOS/com.docker.backend"
  - "容器化/委派式构建『成功』却没有真实编译步骤，想查 docker 二进制是不是选错了"
  - "评审跨平台 CMake 工程里用 find_program(docker) 选后端可执行文件的地方"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [docker-recipe-paths-must-be-container-paths]
---

# macOS 上 find_program(docker) 会选中 Docker.app 包内的 com.docker.backend：构建「成功」但什么都没编

## 主张（一句话）

在 macOS 上，CMake `find_program(docker)` 可能解析到 `/Applications/docker.app/Contents/MacOS/com.docker.backend`；该程序忽略全部参数并以 0 退出，于是委派给 docker 的构建看起来成功、实际一个编译步骤都没跑。判据是 CMakeCache 里的可执行文件路径、日志里的 `[com.docker.backend]` 字样、以及零产物；修法是不采信 find_program 的直接结果，明确选用真正的 docker CLI（或先验证候选可执行文件）。

## 为什么

Docker Desktop 以 `.app` 目录形式存在，包内有 Mach-O 可执行文件，`find_program` 不区分「CLI」与「app 内部后台进程」。`com.docker.backend` 会忽略 `run`/`--rm` 等参数直接返回 0，等价于空操作；构建系统若只看退出码，这种失败是静默的，只有产物缺失才暴露。

## 证据（切片命令 ↔ 结果）

- 失败：`time cmake --build --preset macos-docker --target mss -j6 2>&1 | tail -12` → `[2026-10-12T07:38:32.957614000Z][com.docker.backend] monitor exited: /Applications/docker.app/Contents/MacOS/com.docker.…`（切片截断），没有任何编译行。
- 零产物：`cd out/cmake/macos-docker && ls -la *.xer5f *.map 2>&1; find obj -name '*.oer5f' | wc -l; …` → `(eval):1: no matches found: *.xer5f`、`0`。
- 定位：`grep -n "AFM_DOCKER_EXE" CMakeCache.txt` → `25:AFM_DOCKER_EXE:FILEPATH=/Applications/docker.app/Contents/MacOS/com.docker.backend`；同一命令里 `which -a docker` 显示真正的 CLI 是 `/usr/local/bin/docker`。
- 修复后同一命令：`time cmake --build --preset macos-docker --target mss -j6` → 出现 `[ 92%] [mss] mss/mssgenerated/ti_drivers_config.c`、`[ 96%] …` 等真实编译步骤，随后产出 `awr2x44P_mmw_demoDDM.appimage`（hash 与基线 `bba0320dee978e2c…` 一致）。
- 会话写进文档的结论（`docs/BUILD.md` diff）：`- **macOS 上 find_program(docker) 会把 Docker.app 应用包当成可执行文件**，解析成 com.docker.backend：它忽略所有参数、退出码 0，于是构建「成功」却什么也没编……`

## 边界 / 反例

- 同一台机器上 `which docker` 给出 `/usr/local/bin/docker`，不代表 CMake 会选它；判断必须以 CMakeCache 里的实际路径为准。
- 如果构建脚本用绝对路径调用 docker CLI、或本来就不经 find_program，本条不适用。
- 退出码 0 不能当成功判据：本例 CMake 全程 rc=0，但对象文件数为 0；同平台 Docker Desktop 的候选路径可能不同，换机需重新确认。

---
id: cmake-orchestration-avoid-posix-sh-windows
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, windows, posix-shell, cross-platform, orchestration]
triggers:
  - "CMake 编排层（自定义目标/子构建）用 shell 脚本承载逻辑，还要支持 Windows 原生构建"
  - "Windows 上 sh: command not found / 编排脚本无法执行（失败信号）"
  - "把只在 Linux/Docker 验证过的编排脚本迁移到跨平台，纠结逻辑放 sh 还是 CMake 脚本"
  - "仓库里同时存在 docker/*.sh 与 docker/*.cmake 两类编排入口，要判断该删哪个"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:d38c7bfb-ed0e-4021-88aa-3776207f28b4
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
---

# CMake 编排层不要依赖 POSIX shell，才能走 Windows 原生构建

**主张**：把子构建/环境校验逻辑放进 `docker/build-core.sh`、`docker/verify-env.sh` 这类 POSIX shell 脚本，会让「Windows 原生构建」这条路径在调用脚本处直接失败（Windows 没有 sh）。这部分逻辑应改用 `cmake -P` 脚本（或 CMake 内建命令 `execute_process` / `file()` 等）承载。本会话删除了这两个 .sh、补上 `docker/verify-env.cmake`，提交信息记为「编排层去掉 POSIX shell 依赖，Windows 原生路径才真正可用」。

**为什么**：CMake 本身在三种宿主上都能运行，编排层引入 sh 等于给可移植性开了个只在 POSIX 上满足的洞——Docker/Linux 全绿也发现不了，只有到 Windows 原生才暴露。

**证据（本会话命令 ↔ 结果逐字）**：
- `git rm -q docker/build-core.sh docker/verify-env.sh && echo "已删除两个 POSIX-only 脚本" && ls docker/` ↳ `已删除两个 POSIX-only 脚本 image-manifest.json snapshot.cmake verify-env.cmake`。
- 提交 `125c1c3 编排层去掉 POSIX shell 依赖，Windows 原生路径才真正可用`（切片只有提交标题与文件变更，未在 Windows 实跑）。

**边界 / 反例**：
- 本条依据本次迁移的提交记录与取舍（verified_by: human），没有 Windows 实机复现；换平台前仍应实跑一次验证。
- 只在容器/Linux 内消费的编排可以用 sh，但要在文档/命名上把它排除出 Windows 原生路径。
- 容器内 recipe 的宿主路径域问题是同轮发现的另一个坑（见 `docker-recipe-paths-must-be-container-paths` 提案），两者互不替代。

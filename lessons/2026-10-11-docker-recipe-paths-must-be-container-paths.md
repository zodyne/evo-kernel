---
id: docker-recipe-paths-must-be-container-paths
type: lesson
status: candidate
scope: global
domain: docker
tags: [cmake, docker, bind-mount, path, cross-platform]
triggers:
  - "CMake 自定义命令里 docker run -v <host>:/src -w /src 执行脚本，报 sh: 0: Can't open /Users/.../<script>（失败信号）"
  - "把宿主绝对路径写进容器内执行的命令行参数（脚本路径、输出路径、输入文件）"
  - "容器里挂载点不是宿主原路径（如 /src），recipe 却沿用宿主机路径"
  - "Linux/Docker 里构建厂商工程，自定义命令封装出错、报错又指向一个『明明存在』的文件"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d38c7bfb-ed0e-4021-88aa-3776207f28b4
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
---

# 委派进容器的 recipe，参数必须是容器内路径

**主张**：CMake recipe 用 `docker run --rm -v <host>:/src -w /src ... sh /path/script.sh` 把构建委派进容器时，容器内只存在挂载点下的路径；继续传宿主绝对路径（`/Users/.../docker/build-core.sh`）会得到 `sh: 0: Can't open /Users/.../docker/build-core.sh`——报错像「找不到脚本」，实际是路径域用错了。在容器执行边界要把宿主路径换算成 `$MOUNT/相对路径`（或统一用相对路径 + `-w`）。

**为什么**：宿主机上该文件明明存在，报错也不提示「这是容器看到的文件系统」，很容易误判为脚本被删/权限问题，排查方向错。

**证据（本会话命令 ↔ 结果逐字）**：
- 失败：`rm -rf build && cmake -S . -B build && cmake --build build` ↳ `exit=2 [ 33%] AFM761: 构建 arm sh: 0: Can't open /Users/zodyne/Dev/afm761-dev/docker/build-core.sh make[2]: ***`。
- 对照 recipe：`rg -n "docker run" build/CMakeFiles/firmware-arm.dir/build.make` ↳ `71: docker run --rm -v /Users/zodyne/Dev/afm761-dev:/src -w /src ...`（宿主仓挂在 `/src`，容器里不存在 `/Users/...`）。
- 后续该编排层被改写（`git rm docker/build-core.sh docker/verify-env.sh`），宿主路径域问题随之消失。

**边界 / 反例**：
- 宿主路径出现在 `-v` 参数里是正确的（挂载源由 docker 在宿主侧解析）；只有传给容器内进程的 argv 才必须换成容器路径。
- `-w /src` 只改工作目录，不会让 `/Users/...` 变成合法路径；相对路径也必须在 `-w` 的目录域内解析。

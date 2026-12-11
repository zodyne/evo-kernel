---
id: docker-run-client-timeout-container-keeps-running
type: lesson
status: validated
scope: global
domain: docker
tags: [docker, timeout, container-lifecycle, build, long-running]
triggers:
  - "`docker run … bash /out/rebuild.sh` 这类长构建被工具报 Command timed out after N seconds"
  - "超时后准备原样重跑同一条 docker run（失败信号：会叠出两份构建互相抢 CPU）"
  - "想用 `docker top <名字>` / `docker logs <名字>` 回看超时那次构建，却报 No such container"
  - "部署脚本已返回，但 docker ps 里还有上一轮的构建容器在 Up"
  - "容器里跑编译，宿主机 artifacts 目录日志看起来只写了一半"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23afc-39b2-77e9-bcc0-8e3d70f8f378
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [docker-pull-fails-check-daemon-proxy-path]
---

# `docker run` 被客户端超时掐断 ≠ 容器停止；`--rm` 也不会替你清理

## 主张

前台 `docker run` 被工具超时杀掉时，**容器里的构建继续跑**：本次 `Command timed out after 300 seconds` 之后，
`docker ps` 仍能看见 `eager_lewin  Up 56 minutes  "/bin/bash /out/rebu…"`——即客户端放弃后它又跑了约 50 分钟。
`--rm` 只是 daemon 侧"退出即删"，退出前一直在，所以那一刻既没有清理、也没有稳定句柄：等回头 `docker top eager_lewin` 时容器已自行退出并被删掉，
报 `No such container`。长构建要么 `-d --name` 起在后台再轮询 `docker inspect`/宿主侧日志，要么超时后**先** `docker ps`（`--filter ancestor=<img>` 比按名字可靠）再决定 kill 还是接管。

## 为什么

`docker run` 的前台进程只是 attach 的 client，client 收 SIGKILL 不影响容器内 PID 1；`--rm` 由 daemon 在容器退出时执行。
于是"命令超时了"被误读成"构建失败了"，重跑会叠出第二份构建抢 CPU/磁盘，而真正想要的结果可能早已写进挂载目录；
反过来，想按名字回看现场时容器可能刚好退出消失，让人以为"什么都没跑过"。

## 证据（切片命令 ↔ 结果）

- `docker run --rm --pull=never --network=none --user "$(id -u):$(id -g)" --mount … /bin/bash /out/rebuild…` → `✗ Command timed out after 300 seconds`。
- 紧接着 `docker ps -a --filter ancestor=maw0101-dev:13.3.rel1 --format '{{.Names}}\t{{.Status}}\t{{.Command}}'` →
  `eager_lewin  Up 56 minutes  "/bin/bash /out/rebu…"`；同时 `ls -la artifacts/docker-build-20261203-162201-p7ca20` 只有部分产出。
- 再一条 `docker top eager_lewin -eo … ; docker logs --tail 40 eager_lewin` → `✗ Error response from daemon: No such container: eager_lewin`（两条都报同一错）。
- 同一模式第二轮又复现：脚本已返回，`docker ps` 里仍有 `elegant_poitras  maw0101-dev:sdk-manual-10.3  Up 11 minutes`；
  随后用 `cid=a45753df6a70` + 同一个 `/out` 挂载重新 attach 补跑剩余组合，矩阵最终全 OK（说明容器产物是可靠的，缺的只是接住它的方式）。

## 边界 / 反例

- 容器若在超时后很快退出，`--rm` 会立刻删除，"超时后再 ps 还能看见"并不保证；正因不可预期，别把"看不见"当成"没跑过"。
- 交互式/短命令（`docker run --rm img echo hi`）不受此坑影响：它本来就在秒级退出。
- 本条不主张"容器一定跑完了构建"——本次 13.3 那轮最终仍是个失败构建；要下结论得看挂载目录里的 `build.log`，不是看容器状态。

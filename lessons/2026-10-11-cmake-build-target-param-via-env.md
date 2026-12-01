---
id: cmake-build-target-param-via-env
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, cmake-build, variables, environment-variable, snapshot-tag]
triggers:
  - "给 cmake --build 的某个 target 传参数，习惯性写成 --target <t> -DVAR=..."
  - "cmake --build 输出 usage/帮助文本并以非零退出，但看命令行又找不出语法错误（失败信号：-D 被 build 模式当成非法参数）"
  - "构建期 target 需要按次变化的值（tag/输出路径/开关），而 configure 阶段无法预先确定"
  - "文档/脚本里写着 cmake --build <dir> --target <t> -DAFM761_XXX=... 准备照抄执行"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d38c7bfb-ed0e-4021-88aa-3776207f28b4
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
---

# `cmake --build --target` 不接受 `-D`：构建期参数要用环境变量传

**主张**：`cmake --build <dir> --target <t> -D<VAR>=...` 不会把变量传进目标——cmake 在 build 模式不解析 `-D`，直接打印 usage 并非零退出。需要「每次构建时」给 target 传参（如镜像 tag、输出名），让 target 从环境变量读取，调用侧写 `VAR=value cmake --build <dir> --target <t>`。

**为什么**：`-D` 是 configure 阶段（`cmake -S/-B`）的 cache 变量语法；build 模式只接受生成器的通用选项，把 -D 塞进 `--build` 命令链会报错落空。本会话正是把 tag 从 `-D` 改为环境变量后才打标成功。

**证据（本会话命令 ↔ 结果逐字）**：
- 失败：`cmake --build build/macos-docker --target snapshot_tag -DAFM`（切片截断）
  ↳ `=== 测 snapshot_tag（打标可逆，不推送）=== = Restore/resolve package references during build. -v, --ver`（cmake 打印 usage，命令未生效）
- 成功：`cmake -S . -B build/macos-docker >/dev/null 2>&1 && AFM761_SNAPSHOT_TAG=v1 cmake --build build/macos-docker --target snapshot_tag 2>&1 | tail -4`
  ↳ `[100%] AFM761: 镜像快照 snapshot-tag -- AFM761: 已打标 embedded-platform:snapshot-v1 [100%] Built target snapshot_tag`
- 落地提交：`c318585 快照 tag 改用环境变量传入（cmake --build --target 不接受 -D）`。

**边界 / 反例**：
- `-D` 放在 configure 命令（`cmake -S . -B build -DVAR=...`）上完全合法，本条只针对 build 模式。
- 环境变量对 target 生效的前提是 CMake 脚本里显式读 `$ENV{VAR}`；只 export 环境变量不会自动变成 cache 变量。
- 与「每次 configure 都改参数」相比，环境变量不写进 CMakeCache、不需要重新 configure，适合可逆的打标类操作。

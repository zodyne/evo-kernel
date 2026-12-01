---
id: algommw-cmake-check-target-full-gate
type: lesson
status: candidate
scope: project:algommw
domain: ci-cd
tags: [cmake, check-target, pytest, ctest, algommw, ci]
triggers:
  - "给 algommw 搭 CI/CD，不知道该让流水线跑什么命令"
  - "想在本地一条命令跑 algommw 全套验收门（构建 + 测试）"
  - "预估 algommw 测试门在 CI 上的耗时（会不会太慢挡住每次 push）"
  - "自己拼 cmake/ctest/pytest 多步命令，担心漏掉 py 测试门（失败信号）"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:86d4921d-1bc8-4d32-a3a0-c971c9b6bd42
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# algommw 已有一条 CMake 聚合门（CHECK_STEPS，含 pytest），CI 直接复用即可

## 主张

algommw 仓库的 `CMakeLists.txt` 用 `CHECK_STEPS` 把验收步骤聚合成 CMake 目标，其中包含
`${PYTHON3} -m pytest ...`；从零配置构建并跑这条门实测 `rc=0`、`100% tests passed out of 30`、
`Total Test time (real) = 15.05 sec`。给该仓库搭 CI 时可以直接复用这条门，不必自己把
cmake/ctest/pytest 逐条重拼。

## 为什么

CI 流水线的第一步是「找出现有的权威验收命令」，而不是新写一套。仓库若已把门聚合进 CMake
（`CHECK_STEPS` 数组 + 逐条 `COMMAND`），流水线脚本只需调用它，既避免漏条目，也让本地与 CI
用同一条判据。15s 量级的门也说明它适合每次 push 触发，不需要拆分成 nighty。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- `sed -n 80,125p CMakeLists.txt; echo "--- capture sizes"; ...` 打出：
  `APPEND CHECK_STEPS COMMAND ${PYTHON3} -m pytest`
  （说明门由 CHECK_STEPS 聚合、内含 python pytest 调用）。
- `(time (cmake -S . -B /private/tmp/claude-501/.../scratchpad/cibuild >/dev/null && cmake --bui…`
  结果：`build rc=0  100% tests passed out of 30  Total Test time (real) =  15.05 sec`
  （在仓库外的 scratch 目录从零构建并跑门，全过，墙钟约 15s）。
- 同会话末条结论：「这个仓库已经有一条命令跑全套门的 check 目标，CI 只需要把它搬到服务器上」。

## 边界 / 反例

- 切片把长命令尾部截断，未直接看到最终 target 名（`check`）与末尾的 `ctest` 调用；
  `100% tests passed out of 30` 是切片里实际打出的结果行，target 名以仓库现状为准。
- 这次只验证了「本机无外部数据依赖时门能全绿」；依赖外部数据的对拍/端到端部分不在
  这 30 项内（见同会话关于 mmwlab / SR61 数据的证据），CI 上要另行处理。
- 机器/工具链变化后 30 项的组成可能变，别把「30 项」当固定契约。

## 失败信号（未来命中即该想起本条）

- 给 algommw 写 CI 时正打算手写 `cmake && ctest && pytest` 多步脚本，却不知道仓库已有聚合门。
- 本地跑了一堆命令说「验收通过」，但说不清是否与仓库既有门等价、有没有漏 py 测试。

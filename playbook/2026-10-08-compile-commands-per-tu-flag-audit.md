---
id: compile-commands-per-tu-flag-audit
type: lesson
status: validated
scope: global
domain: build-system
tags: [cmake, compile-commands, flags, per-tu, audit]
triggers:
  - "要验证 -fno-exceptions / -fno-rtti / -ffp-contract=off / -O3 这类编译旗标是否真的覆盖了所有目标"
  - "仓库宣称『全库按同一套编译选项构建』，但只看过顶层 CMakeLists 或核心 target（失败信号）"
  - "审计 C/C++ 混合工程，想知道每个 TU 实际用的编译器与语言标准"
  - "core target 编过了，但 tests/tools target 的编译命令行没逐条核对过"
  - "需要按 target/目录统计缺失旗标数，产出一份可对账的清单"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8d3d-7475-af70-368626dd1ff0
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [cmake-project-languages-must-list-cxx, fma-contraction-invalidates-bitwise-acceptance-gates, cmake-default-build-type-no-optimization]
---

# 编译旗标覆盖率以 compile_commands.json 的逐 TU 命令行为准，不是顶层 CMakeLists 的写法

## 主张

要判「编译旗标是否覆盖所有目标」，判据是 `build/compile_commands.json` 里**每条 TU 的完整
命令行**：按 target/目录分组，对关心的旗标逐条统计缺失数。顶层 CMakeLists 写了旗标、或核心
target 全带，都不代表测试/工具 target 也带——本会话实测 `core` 的 25 个 TU 一样不缺，
`tests` 的 24 个 TU 却**全部**缺 `-fno-exceptions` 与 `-fno-rtti`，其中 3 个 C TU 缺
`-std=c++17`。缺口是否算违规，要再回到方案声明的适用范围去判。

## 为什么

CMake 的编译旗标有作用域：`target_compile_options` 只加在本 target，`add_compile_options`
只在其被调用的目录及子目录生效。只 grep 顶层 CMakeLists 或只看 `core` 的构建结果，看到的是
「旗标被写了」，不是「每个 TU 都被加了」。而 `compile_commands.json` 是 configure 时生成的
逐 TU 实际命令行，是唯一能一次回答「谁带了什么旗标、用的哪个编译器、哪种语言标准」的账本。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- 逐目录统计缺失旗标（python 读 `build/compile_commands.json`）：
  `core 25 missing-flag-counts: {} tests 24 missing-flag-counts: {'-fno-exceptions': 24, '-fno-rtti': 24, '-std=c++17': 3}`
- core 侧旗标集合：`core TU count: 25 Counter({'-std=c++17': 25, '-ffp-contract=off': 25, '-fno-exceptions': 25, '-fno-rtti': 25, '-O3': 25,…`（切片截断）
- tests 侧编译器/语言标准：`test TU count: 24 C-compiled: 3     ('tests/unit/test_doppler_ddm.c', 'gnu99', '/usr/bin/cc')     ('tests/unit/test_doa_…`（切片截断）
- 统计命令本体（python heredoc）在切片中被截断为
  `def stat(sel,label):    n=0;mi…`，但上述结果行是同一命令的输出。

## 边界 / 反例

- 本会话只证明「如何发现旗标分布不一致」，没有证明 tests 缺这两个旗标就是缺陷——
  测试允许用异常/RTTI 可能是有意的。要对账的是方案/CMake 对旗标适用范围的声明。
- `compile_commands.json` 只反映生成它的那次 configure 的命令行；换 build 目录
  （Debug/Release、交叉编译）要分别审计，不能拿一份代表全部。
- 生成编译数据库本身需要 CMake 开关（`CMAKE_EXPORT_COMPILE_COMMANDS=ON`）；
  若仓库没生成，先补齐再谈逐 TU 审计。

## 失败信号（未来命中即该想起本条）

- 同一仓库不同 target 的旗标集合明显对不上（如 core 全带、tests 全缺），却只跑过 `core` 的构建。
- 审计报告写「全库无异常/RTTI」或「全库 C++17」，依据只有顶层 CMakeLists 的 grep 命中。
- 编译数据库里出现 `cc … -std=gnu99` 的 TU，推翻「全部按 C++17」的笼统表述。

---
id: cmake-target-compile-features-fails-on-cl6x
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, ti, cl6x, c6000, toolchain, cxx-standard]
triggers:
  - "给 C6000/cl6x（TI）目标写或迁移 CMake 工程"
  - "configure 阶段报 target_compile_features / CXX_STANDARD 相关失败（失败信号）"
  - "同一工程要同时支持 GCC/Clang 与 TI 工具链"
  - "想用 cxx_std_14 特性声明而不是显式 CXX_STANDARD"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
---

# target_compile_features 在 TI cl6x 上直接配置失败，标准要显式写 CXX_STANDARD

## 主张

CMake 的 `target_compile_features(... cxx_std_14)` 在 TI cl6x（C6000）目标上配置阶段直接失败（`no known features`）；TI 目标的 C++ 标准要用 `CXX_STANDARD 14` + `CXX_STANDARD_REQUIRED ON` 显式写，并配自定义 toolchain 文件。

## 为什么

CMake 的特性名到旗标的映射靠内置编译器特性表，TI 编译器不在覆盖范围内，特性请求无法翻译成 `--c++14` 之类的选项；显式标准号走的是「编译器 ID → 旗标」的另一条路径，实测可用。

## 证据（切片命令 ↔ 结果）

- `docs/probe/cmake_ti` 容器内实测：`A default fpu mnemonics: 2 vmla.f32  EXACT=OFF [c6000] configure FAIL:  target_compile_features no known features ...`；同工程里显式设置标准的 A/B/T 目标配置通过。
- CMake 自带的 `Modules/Compiler/TI-CXX.cmake` 以版本号映射标准（`__COMPILER_TI_CXX03_VERSION 5.2`、`__COMPILER_TI_CXX14_VERSION 18.1`），说明 TI 的标准支持走编译器 ID 分支而非特性表。
- 结论写入 `docs/01-cpp-standard-and-toolchains.md` §5.1：「CMake 里内核写 `CXX_STANDARD 14`，不能只写 `cxx_std_14`」。

## 边界

- 失败记录来自容器里的 CMake 3.16.3；更高版本 CMake 是否补上 C6000 特性表未验证。
- cl6x（C6000）与 tiarmclang/TIClang 是不同的编译器 ID，本条结论按 cl6x 计；tiarmclang 另测。

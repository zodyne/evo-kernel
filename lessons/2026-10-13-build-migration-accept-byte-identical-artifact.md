---
id: build-migration-accept-byte-identical-artifact
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, makefile, build-migration, sha256, equivalent-artifact, acceptance]
triggers:
  - "把 makefile 构建迁移/并行实现为 CMake，准备宣布移植完成"
  - "同一源码有两套构建链，要判定产物是否等价"
  - "CMake 构建报成功，但没人核对过产物与旧链是否一致"
  - "移植后选验收判据：构建成功、符号表 diff、还是产物哈希"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [build-equivalence-nm-diff-exclude-toolchain-symbols, port-windows-powershell-codegen-byte-identical-verify]
---

# 构建系统迁移的验收盘口：最终产物与旧链逐字节相同（同平台同工具链）

## 主张（一句话）

makefile → CMake 迁移的验收应定在「最终产物与旧链逐字节相同」：本会话 CMake 在 Docker/旧 SDK 下产出的 appimage SHA-256 为 `bba0320dee978e2cd5226354c2a07479…`，与 makefile 基线一致；Windows 原生下 CMake 与 gmake 的 appimage 也逐字节相同（372,766 字节，`f1cecd27f71549dda95dbe…`）。只报构建成功、或只对符号表，都不足以宣布等价。

## 为什么

「构建成功」只说明命令没报错，链接结果可能不一致；符号表/段表对比能覆盖一部分，但不如最终产物哈希直接。哈希相等这个判据只在同平台同工具链的旧链基线之间成立——跨平台哈希天然不同，不能互比。

## 证据（切片命令 ↔ 结果）

- 基线（makefile 路线）：`rc=0 … bba0320dee978e2c`；发布信息 `compilers: ti-cgt-armllvm_4.0.2.LTS, ti-cgt-c6000_8.3.13  built: 2026-10-12T06:42:43Z  sha256: bba0320dee978e2cd522…`。
- CMake 路线（Docker，旧 SDK）：`[  0%] [image] awr2x44P_mmw_demoDDM.appimage [100%] Built target appimage   cmake image : bba0320dee978e2cd5226354c2a07479…`。
- 修整后再验：`[  9%] [image] … Built target appimage   old : bba0320dee978e2cd5226354c2a07479ff52f1bd`。
- Windows 原生：`certutil -hashfile cmake\…\windows-native\awr2x44P_mmw_demoDDM.appimage` → `f1cecd27f71549dda95dbe…`，与文档记载的同平台 gmake 产物同 hash：`同一份源码，gmake mmwDemoDDM 与 CMake 产出的 appimage **逐字节相同**（372,766 字节，SHA-256 f1cecd27f7154…）`。

## 边界 / 反例

- 跨平台/跨工具链不可比：Windows 的 `f1cecd27…` 与 Docker 的 `bba0320d…` 是两个基线，各自与自己平台的旧链比。
- 产物若含链接时间戳/绝对路径，哈希会漂移；此时退到符号表、段表等分层证据（见 related）。
- 哈希相同是强证据；哈希不同未必是 bug——先排除工具链版本与环境差异，再下结论。

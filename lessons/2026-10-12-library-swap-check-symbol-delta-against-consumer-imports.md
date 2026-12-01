---
id: library-swap-check-symbol-delta-against-consumer-imports
type: lesson
status: candidate
scope: global
domain: embedded-build
tags: [shared-library, abi, symbol-diff, nm, consumer-imports, replacement]
triggers:
  - "要把正在使用的 .so 换成新版本，而新库导出符号比旧库少"
  - "只对了文件名/SONAME/哈希就准备替换，没有核对调用方导入哪些符号（失败信号）"
  - "nm/readelf 看到旧有新无的符号，不知道算不算 ABI 破坏"
  - "黑盒第三方库升级后要判能不能直接替换"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [dynamic-library-deliverable-must-match-loader-not-cmake-artifact, verify-dylib-port-completeness-via-nm-symbols, build-equivalence-nm-diff-exclude-toolchain-symbols]
---

# 换 .so 的 ABI 判据：旧有新无的导出符号要和调用方导入表求交

## 主张

替换动态库前要做导出符号集合的新旧差分，并把「旧库有、新库无」的差集与调用方实际导入的符号求交；只有调用方确实会用到的符号消失才算 ABI 破坏。文件名、SONAME、哈希一致只说明「加载得到」，不说明「接口兼容」。旧库独有的符号若确认调用方不导入，才能判定替换兼容。

## 为什么

共享库的导出集合随版本变化，但「符号少了」未必等于「会坏」——取决于消费者真的引用谁。把两步分开：先对新旧库做符号差分得到候选风险集，再去消费者的未定义符号表里查交集，结论才可复核。本次旧库多出 3 个符号，逐一对回主程序导入表后确认不用，替换才放行。

## 证据（会话切片中的命令 ↔ 结果）

- 新旧库 `nm` 导出符号差分：`only-old: EquivalentRadialVelocity run_TrackPredicting_Compensating track_set_radar_motion_stationary  only-new: FilterP…`。
- 部署报告记入结论：`新库导出 111 个动态符号，旧库 96 个。仅旧库有的是 3 个：…（EquivalentRadialVelocity 等）主程序不导入下面这些，只列出来供核对`；报告把跟踪库标为黑盒，符号结论按「观察到 / 推断 / 待维护者确认」分级。
- 该项与机器可加载性检查分开记录（loader 要 `libSPX_ALG.so`、无 SONAME、NEEDED 依赖、6 个 `IALG_*` 接口）。

## 边界

- 调用方导入表的结论只覆盖这次对账的主程序版本；主程序升级或重编译后要重新求交。
- 符号存在且被导入也不代表语义兼容：结构体布局、参数行为、错误码还要功能回归；本次用本机/QEMU/板输出对账补足。
- 若消费者用 `dlopen`/`dlsym` 按字符串查找，`nm` 的静态导入表覆盖不到，要另查查找名字列表。

---
id: verify-hardcoded-signal-version-before-release
type: lesson
status: candidate
scope: project:pcf_bundle_v2
domain: release
tags: [ucm221, libsuc221, signal-version, release, ifalg, verification]
triggers:
  - "发布 UCM221/libsuc221 新版本前，要确认信号版本号"
  - "CHANGELOG 或 tag 写 1.1.0，但库的 IALG_getSignalVersion() 还返回 0x1002（失败信号）"
  - "要改信号版本常量，不知道在哪"
  - "发布说明里写“接口返回 0x...”，需要核对"
  - "换分支/换 tag 构建后，想确认版本接口返回的是哪一版"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
---

# 发布前核对 IALG_getSignalVersion() 的硬编码常量，不要相信 tag/CHANGELOG

## 主张

`IALG_getSignalVersion()` 返回的是 `src/signalProcess/ifAlg.c` 里手写的字面量（本会话看到 `return 0x1002;`），不会从 git tag、CHANGELOG 或构建参数自动生成。发布前必须直接读这个常量（或构建后调用接口）并与发布号对照；如果不直接核对，就可能把 0x1002（1.0.2）的常量带进标称 1.1.0 的发布。

## 为什么

版本号在发布链路上有两个独立来源：发布文档/标签，以及库的版本 API。后者是源码常量，改版本时容易只改 CHANGELOG/tag 而漏掉 `ifAlg.c`。本会话在 main 上读到 `0x1002`，全仓 `rg 0x1002` 只命中 `ifAlg.c:32`，说明没有宏/生成器统一管理；后来把该行改成 `return 0x1100; // Signal Version : 1.1.00`，发布说明才写“信号版本：1.1.0（接口返回 0x1100）”。

## 证据（会话切片命令 ↔ 结果）

- 分支探测：
  `各分支 IALG_getSignalVersion 的返回值: main 0x1002  dev -  DML 0x1002 ...`。
- 全仓搜索确认只有一处硬编码：
  `rg -n '0x1002|1.0.02|0x1003' ...` → `./src/signalProcess/ifAlg.c:32: return 0x1002;`。
- 修改后的源码：
  `unsigned int IALG_getSignalVersion(){ return 0x1100; // Signal Version : 1.1.00 };`。
- 发布说明与接口对齐：
  `## v1.1.0 UCM221 信号处理库 ... - 信号版本：1.1.0（接口返回 0x1...`。

## 边界 / 反例

- 有些项目用构建脚本从 tag 生成版本宏；这条只适用于“版本 API 返回值是手写常量”的库。先 `rg` 常量/宏，确认来源。
- 只看源码不够：编译器优化/多份头文件/多个分支都可能让实际构建返回不同值；发布前最好直接调用构建出的库接口。
- 除了信号版本，跟踪版本（`IALG_getTrackVersion` / `UCM221_TRACK_VERSION`）也可能来自另一个依赖库，要分别核对。
- 版本号改了要同步发布说明、CHANGELOG 和 manifest；只改一处会造成文档与二进制不一致。

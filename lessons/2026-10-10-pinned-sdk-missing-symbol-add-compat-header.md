---
id: pinned-sdk-missing-symbol-add-compat-header
type: lesson
status: candidate
scope: global
domain: build-verification
tags: [ti-sdk, vendor-fork, compatibility, symbol-missing, build]
triggers:
  - "项目代码引用厂商 SDK 的结构成员/API，但钉定版本的 SDK 安装目录里 grep 不到该符号"
  - "编译报项目内头文件某行成员/类型未声明（如 include/objectdetection.h:491）"
  - "想为了编过直接升级/更换 SDK 版本"
  - "厂商 demo fork 的代码面向新版 SDK，手上只有旧版安装包"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ff614c5a-1678-40ac-b380-c1c7db3645d5
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [ti-ccs-cproject-build-config-extract]
---

# SDK 钉定版本缺符号：先全量 grep 安装目录确认，再加 include 层兼容头，不换 SDK

## 主张（一句话）

当项目代码引用的 SDK 符号在**整个 SDK 安装根**里 grep 为零时，这是「代码面向新版 SDK、安装包是旧版」的版本错配，而不是拼写或 include 路径问题；处置方式是在项目 include 层加一个兼容头补齐缺失定义，而不是升级/替换整个 SDK。

## 为什么

本会话的证据链把两种解释区分开：`fastRangeProcCfg` 在仓库里被 `mss_main.c:2801` 使用，但 `grep -rl fastRangeProcCfg /opt/ti/mmwave-install/` 为空（切片标注 `空=整个 SDK 无此标识符`）。SDK 里存在的是同族但不同的名字（`rangeprochwaDDMA.h` 里的 `fastRangeProc` 相关 API），说明成员名不是笔误，是版本差异。随后新增 `include/ti_fastrangeproc_compat.h`（并改 `include/objectdetection.h`、`dss_cm4/objectdetection.c`）作为兼容层，构建得以产出 `awr2x44P_mmw_demoDDM.appimage`。

## 证据（切片命令 ↔ 结果）

- 仓库内 `grep -rn "fastRangeProc" --include="*" .` → `awr2e44p-main/mss/mss_main.c:2801: memcpy(&staticCfg->fastRangeProcCfg, ...)`。
- `grep -rl "fastRangeProcCfg" /opt/ti/mmwave-install/` → 空（`空=整个 SDK 无此标识符`）。
- 出错日志：`grep -B30 "error:" build-k.log` → `./include/objectdetection.h:491`（出错翻译单元 `./mss/mmwdemo_flash.c`）。
- 写/改文件：新增 `awr2e44p-main/include/ti_fastrangeproc_compat.h`，修改 `awr2e44p-main/include/objectdetection.h`、`awr2e44p-main/dss_cm4/objectdetection.c`（`git status`：`M` + `??`）。
- 之后构建产出 `./awr2x44P_mmw_demoDDM.appimage`（376K）。

## 边界 / 反例

- 兼容头会掩盖「代码面向新版、setenv.mak 钉旧版」的漂移：本会话末条 assistant 仍把「setenv.mak 钉旧版、未提交兼容层面向新版，当前树到底按哪套 SDK 编译通过」列为待审计项。SDK pin 一旦变动，必须复核兼容头是否还该存在。
- 兼容头与头文件改动是工作区未提交内容，不等于厂商源码；后续做 diff/交付/移植基线时要与原始 SDK 分开记账。
- 若符号在 SDK 里存在但 include 不到，那是 include 路径问题，别套用本条。

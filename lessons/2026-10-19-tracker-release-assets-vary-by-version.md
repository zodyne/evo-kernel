---
id: tracker-release-assets-vary-by-version
type: lesson
status: candidate
scope: global
domain: ci-cd
tags: [gitlab, release-assets, tracker, dependency, version-matrix, import]
triggers:
  - "批量导入 tracker 各版本 Release，脚本假设附件名是 libgtrack-linux-arm.a"
  - "老版本 tracker 没有 include/ 头文件或 UCM221_TRACK_VERSION 宏"
  - "CI 矩阵要编译 v1.0.0/v1.0.10/v1.0.12 多个跟踪库版本"
  - "Release 资产列表与预期文件名不一致"
  - "换 tracker 版本后编译报缺头文件"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
---

# 同一 tracker 仓库不同 tag 的 Release 资产构成会变：按 assets 发现，不要硬编码文件名/头文件

## 主张

同一个 tracker 仓库的不同 tag，Release 资产并不稳定：本会话里 `v1.0.0` 的包是 `libtrack_core.a`、没有 `include/` 头文件、也没有版本宏；`v1.0.12` 是 `libgtrack-linux-arm.a` + 头文件 + `UCM221_TRACK_VERSION=0x100C`。批量导入或矩阵编译时，必须从 Release 的 assets/metadata 发现文件名和头文件，不能硬编码 `libgtrack-linux-arm.a`，也要为无头文件/无版本宏的老版本留兜底。

## 为什么

老版本 tracker 的打包规范还没稳定：有的只发一个 `.a`，有的附件名不同，有的没有 `include/`，有的版本宏还没引入（`0x100B` 之前没有）。硬编码文件名会在某个 tag 上 404；硬编码“一定有 headers”会在老版本上编译失败；硬编码“一定有 `UCM221_TRACK_VERSION`”会在老版本上预处理器报未定义。

## 证据（会话切片命令 ↔ 结果）

- `--all` 导入结果里 `v1.0.0`：
  `已导入（libtrack_core.a，25312 字节，8 个目标文件，头文件 0，没有版本标记（早于 0x100B 的版本都没有），没找到 include/ 头文件）`。
- `v1.0.12` 的导入结果：
  `下载 libgtrack-linux-arm.a：54448 字节，8 个目标文件，版本标记 UCM221_TRACK_VERSION=0x100C`，并带有 `include/` 头文件。
- 同会话的变体测试还从 `v1.0.12` 换到 `v1.0.10`，头文件有变化（`cluster_config.h`、`systemTi...`），说明不同版本的头文件集合也要跟着换。

## 边界 / 反例

- 新版本可能再次改附件名/打包结构；以 Release 的 `assets.links` 和 `meta.json` 为准，不要维护一份永久文件名表。
- 老版本没有头文件时，不能凭空用新版本头文件替代；要么用该版本源码归档里的头文件，要么维护一份明确标注版本的兜底头文件集。
- 版本宏不是所有版本都有；用宏做条件编译时要先探测/定义缺省，不能假定它一定存在。
- 这条不否定“固定一个已知版本”的 pinned 构建；pinned 构建仍应记录附件名/内容指纹，便于复现。

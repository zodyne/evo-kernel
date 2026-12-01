---
id: macos-tar-copyfile-disable-appledouble
type: lesson
status: candidate
scope: global
domain: macos
tags: [macos, tar, appledouble, transfer, windows, build]
triggers:
  - "从 macOS 用 tar/scp 把源码树传到 Windows/Linux 机器，目标目录出现 ._ 前缀文件"
  - "远程机器上列出 ._.gitignore、._CMakeLists.txt 这类伴生文件"
  - "给远程构建机打包源码，想避免 AppleDouble 元数据混入"
  - "解包后的目录里多出同名的隐藏文件，怀疑来自 macOS 扩展属性"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
---

# macOS 向远程机传源码时用 `COPYFILE_DISABLE=1 tar` 去掉 ._ 开头的 AppleDouble 伴生文件

## 主张（一句话）

从 macOS 打包源码树传到远程（Windows/Linux）后，目标目录会混入 `._*` AppleDouble 伴生文件；打包时带 `COPYFILE_DISABLE=1` 重打 tar，归档里的 AppleDouble 条目为 0（切片实测 `AppleDouble entries in new tar: 0`）。

## 为什么

macOS 的 BSD tar 在 COPYFILE_DISABLE 未设时会为带扩展属性/资源分叉的文件生成 `._<name>` 伴生条目；在非 HFS/APFS 的目标上解包就得到这些额外文件。它们污染目录列表、文件计数与 glob，看起来像源码里多了一批隐藏文件。

## 证据（切片命令 ↔ 结果）

- 目标侧列表（ssh 到 Windows 后 dir）→ `._.gitignore  ._CMakeLists.txt  ._CMakePresets.json  ._makefile  ._mmwave_pointcloud_viewer.spec  ._mmw_comm…`。
- 重打包：`S=…; COPYFILE_DISABLE=1 tar -cf $S/win-src2.tar -T …`（按文件清单打包）→ `AppleDouble entries in new tar:  0   AfmConfig.cmake  AfmCore.cmake  AfmImage.cmake  AssertExists.cmake  cores`。

## 边界 / 反例

- `COPYFILE_DISABLE=1` 只作用于本次 tar 调用（环境变量前缀），不改系统设置。
- 此前已经传过去并解开的 `._*` 文件要单独删除；本条只保证新打的 tar 干净。
- Linux 上的 GNU tar 不产生也不读取这些伴生条目，在 Linux 侧打包无此问题。

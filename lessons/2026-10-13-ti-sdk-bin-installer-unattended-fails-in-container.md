---
id: ti-sdk-bin-installer-unattended-fails-in-container
type: lesson
status: candidate
scope: global
domain: tooling
tags: [ti-sdk, mmwave, installer, docker, unattended, i386]
triggers:
  - "要在容器/无 GUI 环境里静默安装 TI mmWave SDK 或组件（*.bin）"
  - "TI 安装器 --mode unattended 报 Tcl invalid command name wm（失败信号）"
  - "运行 32 位安装器报 qemu-i386: Could not open /lib/ld-linux.so.2"
  - "需要旧版 SDK（<ip> 等）而手头只有新版，想找可行安装路径"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
---

# TI 官方 .bin 安装器在无 GUI 容器里静默模式不可用：改从镜像 /opt/ti 直接拷组件

## 主张（一句话）

TI 的 Linux-x86 `.bin`（InstallAnywhere、32 位）在无 GUI 容器里 `--mode unattended` 会因依赖 Tk/GUI 报 `invalid command name "wm"`，32 位运行还缺 `/lib/ld-linux.so.2`；实测可行的替代路线是从 embedded-platform 镜像里现成的 `/opt/ti/mmwave-install` 用 `cp -a` 拷贝对应组件（如 `mathlib_c66x_3_1_2_1`）到目标 SDK 目录。

## 为什么

安装器是需要在图形环境初始化的 32 位程序，unattended 仍要用到 Tcl/Tk 的 `wm` 命令；容器里既没有 X 也没有 32 位动态加载器。既然镜像里已经装好同一套组件（本会话正是为旧 SDK <ip> 找 mathlib <ip>），拷贝比修 32 位运行环境省事。

## 证据（切片命令 ↔ 结果）

- 32 位运行器缺失：`qemu-i386: Could not open '/lib/ld-linux.so.2': No such file or directory   rc=0`；安装包本身是 32 位：`/tmp/ml/mathlib_c66x_3_1_2_1_Linux.bin: ELF 32-bit LSB executable, Intel 80386, version 1 (GNU/Linux), statically linked`。
- 静默安装失败：`--- A: mode unattended invalid command name "wm"     while executing --- B: TMPDIR no files matched glob pattern "*"`。
- 替代路线成功：`docker run … 'cp -a /opt/ti/mmwave-install/mathlib_c66x_3_…'` → 目标目录出现 `Version.h Version.xdc components docs eclipse mathlib_3_1_2_1_release_notes.html package package.bld package.xdc package…`。

## 边界 / 反例

- 前提是镜像里有目标版本的组件；本会话旧 SDK 需要 mathlib <ip>、镜像里恰好有。版本不匹配时不能照搬，仍需解决 32 位安装器（装 i386 loader/依赖）或换渠道。
- `dpkg --add-architecture i386` 能装上部分依赖（切片里出现过 `Setting up libidn2-0:i386 …`），但没有消除 GUI 依赖，不足以让 unattended 跑通。

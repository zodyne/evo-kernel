---
id: dynamic-library-deliverable-must-match-loader-not-cmake-artifact
type: lesson
status: candidate
scope: global
domain: embedded-build
tags: [embedded, shared-library, make, cmake, soname, cross-compilation, deliverable]
triggers:
  - "嵌入式系统要替换正在加载的 .so，仓库同时有 Makefile 和 CMake 构建产物"
  - "CMake 产物能编出来但带 SONAME/不同哈希，准备直接拿去上板（失败信号）"
  - "动态库文件名必须保持不变，想确认交付件与设备 loader/依赖完全兼容"
  - "文档或目录里有多个同名 lib*.so，不知道哪个是真正经过设备验证的版本"
  - "要交付 ARM 共享库，不能只凭构建成功判断产物可替换"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [doc-metric-command-artifact-target-mismatch, verify-dylib-port-completeness-via-nm-symbols, perf-number-must-state-build-config]
---

# 嵌入式动态库的交付判据是“设备 loader 兼容且已验证”，不是任一 CMake 产物能编出来

## 主张

交付嵌入式 `.so` 前，必须先核对设备实际加载的文件名、SONAME、`NEEDED` 依赖和导出接口，再用**同一工具链和交付构建路径**生成产物，并用 `file`/`readelf`/哈希与设备已验证副本对账。CMake 目录里同名的构建物不能因为构建成功就自动成为交付件：本会话中根 Makefile 产物 `libSPX_ALG.so` 是板上验证版本（159,984 字节、无 SONAME），而 `build-armhf/libSPX_ALG.so` 是 CMake 产物（159,088 字节、带 SONAME），后者未在板上验证。

## 为什么

共享库的文件名、动态段和 ABI 都是设备运行时契约；构建系统可改变默认优化、SONAME、RPATH 和依赖解析。只看 `cmake --build` 的成功状态会把“能生成一个 ELF”误当成“能替换生产库”，尤其会掩盖同名产物拿错的问题。

## 证据（会话切片与定点原始记录）

- 设备侧核对得到主程序依赖名为 `libSPX_ALG.so`，板上现有库无 SONAME，`NEEDED` 为 `libsqlite3.so.0`、`libm.so.6`、`libpthread.so.0`、`libc.so.6`，并要求 6 个 `IALG_*` 接口。
- 根 Makefile 路径输出 `make radar_sim` 成功，交付库 `libSPX_ALG.so` 为 ARM ELF；QEMU 真调用交付件的 `IALG_getTrackVersion` 得到 `0x100C (1.0.12)`。
- `readelf -d` 对账显示 `build-armhf/libSPX_ALG.so` 带 `SONAME: [libSPX_ALG.so]`，哈希/大小也不同；会话明确结论是不要把这个未上板验证的 CMake 产物放到雷达。

## 边界

- 产物是否可交付还取决于真实主程序的完整接口、结构体布局、运行时依赖和目标 ABI；动态段一致不是功能验证的替代品。
- 本条不是“永远使用 Makefile”规则；若项目规定 CMake 为发布路径，应把 CMake 产物本身在目标设备或等价运行时验证，并固定其动态段与 ABI 契约。
- QEMU 或本机通过只能支持交付判断，不能代替目标板实测；必须标明每个环境的验证范围。

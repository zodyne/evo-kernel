---
id: build-equivalence-nm-diff-exclude-toolchain-symbols
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, makefile, symbol-table, nm, equivalence, ti-toolchain, build-migration]
triggers:
  - "用 CMake/Makefile 两套构建系统对同一源码做产物符号表 diff，看到几十条差异"
  - "符号计数 make=X cmake=Y 对不上，准备宣布移植不等价（失败信号：没先剔除工具链生成的符号）"
  - "符号差异里出现 .debug_abbrev / .debug_info / TI0* / atof.867 vs atof.879 这类名字"
  - "迁移构建链后要做等价性验收，手上只有 nm/符号表这一层证据"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d38c7bfb-ed0e-4021-88aa-3776207f28b4
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
related: [libm-call-audit-via-artifact-symbols, cpp-mode-libm-symbol-diff-per-tu]
---

# 构建系统移植的符号表等价验收：先剔除 `.debug_*`、`TI0*` 与编号本地别名

**主张**：拿产物符号表（tiarmnm / nm6x 等）对比 make 与 CMake 两套构建来验收等价时，原始 diff 必然包含工具链生成的噪声——`.debug_*` 段符号、`TI0*` 临时符号，以及 `atof.867` → `atof.879` 这类带编号的本地别名。判「不等价」之前必须先把这些剔除；本会话剔除后 R5F（923 vs 923）/ M4（662 vs 662）计数一致，C66 的 34 条差异全部落在 TI0*/debug 里，非噪声差异为空。

**为什么**：这些符号名含每次构建重新分配的序号或调试段内容，跨构建不稳定，与源码/编译参数是否等价无关。直接按 diff 行数汇报会把等价构建误判成「移植有偏差」，把排查引错方向。

**证据（本会话命令 ↔ 结果逐字）**：
- R5F：`符号数: make=923  cmake=923 === 符号表差异（名称+大小）=== 520c520 < atof.867 t --- > atof.879 t 707c707 < memcmp.800 t --- > memcmp.8...`（计数相同，差异是编号本地别名）。
- M4：`M4 符号数: make=662  cmake=662 M4 符号表差异行数: 0`。
- C66：`C66 符号条目: make=8697  cmake=8707 名称集合差异行数: 39 3957a3958,3959 > .debug_abbrev ...`；剔除 `.debug_*` 后仍见 `TI033EVBKxS / TI03H3Xow9B / TI03PjVHmlj / ...`；最终统计 `总差异: 34  make独有: 12  cmake独有: 22 其中 TI0* : 24 非 TI0 与非 .debug 的差异:`（为空）。
- 旁证：R5F map 文件 diff 只差链接时间戳与 `OUTPUT FILE NAME` 路径（`>> Linked Sun Oct 11 06:53:13 2026` vs `07:54:30`）。

**边界 / 反例**：
- 剔除噪声后仍有差异就不能放过——那才是真正的移植偏差；本会话 C66 差异恰好全为噪声，才判等价。
- 符号表只是等价验收的一层证据；本会话另配 map diff 与 appimage 头部对照，多层证据一致才收口。
- nm 自身的盲区（如硬件指令型数学调用不上符号表）见 related，本条不重复。

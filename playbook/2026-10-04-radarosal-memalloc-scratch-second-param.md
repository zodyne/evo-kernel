---
id: radarosal-memalloc-scratch-second-param
type: lesson
status: validated
scope: project:wtr10
domain: radar-dsp
tags: [wtr10, dss, ti-68xx, memory, radarosal, scratch, linker-map, heap]
triggers:
  - "核算 WTR10/TI 68xx DSS 固件的 L2 堆内存余量，或核对文档里「L2 堆占用 X / 64KB」这类数字"
  - "看到 radarOsal_memAlloc(..., N) 调用，要判断这块内存落在 L2 堆还是 gMmwL2Scratch"
  - "按模块名/变量名给内存归属归类（失败信号：没逐调用点看分配器第二参数）"
  - "子代理/并行路报告给出堆余量数字（如 16KB / 32,572B），准备直接引用"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c4e93125-bd1c-4c7c-bcb2-bd4ec9e2edfb
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [wtr10-firmware-range-window-tukey-16tap]
---

# radarOsal_memAlloc 第二参数决定内存归属：1=scratch（独立 16KB gMmwL2Scratch），不占 64KB L2 堆

## 主张

在 WTR10/TI 68xx DSS 固件里核算内存时，`radarOsal_memAlloc(...)` 的第二个参数是分配来源开关（本次按 `0=堆 / 1=scratch` 二分核对）。取 1 的分配走独立的 `gMmwL2Scratch`（本次 map 中在 `00810000`，长度 `0x4000` = 16KB），**不计入 64KB L2 堆**。所以内存归属必须逐调用点看第二参数，不能按模块名/变量名归类。

## 为什么

本次会话复核 `rangeProc.c:188` 的 `scratchPad` 时确认其第二参数是 **1（scratch）**，走独立 16KB `gMmwL2Scratch`，不占 64KB 堆；修正后可用堆余量是 **32,572 B 而非 16 KB**（并行子代理那一路报告的算术被核验者驳回）。把 scratch 也算进堆会把堆余量低估一倍以上；顺带这也说明既有 .tex 文档里「L2 堆占用 49.2 KB / 64 KB」那一行不准确（本次只指出不准确，未给出替换口径）。

## 证据（切片命令 ↔ 结果）

- 命令 `sed -n '330,400p' utils/radar…`（切片把路径截到 `utils/radar`；标题「radarOsal_memAlloc scratch 语义」）→ 结果含 `pointer = (void *)&gRadarOsal_heapObj[memoryType].heapAddr[`，确认第二参数是选堆/scratch 的 memoryType。
- 命令 `sed -n '86,96p;158,...'`（标题「create() 各分配调用的第 2 个参数（0=堆 / 1=scratch）」）→ 命中 `handle = (RADARDEMO_highAccuRangeProc_handle *)radarOsal_memAlloc((...` 等调用点；复核确认 `rangeProc.c:188` 的 scratchPad 第二参数 = 1。
- 命令 `grep -n "gMmwL2\b\|gMmwL2Scratch\|..."` → `622: 00810000 00004000 (.common:gMmwL2Scratch)`（16KB 独立段，与堆分开）。
- 末条 assistant 复核结论：「走独立的 16 KB gMmwL2Scratch，不占 64 KB 堆」「可用堆余量是 32,572 B 而非 16 KB」。

## 边界

- 本次只核了 `gMmwL2Scratch` 这条路径与 rangeProc 的 scratchPad；其它模块的调用点仍要各自看第二参数，不能外推。
- `00810000 / 0x4000` 是本次构建产物（Debug 下的 .map）的地址与大小，重新构建后地址会变、大小以新 map 为准。
- 未在切片里逐条展开所有分配调用点；「0=堆」一半的映射来自会话内命令标题的二分口径 + 复核结论，如与源码注释冲突以源码为准。

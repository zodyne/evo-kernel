---
id: spc865-embedded-mss-main-at-demo-root
type: fact
status: validated
scope: project:spc865
domain: embedded
tags: [spc865, awr294x, mss_main, 目录结构, TI-demo]
triggers:
  - '在 SPC865 Embedded 仓库找/改 mss_main.c（BPM 门控、DynObjDetCommonCfg 复位）'
  - '按 TI mmWave SDK 目录假设打开 mmw/src/mss_main.c，报 No such file or directory（失败信号）'
  - '在 SPC865_AWR294x_MSS/utils 下用相对路径引用 MSS 源码'
  - '接手 SPC865_AWR294x_MSS 这个扁平化 TI demo fork，要定位 mss_main.c / mmwdemo_rfparser.c'
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0b7fb0ab-87c6-462b-ad4d-82107d25accc
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
---

# SPC865 Embedded 的 mss_main.c 在 SPC865_AWR294x_MSS/ 根目录，不在 mmw/src/ 下

**主张**：在 `/Users/zodyne/Dev/SPC865/Embedded` 这个 TI AWR294x demo fork 里，`mss_main.c` 位于 `SPC865_AWR294x_MSS/mss_main.c`（demo 工程根），**不在** TI mmWave SDK 常见的 `mmw/src/` 子目录；从 `SPC865_AWR294x_MSS/utils` 下按 `mmw/src/mss_main.c` 直接 `sed`/`rg` 会报 `No such file or directory`。

**为什么**：该 fork 已把 MSS 源码扁平化放在 `SPC865_AWR294x_MSS/` 下（`find` 可直接列出），目录结构偏离 TI SDK 标准树。先 `find . -name '<file>'` 定位再打开，比按 SDK 记忆拼路径稳。

**证据（切片命令 ↔ 结果）**
- 失败（按 SDK 路径假设）：`cd /Users/zodyne/Dev/SPC865/Embedded/SPC865_AWR294x_MSS/utils && sed -n '915,935p' mmw/src/mss_main.c` → `✗ Exit code 1 … sed: mmw/src/mss_main.c: No such file or directory`。
- 定位：`cd /Users/zodyne/Dev/SPC865/Embedded && find . -name 'mss_main.c' -o -name 'mmwdemo_rfparser.c'` → `./SPC865_AWR294x_MSS/mss_main.c`（另有 `.ccls-cache/` 下的缓存副本）。
- 成功（改从 demo 根打开）：`cd /Users/zodyne/Dev/SPC865/Embedded/SPC865_AWR294x_MSS && sed -n '905,935p' mss_main.c` → 输出含 `MmwDemo_resetDynObjDetCommonCfgPendingState(&gMmwMssMCB.objDetCommonCfg);` 一带。

**边界 / 反例**
- 只证实了 `mss_main.c` 的位置；同一条 `find` 里 `mmwdemo_rfparser.c` 的结果在切片中被截断，未确证其路径。
- `.ccls-cache/` 下有另一份同路径缓存副本（`C@@Users@orcly@…`），编辑时须认准 `SPC865_AWR294x_MSS/mss_main.c` 这一份。
- 该路径事实只针对本机 `/Users/zodyne/Dev/SPC865/Embedded` 当前目录结构；若 fork 被重新组织需重新 `find`。

**失败信号（未来命中即该想起本条）**
- `sed`/`rg` 打开 `mmw/src/mss_main.c` 或从 `utils/` 相对引用源码时报 `No such file or directory`。
- 在 `SPC865_AWR294x_MSS` 工程里按 TI SDK 标准树形路径找不到源文件。

---
id: awr2x44p-mcuplus-sdk-nested-path
type: lesson
status: candidate
scope: project:afm761-dev
domain: embedded-toolchain
tags: [ti, mcu-plus-sdk, awr2x44p, path-layout, adcbuf]
triggers:
  - "在 ~/ti 下按 mcu_plus_sdk_awr2x44p_* 找 AWR2x44P 的 MCU+ SDK"
  - "rg 报 bfs: No such file or directory 就准备下『本机没装这个 SDK』的结论（失败信号）"
  - "要找 source/drivers/adcbuf 或 ti/common/sys_common_awr2944.h"
  - "在 mmwave_mcuplus_sdk_04_07_00_01 下分不清哪层是 MCU+ SDK、哪层是同名嵌套目录"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:df649cc6-6b1e-4706-bdee-d4085761b62f
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [pinned-sdk-missing-symbol-add-compat-header, ti-sdk-bin-installer-unattended-fails-in-container]
---

# AWR2x44P 的 MCU+ SDK 嵌在 mmwave_mcuplus_sdk_04_07_00_01 下，不在 ~/ti 顶层

**主张**：本机 AWR2x44P 的 MCU+ SDK 实际路径是 `~/ti/mmwave_mcuplus_sdk_04_07_00_01/mcu_plus_sdk_awr2x44p_10_00_00_07/`；`~/ti/mcu_plus_sdk_awr2x44p_10_00_00_07` **不存在**。而且外层 `mmwave_mcuplus_sdk_04_07_00_01/` 里还嵌了一层**同名**的 `mmwave_mcuplus_sdk_04_07_00_01/`（`ti/common/sys_common_awr2944.h` 就在那层），找头文件时两层都要看。

**为什么**：按 TI 常见布局（`~/ti/<component>_<version>` 平铺）去猜路径，`rg` 会直接报 `No such file or directory`；这个报错看起来像「没装」，实际只是少了一层。更麻烦的是同名嵌套目录：`rg ~/ti` 命中一行 `.../mmwave_mcuplus_sdk_04_07_00_01/mmwave_mcuplus_sdk_04_07_00_01/ti/common/...`，容易被当成路径拼错而忽略。

**证据（切片命令 ↔ 结果）**

- `rg -n "SOC_ADCBUF_SIZE" ~/ti/mcu_plus_sdk_awr2x44p_10_00_00_07/source …` → `(Bash completed with no output)`。
- 同一路径再查 adcbuf → `bfs: error: /Users/zodyne/ti/mcu_plus_sdk_awr2x44p_10_00_00_07: No such file or directory.`
- 改为全 `~/ti` 扫：`rg -n "SOC_ADCBUF_SIZE" ~/ti 2>/dev/null | head -20` → `/Users/zodyne/ti/mmwave_mcuplus_sdk_04_07_00_01/mmwave_mcuplus_sdk_04_07_00_01/ti/common/sys_common_awr2944.h:63:#define…`（同名嵌套层）。
- 换成正确路径后：`cd ~/ti/mmwave_mcuplus_sdk_04_07_00_01/mcu_plus_sdk_awr2x44p_10_00_00_07 && rg -n "SOC_ADCBUF_SIZE|ADCBUF.*SIZE|ping|pong" source/drivers/adcbuf` → `source/drivers/adcbuf/v0/adcbuf.c:668: * Set number of Chirps threshold for Ping buffer to trigger ping/pong buffer…`、`source/drivers/adcbuf/v0/adcbuf.h:177: * \brief Set number of Chirps to be stored in each Ping and Pong buffer.`

**边界 / 反例**

- 这是 2026-10-29 本机（macOS，`~/ti`）的布局；容器镜像 `/opt/ti/mmwave-install/` 下是另一套（见 `awr2x44p-dfp-version-split-host-vs-build-image`），不要把这条路径套到容器里。
- 切片只确认了这几个路径的存在性，没有列出完整目录树；`mcu_plus_sdk_awr294x_*`、`mcu_plus_sdk_awr2544_*` 也在同一外层目录，但没验证它们的嵌套结构是否一致。
- 外层同名嵌套目录的成因（安装器解包多套了一层）切片未交代，本条只记录「存在」与「头文件在那层」。

**失败信号（未来命中即该想起本条）**

- `rg`/`ls` 对 `~/ti/mcu_plus_sdk_awr2x44p_*` 报 `No such file`，就写「本机没有 AWR2x44P SDK」。
- 在 `mmwave_mcuplus_sdk_04_07_00_01/` 下只查一层，结论是 `sys_common_awr2944.h` 不存在。

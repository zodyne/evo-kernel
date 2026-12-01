---
id: awr2x44p-dfp-version-split-host-vs-build-image
type: lesson
status: candidate
scope: project:afm761-dev
domain: embedded-toolchain
tags: [ti, mmwave, dfp, mmwavelink, docker, version-drift]
triggers:
  - "查 AWR2x44P 的 chirp/slope 限制，准备引用 rl_sensor.h 的某一行"
  - "本机 ~/ti 与编译容器里的 DFP 不是同一版（失败信号：同一张表行号对不上）"
  - "要在 embedded-platform:unified 容器里构建，却按宿主 SDK 的头文件核对寄存器约束"
  - "同一张 Minimum chirp cycle 表在两处都能 grep 到，判断该以哪份为准"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:df649cc6-6b1e-4706-bdee-d4085761b62f
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [pinned-sdk-missing-symbol-add-compat-header, ti-sdk-bin-installer-unattended-fails-in-container]
---

# 宿主 ~/ti 是 DFP <ip>，编译镜像里是 <ip>：查 TI 限制先报版本

**主张**：本机 `~/ti/mmwave_mcuplus_sdk_04_07_00_01/` 下的 DFP 是 **<ip>**，而编译镜像 `embedded-platform:unified` 的 `/opt/ti/mmwave-install/` 下是 **<ip>**。同一张 `Minimum chirp cycle time for xWR2x4xP` 表两边都有，但位置已经漂移（宿主 `rl_sensor.h:7327`，镜像 `rl_sensor.h:7351`）。引用 TI 约束/行号时必须说明读的是哪一份；按宿主 SDK 核对的限制不能默认对容器构建成立。

**为什么**：两处都能 grep 到同一张表，最容易产生的错觉是「我在查同一份文档」。版本不同意味着表内容、字段、默认值都可能已经变过；只报文件名 + 行号而不报 DFP 版本，下一个人在自己的树上打开会对不上，甚至据此否证一条其实成立的限制。

**证据（切片命令 ↔ 结果）**

- 宿主：`cd ~/ti/mmwave_mcuplus_sdk_04_07_00_01/mmwave_dfp_02_04_17_00 && rg -n -i "max.*slope|slope.*max|min.*idle…"` → 命中 `ti/control/mmwavelink/src/rl_device.c:2344`，路径本身即 `mmwave_dfp_02_04_17_00`。
- 宿主表位置：`rg -n "Minimum chirp cycle time|Typical chirp…" …/mmwave_dfp_02_04_17_00/…/rl_sensor.h` → `7327:<caption id="chirpCycleTime">Minimum chirp cycle time for xWR2x4xP devices </caption>`。
- 镜像：`docker run --rm --entrypoint sh embedded-platform:unified -c 'ls /opt/ti; …'` → `/opt/ti/mmwave-install` 等；再 `docker run … grep -rn -i "Minimum chirp cycle time for xWR2x4xP" /opt/ti/mmwave-install/mmwave_dfp_02…` → `/opt/ti/mmwave-install/mmwave_dfp_02_04_18_01/ti/control/mmwavelink/include/rl_sensor.h:7351:<caption id="chirpCycleTime…`。
- 镜像里还有独立的 `mmwave-install-awr6843`，说明 `/opt/ti` 下不止一套器件树，别把 awr6843 的树当 AWR2x44P 的。

**边界 / 反例**

- 本条只核对了「两版都存在、表都存在、行号不同」，**没有逐项 diff 两版数值**；不能据此断言 18.01 的数值与 17.00 不同，只能说不能假定相同。
- 镜像 tag 固定为 `unified`；若重建镜像或换 tag，版本可能再变，复用前重跑那条 `ls /opt/ti` + `grep`。
- 宿主侧还有其他 SDK 目录（`mcu_plus_sdk_awr294x_*`、`dsplib_c66x_*` 等），不要用其中一个的存在推断 DFP 版本。

**失败信号（未来命中即该想起本条）**

- 结论里写 `rl_sensor.h:7327` 这类行号，却没说 DFP 版本；别人在本机/容器打开对不上。
- 用宿主 `~/ti` 的表回答「容器里构建出来的固件为什么行为不同」。

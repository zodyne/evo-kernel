---
id: maw-sdk-has-no-qemu-backend-cosim-flag-only
type: lesson
status: validated
scope: global
domain: embedded-simulation
tags: [qemu, cosim, maw0101, baseband, dead-end, sdk]
triggers:
  - "打算用 QEMU（qemu-system-aarch64 / virt 机器）跑 MAW0101 的 radar_demo 或基带处理链，省掉开发板"
  - "在 SDK 里搜 qemu / virtio / 板级模型，只搜到 CONFIG_REDUCE_SIZE_FOR_COSIM 一个宏（失败信号：把它当成「支持协同仿真」）"
  - "客户/同事问数据回放能不能脱离开发板在 PC 上跑完基带计算"
  - "本机 `qemu-system-aarch64` / `qemu-system-arm` 都 not found in PATH，还想先按 QEMU 路线排期"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23afc-39b2-77e9-bcc0-8e3d70f8f378
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [cross-environment-reconcile-by-output-layer]
---

# 这份 SDK 没有 QEMU/virtio 后端：`CONFIG_REDUCE_SIZE_FOR_COSIM` 不是仿真模型，别拿它当"能在 PC 上跑"

## 主张

全树搜 `qemu|virtio|cosim|co-sim`，SDK 侧只命中一处：`CMakeLists.txt:88 add_definitions(-DCONFIG_REDUCE_SIZE_FOR_COSIM=${CONF…})`——
它只是"按 cosim 场景压缩镜像尺寸"的编译宏，**不是**协同仿真模型或虚拟外设后端；`build/`、`src/`、`examples/` 里没有 qemu 目标、没有 virtio 驱动、没有板级 memory map 的替代实现。
因此"在通用 QEMU `virt` 上跑 radar_demo 的基带链"在源码层没有落点：QEMU 顶多承载 PC 侧上位机（报文/显示），不能替代 MAW0101 做 RBSYS/BBIP 那一段计算。

## 为什么

QEMU `virt` 能提供 Cortex-A53 核和 virtio 设备，但 MAW0101 的加速器、MMIC 控制、DMA 缓冲区（如 `MAW0101_mmic_reset()`、
`MAW0101_snsr_if_debug_mode_wirte`、BBIP 的静态 buffer）都假设真硬件寄存器。缺一层"把这些寄存器行为模拟出来"的模型，
程序一上来就在等硬件应答；而 SDK 既没提供该模型，也没提供把这条路径 stub 掉的构建开关。把 `CONFIG_REDUCE_SIZE_FOR_COSIM` 读成"支持 cosim"是最容易踩的误判。

## 证据（切片命令 ↔ 结果）

- 本机：`for q in qemu-system-aarch64 qemu-system-arm; do …` → `qemu-system-aarch64: not found in PATH` / `qemu-system-arm: not found in PATH`。
- SDK 内搜索：`rg -n -i '\bqemu\b|virtio(-blk|-net)?|cosim|co-sim' CMakeLists.txt build src examples` →
  唯一命中 `CMakeLists.txt:88:add_definitions(-DCONFIG_REDUCE_SIZE_FOR_COSIM=…`。
- 反证 QEMU 侧能力有限：拉 `qemu.org/docs/master/system/arm/virt.html` 只看到 virtio-net 一类通用设备条目（`virtio-net standby` 等），没有 MAW0101 相关模型。
- 硬件耦合侧证据：`rg -n 'replay_adc_data_callback|replay_rfft_data_callback|MAW0101_snsr_if_debug_mode_wirte|…'` →
  `examples/radar_demo/communication/mng/mng.c:342: MAW0101_mmic_reset();`（数据路径直接操作芯片寄存器）。
- 最终结论（agent 判断，非实测）：完整数据回放必须落到开发板；PC 侧只承担录制/回灌与结果接收。

## 边界 / 反例

- 这是"搜不到 ⇒ 没有"的负空间结论，**不是**实跑失败：本次没有任何一条命令真的在 QEMU 里启动过 radar_demo。
  若要推翻本条，只需在 SDK 里指出一处 qemu/virtio 后端或一处硬件访问的 stub 实现。
- 纯算法部分（FFT/CFAR/DOA 的数学）当然可以在 PC 上单独移植验证，那属于"逐层对账"的另一条路（见 related），与本条不冲突。
- 若只是要跑上位机（RadarToolbox / 回放软件），Windows 虚机/QEMU 都行；本条限制的是**基带计算**这一段。

---
id: processing-stage-in-c66-chain-not-mss-send-path
type: lesson
status: validated
scope: project:afm761-dev
domain: firmware-architecture
tags: [mss, dss, c66, processing-chain, stage-placement, rework]
triggers:
  - "在 afm761/awr2e44p 固件里加一级处理（解耦、配对、CFAR、聚类）要选落点"
  - "把算法写进 MSS 的发送/上报函数之后返工（失败信号）"
  - "纠结新处理级放 MSS、CM4 还是 C66"
  - "改动同时涉及 mss/ 与 dss/ 目录、cmake/cores/{mss,dss}.cmake"
  - "新处理级需要浮点或较大 RAM，CM4 侧余量吃紧"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:d756f352-d728-4169-832a-a38a877e91f5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
---

# 新增处理级挂在 MSS 发送函数里就是输出阶段后处理：本例返工搬到 C66 处理链

**主张**：在 afm761/awr2e44p 这类 MSS+DSS 固件里新增一级算法（本例是 A/B 解耦 + 配对），不要放进 MSS 的发送函数；那是输出阶段的后处理。正确落点是 C66 处理链里 DoA 之后的最后一级，MSS 只负责发送。本会话第一版就是写在 MSS 发送路径里，后来把模块从 `mss/ccm_pair.c` 搬到 `dss/ccm_pair.c` 重做。

**为什么**：发送函数是「每种输出/打包路径都会经过」的地方，把算法挂上去等于让它成为输出格式的附属步骤——调用点跟着发送路径走而不是处理链，多发一条/少发一条就多算/少算，处理链上也看不到这一级。挂在处理链上则有固定输入输出契约（DoA 之后拿角度/点云），换波形或换核时只替换这一级实现，MSS 侧保持只发不算。

**证据（切片命令 ↔ 结果）**：
- 末条 assistant 自述（切片原文）：「上一版把解耦和配对放在了 MSS 的发送函数里，属于输出阶段的后处理。现在已经改到处理链里：**跑在 C66 上，作为 DoA 之后的最后一级**，MSS 只管发送。」
- 同一段的落点理由（切片原文）：「**CM4 放不下也算不动**：`M4_RAM` 只剩 528 B，且 CM4 是软浮点，没有 FPU。」——这是会话给出的判断，切片里没有对应的内存图/编译选项命令输出。
- 搬移动作：`git mv -k mss/ccm_pair.c dss/ 2>/dev/null; mv mss/ccm_pair.c dss/ccm_pair.c …`（切片命令）；写入清单里该模块最初落在 `mss/ccm_pair.h`、`mss/ccm_pair.c`。
- 构建归属随之改变：搬移前的 `git status --short` 是 `M cmake/cores/mss.cmake`；搬移后最终一次 `tools/check.sh` 的 `git status` 是 `M cmake/cores/dss.cmake`（同一行还有 `M common/platform/awr2x44P/m4_linker.cmd`）。
- 门禁：搬移后 `104 passed, 3 xfailed, 50 subtests passed` + `check: PASS`；固件交叉编译此前已 `exit=0`（`[C66 Device/Type: awr2x44P/awr2x44P] Building file: dss/dssgenerated/ti_dpl_config.c …`）。

**边界 / 反例**：
- 本条的依据是会话末条自述 + 搬文件动作 + cmake 归属变化，**没有**单测或实测证明「处理链落点」比「发送函数落点」输出更正确；`verified_by` 因而记 human，不是 command。
- 并非所有发送路径的代码都该搬：TLV 打包、包头/计数器、按口分流这类真正的输出格式工作本来就属于发送函数；本条限定的是「每帧都要算一遍的信号处理级」。
- `M4_RAM 只剩 528 B`、`CM4 软浮点无 FPU` 两个数字来自会话自述，切片未保留测量命令；换 SDK/工程配置后要重新核算，不能直接引用。
- 搬到 C66 后仍未上板（末条自述「门禁和交叉编译都通过，仍未上板，改动未提交」），所以本条不覆盖上板后的实时性/内存表现。

**失败信号**：
- 新增算法只在 `mss/` 下出现，`cmake/cores/mss.cmake` 被改而 `dss.cmake` 没动。
- 处理级的调用点在「send/report/pack」函数里，而不是 DPC 的 execute 链上。
- 讨论落点时只按「哪个目录方便」决定，没先问这一级属于处理链还是输出格式。

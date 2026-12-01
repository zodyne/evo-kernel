---
id: ccm-ab-joint-b-frame-not-detection-channel
type: lesson
status: candidate
scope: project:ccm
domain: radar-signal-processing
tags: [ccm, a-b-frame, fixed-carrier, joint-processing, detection-coverage]
triggers:
  - "设计 CCM A/B 帧联合链路，默认 B 帧（定载频）能补上检测覆盖"
  - "A/B 联合输出里 B 帧只贡献 4 个检测（失败信号：21/29 输出只来自 A 帧）"
  - "解释 B 帧在 A/B 联合里到底提供什么，为什么还要发它"
  - "评估联合输出点数，想把增长归因给 B 帧的检测能力"
  - "给 A/B 联合写场景回归，需要一组 B=4 / A=29 / 联合=29 的锚点"
created: 2026-11-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:04d7d1cd-14d0-4f35-b387-149569a72935
last_verified: 2026-11-03
superseded_by: null
schema_version: 1
related: [ccm-ab-joint-velocity-interp-range-std, ccm-single-frame-scene-detection-profile]
---

# A/B 联合里的 B 帧（定载频）只出 4 个检测，29 个输出中 21 个只靠 A 帧

**主张**：A/B 帧联合（A=步进 CCM，B=定载频 Δf=0、不步进）在默认门（2 m / 0.75）下，B 帧只检到 **4** 个、A 帧 **29** 个，联合输出 **29** 个，归属为 `JOINT/B/A = [8, 0, 21]`：8 个两帧都有、**0 个只有 B 帧**、21 个只有 A 帧。B 帧在这条链路里的价值是给 A 帧目标提供速度（插值到 A 帧中心）和交叉核对，不是检测覆盖；按「B 帧也能补检测」去设计联合逻辑，会高估 B 帧、把检测覆盖压在一个只有 4 个输出的通道上。

**为什么**：定载频 B 帧没有载频步进，慢时间维只剩多普勒，静止/慢速目标落在零多普勒附近，缺乏 CCM 那种「同频点重访」的动静分离能力；它本来就不是为密集静止点设计的。联合输出里 21/29 是 A 帧单独撑起来的，正是这个分工的直接读数。

**证据（切片命令 ↔ 结果）**：
- A/B 联合探针（默认门 2 m/0.75）→ `[默认门 2 m/0.75] B 帧检测 4，A 帧检测 29，联合输出 29 (JOINT/B/A = [8, 0, 21]) 单帧 A 关联 29/29，联合解关联 29/29 联合 |ΔR| 中位 0.0376 最大 0.…`

**边界 / 反例**：
- 单次运行、单场景、默认门；换门限会改变 B 帧的 4 个和归属比例，不能把 4/29 当固定产能。
- `JOINT/B/A = [8, 0, 21]` 的三元组语义按切片字面读作「两帧都有/只有 B/只有 A」；切片没有给定义文档，若实现里含义不同需重核。
- 「B 帧只出 4 个」不等于 B 帧无用：8 个联合点上它提供了速度，这正是 ccm-ab-joint 那条记录的精度收益来源。
- 该场景以静止密集点为主；高速运动目标场景下 B 帧的检测占比可能不同，切片没有该对照。

**失败信号**：设计文档写「A 帧管静止、B 帧补检测盲区」，却拿不出 B 帧单独检出数；或者联合输出点数增长时把它归因给 B 帧的检测能力，而不是 A 帧。

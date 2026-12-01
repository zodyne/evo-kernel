---
id: ccm-single-frame-scene-detection-profile
type: lesson
status: candidate
scope: project:ccm
domain: radar-detection
tags: [ccm, single-frame, scene-benchmark, high-speed-target, detection]
triggers:
  - "评估 CCM 单帧链在路边场景的检出能力，准备用总检出数证明优于 FMCW"
  - "CCM 单帧链对高速对向目标完全漏检（失败信号：6 类动目标里 5 类 100%、高速对向 0%）"
  - "给 CCM 单帧链写场景回归基线，需要一组 84/12、79/292、多余 1.0 的锚点"
  - "解释为什么车载方案还要保留 SF0 FMCW 子帧管动目标"
  - "看到 CCM 静止点解出 79/292，想判断是算法不行还是场景/门限问题"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:04d7d1cd-14d0-4f35-b387-149569a72935
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [ccm-0p4m-same-velocity-pair-two-detections, ccm-preset-scene-numbers-authoritative-in-tests]
---

# CCM 单帧链在路边场景 84 个检测（FMCW 12），但高速对向目标 0%

**主张**：CCM 单帧链（768 chirp × 0.585 MHz 步进，耦合 0.237，24.6 ms）在同一路边场景给出 **84 个检测**，SF0 FMCW 只有 **12 个**；静止点解出 **79/292**、多余点 **1.0**；6 类动目标里行人斜穿 / 骑车 / 对向车 / 超车 / 贴车慢驶离均 **100%**，高速对向 **0%**。总检出数 7× 不代表全面占优——高速对向这一类被完全漏掉，正是还要保留 FMCW 子帧管动目标的证据。

**为什么**：CCM 单帧把慢时间用于解距离-速度耦合，低速/静止目标受益；高速对向目标的距离走动/多普勒折叠落在另一类误差机制里，总检出数会被大量静止点淹没，看不出整类漏检。验收必须按目标类别分别报，而不是只报总数。

**证据（切片命令 ↔ 结果）**：
- `==== 自车 0.0 m/s，SF1 Δf=0.585 MHz（扫频跨度 449 MHz，耦合 0.237）；SF0/SF1 相隔 70 ms ==== 检测数：SF0(FMCW) 12，SF1(CCM 单帧链) 84`
- `自车 0 m/s CCM 768×0.585M（耦合0.237，24.6ms） 静止点 79.0/292 多余 1.0 行人100% 骑车100% 对向车100% 超车100% 贴车慢驶离100% 高速对向0%`

**边界 / 反例**：
- 单场景、单帧；84 与 12 的点密度/门限是否完全一致，切片没有给出，不能把 7× 当成公平的检测概率比。
- 「高速对向 0%」是 6 类里的一类，切片没有给该类真值数/门限，不能推断这是所有高速目标的普遍极限；但「这一类完全漏」足以否决「全面优于 FMCW」的结论。
- 该场景自车 0 m/s；自车运动时距离走动会改变结论（同会话另有 768/384 chirp 的讨论），本条不外推到运动自车。
- 79/292 是静止点解出数，不等于静止点召回率；分母 292 的来源/门限在切片里没有展开。

**失败信号**：拿「CCM 84 vs FMCW 12」直接宣布 CCM 单帧全面胜出；或者场景回归只断言总检出数，不分别断言高速对向等类别。

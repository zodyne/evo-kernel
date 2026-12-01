---
id: ccm-ab-joint-velocity-interp-range-std
type: lesson
status: candidate
scope: project:ccm
domain: radar-signal-processing
tags: [ccm, a-b-frame, joint-processing, range-accuracy, frame-reference, benchmark]
triggers:
  - "评估 CCM A/B 帧联合（A=步进 CCM，B=定载频）的测距精度，要拿单帧链做基线"
  - "A/B 联合报告 22× 测距提升，准备把提升全归给融合算法（失败信号：单帧基线含帧中心/fc 口径偏差）"
  - "用前后两个 B 帧的速度线性插值到 A 帧中心，需要一组可复现的细距离残差锚点"
  - "同一会话里单帧细距离 std 出现 0.0131 m 与 0.1049 m 两个数，不知道该信哪个"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:04d7d1cd-14d0-4f35-b387-149569a72935
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [moving-target-range-at-frame-reference-time, ccm-naive-decouple-static-velocity-anchor]
---

# A/B 联合的 4.8 mm 细距离残差，不能直接对比含帧中心偏差的 104.9 mm 单帧基线

**主张**：CCM 的 A/B 帧联合（A 帧步进 CCM，B 帧定载频；用 A 帧前后两个 B 帧的速度线性插值到 A 帧中心）在 10 个孤立目标、n=50 上给出 `joint_R` 标准差 **0.0048 m**（|e| 中位 0.0023、最大 0.0198）。同会话的单帧基线却有两个数：`probe_ab.py` 的 `single_R` 标准差 **0.0131 m**（n=60，|e| 中位 0.0117、最大 0.0249），`probe_joint_impl.py` 的 `single_R` 标准差 **0.1049 m**（n=50，最大 0.2131，切片注明「含帧中心/fc 口径偏差」）。拿 0.1049/0.0048≈22× 当融合增益，就把口径偏差算进了算法；按口径较干净的 0.0131 m 算，差距只有约 2.7×。引用提升倍数前先统一真值参考时刻与载频口径。

**为什么**：A/B 联合把速度插值到 A 帧中心，真值也应按 A 帧中心取；单帧链若按 A 帧起点对齐、又没扣掉帧中心/fc 项，误差里混入 v·Δt 与载频项，std 会被放大。同一会话里 0.0131 与 0.1049 相差 8 倍，正是「单帧」这个词在不同口径下的两个不同量。

**证据（切片命令 ↔ 结果）**：
- `probe_ab.py`（A=CCM / B=定载频 Δf=0）→ `single_R n=60 均值 -0.0015 标准差 0.0131 |e|中位 0.0117 最大 0.0249 m`
- `probe_ab2.py` → `--- 用 A 帧前后两个 B 帧的速度线性插值到 A 帧中心 --- joint_R n=50 均值 +0.0002 标准差 0.0048 |e|中位 0.0023 最大 0.0198`
- `probe_joint_impl.py` → `10 个孤立目标（真值按 A 帧起点；单帧为现有链的原始输出，含帧中心/fc 口径偏差） 单帧R n=50 均值 +0.0032 标准差 0.1049 最大 0.2131`

**边界 / 反例**：
- 三个数来自三个探针，不是同一脚本的同条件 A/B；切片只保留各自打印结果，不能据此断言融合算法的因果增益。
- `probe_ab.py` 的 n=60 与 `probe_ab2.py` 的 n=50 目标集可能不同；0.0131 与 0.0048 的 2.7× 也不是严格对照。
- 本条只约束「单帧基线怎么选、提升倍数怎么报」；不否认 A/B 联合本身有效，也不给出新的融合精度上限。

**失败信号**：报告里只写「联合把细距离 std 从 0.105 m 降到 0.005 m、提升 22×」，却不提单帧基线含帧中心/fc 偏差；或者把不同探针、不同 n、不同真值参考时刻的两个数放进同一张对比表。

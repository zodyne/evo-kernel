---
id: track-param-sweep-window-truncates-lifetime
type: lesson
status: candidate
scope: global
domain: experiment-design
tags: [bench, parameter-sweep, ablation, track-lifetime, window-truncation, survivor-bias, algommw]
triggers:
  - "用 bench 固定帧数（--frames）跑跟踪/检测参数的敏感性扫描或消融，准备据排序改默认值"
  - "扫描输出的动轨寿命中位/最长恰好等于或贴着帧数上限（失败信号：航迹被评估窗口截断）"
  - "短窗口扫出反直觉结论（紧门/小门限更准），与满帧结论不一致"
  - "目标的物理存活时长可能长于评估窗口（如低速车在 20 Hz 下存活上百帧）"
  - "要按参数扫描结论调整 tracker 默认门限前，核对帧数是否覆盖目标完整生命周期"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4da3e621-ec15-4a02-a2a2-a6a830a9a270
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
related: [design-rationale-needs-runnable-ladder-experiment, count-only-acceptance-gates-miss-value-drift]
---

# 参数扫描的帧数窗口会截断航迹寿命，短窗排序是幸存者偏差

**主张**：用固定帧数跑跟踪参数敏感性扫描时，长寿命动轨会被截断在评估窗口上沿（`[6..300]`、寿命 295 = `--frames 300`），寿命与平均速度统计随窗口变化，参数排序随之翻转——「紧门更准」这类短窗结论是幸存者偏差。参数消融前必须把帧数放到目标物理存活时长之上，并把「最长寿命 ≈ 扫描帧数」当作截断的失败信号。

**为什么**：SR61 20 km/h 车的物理轨迹约 132 帧（39m→2.2m @20Hz、5.56 m/s，切片锚点），但默认参数下动轨可以活几百帧。短窗里所有动轨都在窗口末尾被「正常结束」截断，寿命指标反映的是窗口长度而不是跟踪质量；据此挑出来的紧门参数在满帧下排序不再成立。

**证据**（本会话命令 ↔ 结果逐字）：
- 满帧基线：`time python3 python/bench track p7`（1200 帧）→ `航迹点 2478 · ID 4 · 寿命中位 644 最长 1028 · ≥30帧 4`。
- 短窗基线：`time python3 python/bench track p7 --frames 200` → `201 个原始帧 … 航迹点 224 · ID 2 · 寿命中位 112 最长 195 · ≥30帧 1`。
- 截断实例：`python3 python/bench track scan --frames 300` → `动轨 1(中位 295 最长 295 帧[6..300]) v̄ 2.63/真…`（寿命=窗口长、区间顶到 300）。
- 物理锚：`动轨的时间跨度 —— L0 锚:车 39m→2.2m ≈ 132 帧 @20Hz,5.56 m/s`。
- 结论落地：提交 `722fab4 docs(bench,track): SR61 侧跟踪参数敏感性扫描 —— 默认值经得起消融,"紧门更准"是幸存者偏差`。

**边界 / 反例**：
- 不是所有短窗都不可用：若扫描目的只是「会不会丢航迹」的粗筛，短窗便宜且够用；但任何涉及寿命长度/平均速度的排序都要用满帧复跑。
- 「最长寿命 ≈ 帧数」是截断信号不是充分条件：静止目标寿命本来就长、可能撑满窗口；要结合动/静分类与轨迹区间（是否触达末帧）一起看。
- 本切片的数字口径是 SR61 20Km_h 与 `bench track` 的默认真值场景，换数据/换波形后物理锚（132 帧）要重算。

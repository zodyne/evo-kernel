---
id: rdmap-global-max-is-static-clutter
type: lesson
status: candidate
scope: project:algommw
domain: radar-signal-processing
tags: [rdmap, cfar, static-clutter, doppler, sr61]
triggers:
  - "在 RD/距离-多普勒图上找目标，想拿全图最大值或 argmax 当检测结果"
  - "RD 图全图峰值落在 (rbin=0, dbin=0) 或 dbin=0 附近，据此怀疑检测链路有问题（失败信号）"
  - "写 CFAR 之前的粗看/可视化目标标注，纠结零速列附近的峰算不算目标"
  - "用 SR61/algommw 的 RdMap 逐帧核对峰值位置与 CFAR 检出点对不上"
  - "拿 RD 图全图统计（最大/中位数）解释目标数量或虚警变化（失败信号）"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4f8f7e80-e05d-40fa-a485-de6f7a83aa55
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
related: [spc865-rdm-zero-doppler-column-noise-floor, playbook-suc221-cfar-point-cloud-filtering]
---

# RD 图的全图最大值通常是零多普勒静止杂波，不是目标：判目标交给 CFAR 的局部峰

## 主张（一句话）

在 RD 图（RdMap_t）上，全图最大值常落在 (rbin=0, dbin=0) 的近场/静止杂波上，不能当目标；目标检测应交给下一级 CFAR 找的「相对周围底噪突出的局部峰」。

## 为什么

零多普勒 bin 汇集静止杂波与近场泄漏，天然占据 RD 图最大幅度位置；把全图 argmax 当目标会把每次检测都锁在零速杂波上。CFAR 的作用正是以局部底噪为参照找突起峰，因此峰值语义的判断必须放在 CFAR 结果上，而不是原始 RD 图的全图统计上。

## 证据（切片命令 ↔ 结果）

- `python3 .../scratchpad/traceframe.py`（改脚本后重跑）输出：`全图最大值 17.76 在 (rbin=0, dbin=0) → R≈0.0 m, v≈+0.00 m/s   ← dbin=0 是静止杂波,不是目标`；3 m 外最强运动峰只有 14.71（在 (rbin=255, dbin=1)）。
- 同一探针对 frame 300 输出：`中位数 8.84。可见全图最大值常是静止杂波/近场,并不等于目标——所以需要下一级 CFAR,它找的是"相对周围底噪突出"的局部峰`，该帧 CFAR 检出 27 点。

## 边界 / 反例

- 不等于「零多普勒位置永远没有目标」：真实静止目标就在那里；结论只针对「用全图 argmax/全图最大统计判目标」这一做法。
- 全图统计（最大/中位数）在别的平台上也被证明不能直接当检测量或噪声底（见 related 的 SPC865 零多普勒列条目）——换平台时先确认这一点，别把本条的缺失当新发现。
- 该结论来自单次追帧探针的打印输出，是口径级证据；具体检测性能仍以 CFAR 链路与验收门（ctest/--check）为准。

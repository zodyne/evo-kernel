---
id: algommw-cfar-doppler-window-is-circular
type: fact
status: validated
scope: project:algommw
domain: radar-dsp
tags: [algommw, cfar, doppler, window, circular, boundary, profile-toml]
triggers:
  - "在 algommw/CFAR 里给 doppler 维做边界缩短或跳过首尾单元（失败信号：照 range 维的边界处理搬）"
  - "审查/移植行列两维 CFAR，想知道两侧边界处理是否相同"
  - "检测点数/门限与参考实现对不上，怀疑边界窗取法不同"
  - "读 profile.toml 的 [cfar.doppler]，不懂为什么速度轴不需要边界保护"
  - "把 CFAR 窗的边界逻辑从 range 维复用到 doppler 维"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a1170f-46e1-737d-982c-a577248a1935
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [algommw-cfar-range-skip-changes-noise-estimate, ti-sdk36-manual-cfar-order-is-doppler-first]
---

# algommw 的 doppler 维 CFAR 窗是环形的：速度轴首尾相接、两侧恒满

## 主张

algommw 的 CFAR 在 **doppler 维用循环窗**：`profiles/sr61/profile.toml` 的 `[cfar.doppler]` 段原文写着「速度轴首尾相接 ⇒ **循环**窗，两侧恒满」，同段 `average_mode = "ca"`（TI DSP 口径）。这与 range 维不同——range 是有界轴。因此把 range 维的边界处理（缩短窗、跳过首尾单元、给边界单元特殊保护）搬到 doppler 维，会算错噪声底与门限，并让检测点数与参考实现对不上。

## 为什么

多普勒轴表示的是周期性的速度/频率，零频居中、两端本来就是相邻速度的接续，所以窗在两侧不会"缺单元"，恒满；range 轴有物理起点终点，窗才会在边界处退化。两条轴的边界模型不同是 CFAR 实现里最容易顺手搬错的一处：代码上如果写的是同一套滑动窗循环，边界分支必须按维区分。

## 证据（会话切片，命令 ↔ 结果）

- `rg -n -A 10 '^\[cfar.doppler\]' profiles/sr61/profile.toml` → 
  `158:[cfar.doppler]` / `159:# 速度轴首尾相接 ⇒ **循环**窗,两侧恒满。` / `160-average_mode = "ca"            # TI DSP…`。
- 同次核对还读了 `[cfar]` 段头注释：双域 CFAR「级联次序与 TI DSP 实现一致：doppler 维先行 → range 维后行 → 两维都过才算 2D 检出」（该维度顺序另有条目 `ti-sdk36-manual-cfar-order-is-doppler-first`）。

## 边界 / 反例

- 本条只取证了 sr61 profile 的 `[cfar.doppler]` 段；同一条命令里也 grep 了 afm761，但切片未显示其结果，afm761 的 doppler 边界模型未取证。
- "两侧恒满"是配置注释的断言，未在本次逐单元核验实现（`prvRangeNoise` 等循环边界当时只核了 range 维的 `ulRangeLo/ulRangeHi`）。
- 循环窗只解释边界；range 维的 skip 与 FOV 是另一组旋钮，见 `algommw-cfar-range-skip-changes-noise-estimate`。

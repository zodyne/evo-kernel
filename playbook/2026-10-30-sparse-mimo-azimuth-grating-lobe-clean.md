---
id: sparse-mimo-azimuth-grating-lobe-clean
type: bullet
status: validated
scope: global
domain: radar-doa
tags: [mimo, 稀疏阵, 栅瓣, 角度 clean, ddma]
triggers:
  - "稀疏 MIMO 方位谱上出现固定角度的假峰（如 −31°）"
  - "静止脊扫描直接找峰会挑到栅瓣"
  - "静止多普勒曲线跨过 DDMA 子带边界时其它 TX 副本冒充方向"
  - "要判某条脊是真目标还是 TX 副本"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-16-59-51-525-v7wy
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: []
---

# 稀疏 MIMO 阵（AWR2944 类）方位谱在 −31° 附近有 −3 dB 栅瓣：要角度 CLEAN，并用 4 个 TX 波束功率平衡剔除副本

稀疏 MIMO 阵（AWR2944 类 TX/RX 布局）方位谱在 −31° 附近有 −3 dB 栅瓣：静止脊扫描不能直接找峰，要角度 CLEAN（取最强方向→投影→再取）；静止多普勒曲线跨过 DDMA 子带（λPRF/12）时其它 TX 副本冒充方向，用 4 个 TX 波束功率平衡（≥−10 dB）剔除

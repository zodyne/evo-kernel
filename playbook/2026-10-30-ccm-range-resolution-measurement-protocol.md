---
id: ccm-range-resolution-measurement-protocol
type: bullet
status: validated
scope: global
domain: radar-ccm
tags: [ccm, 距离分辨率, 窗函数, 测量口径]
triggers:
  - "要报 CCM / 步进载频的距离分辨率实测值"
  - "分辨率统计结果非单调，换个带宽反而更差"
  - "两点相对相位固定导致测量有偏（失败信号：只测了一组 ΔR）"
  - "想拿分辨率数字和 FMCW 对比"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-09-09-50-324-44u7
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [ccm-velocity-range-equivalence-and-low-speed-blindzone]
---

# CCM 距离分辨率实测口径：两等幅同方位点、随机化 ΔR 的亚波长部分、16 次全分开才算分开

CCM 点云距离分辨率实测口径（两等幅点同方位、相对相位随机、16 次全分开）：FMCW(150MHz,Hann)>1.5 m；CCM 跨度 449 MHz≈0.7 m、766 MHz≈0.5 m，约为 2 个细 bin（慢时间 Hann 主瓣），换窗收益小。车载要看 burst 内距离走动：v·N·T_r 须 ≲ 半个细 bin，768 chirp 在 20 m/s 退化、384 chirp 保持。两点相对相位由 ΔR 固定，做分辨率统计必须随机化 ΔR 的亚波长部分，否则结果非单调。

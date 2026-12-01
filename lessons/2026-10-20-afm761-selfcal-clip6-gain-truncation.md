---
id: afm761-selfcal-clip6-gain-truncation
type: lesson
status: candidate
scope: project:ccm
domain: radar-calibration
tags: [afm761, selfcal, amplitude, gain-clipping, coherence]
triggers:
  - "自校准 full-gain 的相干度不如预期，怀疑逐通道幅度增益过拟合"
  - "比较 full-gain / phase-only / 增益截断（clip6）三种标定"
  - "逐通道幅度增益出现极端值，想把校正限制在 6 dB 量级"
  - "AFM761 暗室数据自校准后角度对但相干度低"
  - "要把 ccm calibrate 产出的 config.json 换成截断的幅度策略"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:98dd5861-1cb3-4856-9d6b-85a81856522f
last_verified: 2026-10-18
superseded_by: null
schema_version: 1
related: [afm761-amplitude-mismatch-dominates-coherence, calibration-fit-rate-capped-by-cell-purity, selfcal-holdout-crossframe-is-fake-independence]
---

# 自校准幅度增益做 `clip6` 截断，比 full-gain 相干度更高

**主张**：在 AFM761 2026-04-29 暗室数据的逐批自校准里，把逐通道幅度增益做 `clip6` 截断比 full-gain 相干度更高、角度基本不变：0° 为 **0.703 vs 0.677**（方位 -0.14° vs -0.11°，俯仰 -0.1 vs -0.4）；-30° 为 **0.762 vs 0.692**（方位 -31.05° vs -31.19°），而 -30° 的 phase-only 只有 0.691。也就是说，幅度增益不是“估得越全越好”，全量套用可能把噪声/单帧起伏一起放大。

**为什么**：full-gain 逐通道全量套用幅度校正，幅度估计里的噪声/单帧起伏也可能被乘进去；`clip6` 截断相当于给增益加正则。相干度提升而角度不变，说明收益来自被截断约束过的幅度加权，而不是把谱峰拉偏。

**证据（切片命令 ↔ 结果）**：
- 0°：`chamber_0     runs/calib         coh=0.677 az=-0.11 el=-0.4`；`chamber_0     runs/calib_clip6   coh=0.703 az=-0.14 el=-0.1`。
- -30°：`full coh 0.692 az -31.19 el -1.1   clip6 coh 0.762 az -31.05 el -0.5   phase_only coh 0.691 az -31.07 el -0.8`。
- `clip6` 配置由会话脚本写入 `runs/calib_clip6/<angle>/config.json`（切片：`chamber_0 saved runs/calib_clip6/chamber_0 ...`），随后用 `load_config` 加载同一批数据比较。

**边界 / 反例**：
- 切片只给变体名 `clip6` 与结果，没有展开截断的具体实现（是对增益 dB 截断、对幅度比截断，还是对残差截断）；不要把 6 dB 当协议常数，换数据/换实现先复核。
- 只测了 0° 与 -30° 两个角度、单批暗室数据；同一会话的走动数据 `walking full-gain ... edge=0.70` 说明外场俯仰贴边并未被这个幅度策略解决。
- 与 `afm761-amplitude-mismatch-dominates-coherence` 互补：那条说幅度是相干度主因，本条说幅度增益要截断；不是“相位不重要”。

**失败信号（未来命中即该想起本条）**：
- 自校准 full-gain 的相干度低于一个截断增益版本，但角度几乎没变。
- 逐通道幅度增益出现很大的 dB 值，怀疑是噪声被当成失配。
- 在 full-gain 与 phase-only 之间二选一，没试过截断增益。

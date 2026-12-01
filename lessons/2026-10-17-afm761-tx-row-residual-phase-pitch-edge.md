---
id: afm761-tx-row-residual-phase-pitch-edge
type: lesson
status: candidate
scope: global
domain: radar-doa
tags: [afm761, ddma, doa, phase-calibration, pitch-edge, chamber]
triggers:
  - '实测 AFM761/MIMO 俯仰大面积贴在 ±40° 扫描边界，怀疑 DOA 算法或阵列几何'
  - '暗室转台扫角得到方位 ≈ 0.56×转台角（比例不对），想先查通道相位'
  - '想判断俯仰贴边是算法 bug 还是某个 TX 的固定相位偏差'
  - '自标定报出某个 TX 相位偏差很大（如 -165°），不确定是否可信'
  - '有暗室转台/静止目标数据，需要不依赖真值的通道相位诊断'
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4659f9da-ed5f-494e-9192-782aee490173
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [per-channel-phase-calibration-not-power-cycle-stable, known-angle-holdout-validates-doa-geometry, mimo-channel-order-phase-diff-exhaustive-search]
---

# 俯仰贴边先查 TX 行残余相位，不要先改 DOA 算法

## 主张

AFM761 实测出现大面积俯仰贴在 ±40° 扫描边界（本会话 ccm0831 为 53.5%）时，先按 **TX 行**查固定相位偏差：以 z=0 的 TX 行拟合方位，再算其余 TX 行相对该方位预测的残余相位；残余集中成一个常数，就是该 TX 的固定相位偏差，而不是阵列几何或 DOA 算法坏了。本会话自标定给出 TX 相位偏差 `[0, -5, -165, -7]°`（TX2≈−165°）；未校准时暗室转台方位只有 `+0.563·转台角 − 8.12°`，补上后会话记录暗室方位约 1°。

## 为什么

固定相位偏差会整体旋转该 TX 的导向矢量；二维 Bartlett 谱峰因此系统性偏离真实俯仰，目标一多就堆在扫描边界，看起来像"测角算法只能给边界值"。先用几何上干净的 z=0 行定方位，再把其余行的残余相位扣掉方位预测，剩下的常数项就只剩通道相位，能把"算法/几何"与"标定"分开。

## 证据（切片命令 ↔ 结果）

- 实测快拍统计：`快拍 1675 个（每 2 帧取 1 帧，功率 > -25.0 dB），flag_ab 全为 0 秩 1 能量比 中位 0.861（P25 0.764）；Bartlett 相干度 中位 0.583 俯仰贴边 53.5%`。
- 按 TX 行拆相干度：`全部 TX2 行内相干度中位 0.701  全部 TX3 行内相干度中位 0.764  全部 水平子阵（TX0+TX1，8 元）相干度中位 0.738，P25 0.613`。
- 自标定结果：`训练：2423 个快拍，其中水平相干度前 30% 的 727 个用于估计；水平相干度中位 0.762  TX 相位偏差 a（°，相对 TX0）：[0 -5 -165 -7]；RX 相位偏差 b（°，已去线性）：[-14 20 ...]`。
- 暗室转台验证（未校准）：`最强静止目标距离（m）：-60°:2.78  -45°:3.00  -30°:3.17  +0°:3.09  +30°:3.08  +45°:3.02  +60°:2.90  不校准：方位 ≈ +0.563·转台角 -8.12°`；同会话 memory 索引记录校准后 `暗室验证方位 ~1°`。

## 边界

- 残余相位必须"集中成常数"才归因给固定 TX 相位；若残余随转台角/目标变化，优先查阵列坐标、通道序或近场/多径，不要硬套本条。
- 本条不重复 `per-channel-phase-calibration-not-power-cycle-stable`（那条讲标定不跨开机/拆装）；本条只给"俯仰贴边 → 查 TX 行残余相位"的诊断顺序。
- 另一批 1016 楼下 CCM 采集的偏移不同（会话 capture 记录 TX2≈−37°/TX3≈−136°），不能把 ccm0831 的系数套上去；该批被用户判为异常并要求重新采集后再用 calibrate 与 fmcw 对照复查。
- "校准后 ~1°"来自会话 memory 索引摘录，不是本次切片里的独立命令输出；未校准的 0.563×/−8.12° 与自标定相位是命令结果。

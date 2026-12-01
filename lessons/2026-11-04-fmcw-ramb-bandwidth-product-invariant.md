---
id: fmcw-ramb-bandwidth-product-invariant
type: lesson
status: candidate
scope: project:ddm-fmcw
domain: radar-waveform
tags: [fmcw, range-ambiguity, bandwidth, range-resolution, parameter-retune]
triggers:
  - "要求 FMCW 同时满足『最大探测距离 250 m + 距离分辨率 0.2 m』"
  - "限定只改调频斜率 K、不动采样率 fs 与采样点数 N，却要缩短折叠周期 R_amb"
  - "R_amb 与距离分辨率指标互相打架，要判断先放开哪个波形参数"
  - "按 R_amb=c·fs/(2K)、B=K·N/fs 配波形，发现两个指标只能二选一"
  - "设计表/评审里写『只调斜率即可把量程改到 250 m』（失败信号：忽略 R_amb·B 为常数）"
created: 2026-11-04
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:5be19f9a-598d-4024-b6f9-13dbbeb127da
last_verified: 2026-11-04
superseded_by: null
schema_version: 1
related: [frame-doppler-vmax-lambda-over-4tf]
---

# 固定 fs 与 N 时，R_amb·B ≈ c·N/2 是死约束：只改调频斜率换不来「250 m + 0.2 m」

**主张**：FMCW 的折叠周期 `R_amb = c·fs/(2K)` 与带宽 `B = K·Ts = K·N/fs` 相乘会消掉 `K` 和 `fs`，得到 `R_amb·B ≈ c·N/2`（严格式 `c·N·K/(2·Kmg)`）。所以在 `fs`、`N` 固定、只允许改调频斜率 `K` 的前提下，`R_amb` 与 `B` 只能沿这条双曲线此消彼长：**不可能同时把 `R_amb` 压到 250 m 又把分辨率做到 0.2 m**。要同时满足，必须增大 `N`（本例 512 → 约 1250）或改 `fs`。

**为什么**：分辨率只认带宽（名义 `c/(2B)`），量程只认折叠周期（`R_amb`），而这两者通过 `N` 绑在一起。调 `K` 时 `B` 与 `R_amb` 反向等比例变化，乘积不动；以为「斜率是自由变量」就会在评审里写出做不到的指标组合。

**数字（本会话 numbers.txt 导出 + 文档公式）**：
- `Nfast 512`、`B1_hz 1.518933e+08`、`Ramb1_m 508.6321` → `508.6 m × 151.9 MHz ≈ 7.7e10`，与 `c·N/2 = 7.68e10` 相差约 0.6%（`Kmg1=8.847e12` 与 `K1=8.9e12` 的差）。
- 名义 0.2 m 分辨率需 `B ≈ c/(2×0.2) = 750 MHz`；同一乘积下 `R_amb` 只能到 `7.68e10 / 7.5e8 ≈ 102 m`。
- 250 m 与 0.2 m 同时成立：`N = 2·R_amb·B/c = 2×250×750e6/3e8 = 1250`（会话给出的方案即 `N→1250`）。
- 文档 §4.10（`main.tex:1077-1082`）已写明 `R_amb ≈ cN/(2B)`，并注明「带宽 B 一提，R_amb 就按 1/B 缩短」。

**边界 / 反例**：
- 只覆盖「固定 `fs`、`N`，只调 `K`」这一种受限重配；放开 `N` 或 `fs` 后两指标可以同时满足，代价转移到 CPI、存储与 ADC 速率（同仓变体改为 `fs_cfg=70e6`、`N1=700/N2=875` 即走这条路）。
- 分辨率口径是 `c/(2B)` 名义值；加窗会展宽主瓣——同仓 `Range_250m_0p2m.m` 注释按 Hamming 展宽取 `B=1.0 GHz → 名义 0.15 m → -3dB 约 0.2 m`，所以「0.2 m 需要 750 MHz」只在名义口径下成立。
- 本条是文档公式 + 导出数字的算术推导，**没有**跑新参数配置复验（会话在落地前被中断）；实际重配后仍需用 `export_design_numbers.m` 重导 `Ramb*/B*` 核对。
- `Kmg≈K` 的近似在 `gama` 占比大时会失效，此时必须用严格式算乘积。

**失败信号**：需求写「量程 250 m、分辨率 0.2 m」，实现方案却只列「把 K 调大/调小」，`N` 与 `fs` 一动不动。

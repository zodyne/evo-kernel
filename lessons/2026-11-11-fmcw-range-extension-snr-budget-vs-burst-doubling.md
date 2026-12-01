---
id: fmcw-range-extension-snr-budget-vs-burst-doubling
type: lesson
status: candidate
scope: project:maw
domain: radar-waveform
tags: [fmcw, range-extension, snr-budget, integration-gain, waveform-retune]
triggers:
  - "要把 FMCW 探测距离从 350~370 m 扩到 450 m，做行人这类小 RCS 目标"
  - "扩距方案只报『距离覆盖达标』，却没给同一目标距离处的 SNR 差（失败信号）"
  - "想靠子帧内 burst/chirp 数翻倍（×2 积累）补扩距带来的信噪比亏空"
  - "评审波形修改方案里的 dB 数字，怀疑 R⁴ 双程损耗与积累增益没逐项对账"
  - "扩距后距离分辨率从 0.79 m/bin 掉到 1.0 m/bin，要判这是必然代价还是配错"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:57d5d10c-f99a-47eb-a809-79760809a49f
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
related: [fmcw-ramb-bandwidth-product-invariant, radar-derived-param-mhz-hz-unit-slip]
---

# 扩距 +24% 的 SNR 亏空 ≈ R⁴ 的 3.7 dB，子帧 burst 翻倍只回 ~3 dB：净值仍是负的

**主张**：把 FMCW 探测距离从 364 m 扩到 450 m（+24%），光靠"每子帧 burst 数 1 → 2"补不回来。双程回波按 `R⁴` 走，`(450/364)⁴ ≈ 2.34`，即约 **3.7 dB**；burst 翻倍的积累增益理论上约 **3 dB**，两者基本抵消，本例最终 450 m 处仍比原波形 364 m 处 **低约 1 dB**。所以扩距方案必须显式给出「同目标距离处的 SNR 差」，只写"距离覆盖达标"是默认亏空被藏起来了。

**为什么**：量程指标和 SNR 指标是两条账。改斜率换来的量程是"看得见那么远"，而能否检出取决于该距离处的 SNR；扩距若无代价，等于凭空多出 3.7 dB 链路预算。再把积累增益当成"白送 3 dB"就会得出"扩距不掉性能"的错误结论——3 dB 攒的正好被 R⁴ 吃光。

**本会话的具体数字（公式推算，未实测）**：
- 现状：斜率 `K=11.85 MHz/µs`、`Ta=16 µs` → `B=K·Ta≈189.6 MHz` → `c/(2B)=0.7911 m/bin`，覆盖 364 m（`maw_doa_package/README.md` 文档 5.1 候选 `0.364` / `−1.30 dB`，由 `rg -n "0\.79|0\.364|..."` 命中）。
- B2 方案（写入 `波形修改方案_B2_450m行人.md`）：`K: 11.85 → 9.375 MHz/µs`（`B=150 MHz` → 分辨率 `1.000 m/bin`），**每子帧 burst 数 1 → 2**，其余 chirp 时序不动。
- 结果：450 m 覆盖达标；**450 m 处 SNR 仍比原波形 364 m 处低约 1 dB**。

**边界 / 反例**：
- 上述全是解析推算，会话里未跑实测、未做回波仿真；SNR 差 1 dB 是账面值，不是验收值。
- 净值 `−1 dB` 不是单一机制的结果：R⁴ 损耗（−3.7 dB）、burst 翻倍积累（≈+3 dB）、距离 bin 变宽 `0.7911→1.000 m/bin`（约 +1 dB/bin 噪声带宽）三项方向互相抵消，**不要用其中任何一项单独解释这 1 dB**，否则会把"账算错"当成"物理必然"。
- burst ×2 的 +3 dB 是相干积累的理想值；行人这类起伏目标、或 burst 间相位去相关时会明显打折，此时净值更差。
- 想真正净赚，需要 4× 量级的积累（burst 或帧数）或提高发射功率/积累时间；只翻一倍不够。

**证据链接**：会话内 `python3 -c` 计算 `B=K*Ta; fc=76e9+K*5e-6+B/2; lam=c/fc; dv=lam/(2*...)`（切片保留命令行，输出未保留）；`rg` 命中 README 的 `0.7911 m/bin` 与 `0.364`；结论写进 `/Users/zodyne/Desktop/maw/波形修改方案_B2_450m行人.md`。

**失败信号**：波形方案/评审表里"最大探测距离"一栏改成 450 m，"SNR/检测概率"一栏却写"与现波形相当"或干脆空着。

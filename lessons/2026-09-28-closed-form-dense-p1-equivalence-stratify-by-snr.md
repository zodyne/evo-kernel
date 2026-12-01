---
id: closed-form-dense-p1-equivalence-stratify-by-snr
type: lesson
status: candidate
scope: global
domain: signal-processing
tags: [doa, closed-form, dense-reference, equivalence, snr, p1, verification]
triggers:
  - "要用闭式解替换稠密波束扫描/参考实现，准备宣布两者等价"
  - "闭式解 vs dense 参考的对拍只在单次检查上通过（失败信号：报出 ~1e-16 方向误差就收工）"
  - "低 SNR（0 dB）点上闭式解 p1 与 dense 参考差得多，想判是算法差异还是实现 bug"
  - "等价性/替换安全性结论要写进文档或提交信息，需要声明覆盖了哪些工作点"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d9de9faf-ba6a-410c-b6b7-1657a886dfc1
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [doa-source-disagreement-stratify-by-p1-quality, dual-impl-cross-check-tolerance-grid-anchored, cfar-vectorization-exact-equality-gate]
---

# 「闭式解 ≡ 稠密参考」的结论要带 SNR 条件：0 dB 有 32% 点 p1 差 >0.02

## 主张

闭式解（`p1_cf`）与 dense 参考的 p1 一致性**随 SNR 显著变化**：本会话的分 SNR 探针在 0 dB 输出
`p1_cf<dense-0.02 = 0.320`、`med(p1_cf-dense) = -0.0056`，在 5 dB 降到 `0.145`、`-0.0010`。
同一会话另一项检查报 `max dir err 8.617648093045562e-16`、`min p1 1.0000000000000002` 级别的完全一致，
只引这一项就会把结论写成「两者等价」。所以等价/替换安全性结论必须声明工作 SNR，并在低 SNR 点单独对拍，
不能让一次在理想工作点上的对拍代表全区间。

## 为什么

`p1_cf<dense-0.02` 这类一致性指标是**工作点的函数**：低 SNR 时归一化相干量对噪声更敏感，
两组数值的差被放大（0 dB 有近三分之一点差超过 0.02，5 dB 降到约七分之一）；只在一个工作点采样的对拍
只覆盖了那一个 SNR，覆盖不到低 SNR 段的退化。结论里不带 SNR 条件，下游就会把它当全区间成立来用。

## 证据（切片命令 ↔ 结果）

- 会话内新写的分 SNR 探针（`scratchpad/probe.py`，`python3 -u probe.py 2>&1 | cat`）输出表头与两行：
  `SNR  p1_cf<dense-0.02  med(p1_cf-dense)  angErr>0.05  flat-p1 med`
  `0  0.320  -0.0056  0.908  0.1274`
  `5  0.145  -0.0010  …`
- 单次检查（`python3 -c "… from python.lib.beamforming import * …"`）→
  `max dir err 8.617648093045562e-16 min p1 1.0000000000000002 labels [  0   0 500] fig script parses …`

## 边界 / 反例

- 切片**未展示探针源码**，也没有对低 SNR 差异的归因实验；本条只陈述表头字面定义的量
  （`p1_cf<dense-0.02`：闭式 p1 比 dense 低 0.02 以上的点占比；`med(p1_cf-dense)`：p1 差的中位数），
  **不推断「为什么低 SNR 下闭式解更低」**（算法口径差异与噪声导致的两条实现差异未区分）。
- 数字只有 0 dB / 5 dB 两个工作点的单次实测，无误差棒；`0.320` / `0.145` 不是该链路的固定常数。
- 不适用二值判决类输出（那类要用精确集合相等而非容差，见 `cfar-vectorization-exact-equality-gate`）。
- 与 `doa-source-disagreement-stratify-by-p1-quality` 的区分：那条按 **p1 质量**分层统计两套测角输出的分歧，
  本条按 **SNR** 分层核对闭式解与 dense 参考的 p1 一致性，用于限定等价性声明的适用范围。

## 失败信号（未来命中即该想起本条）

- 等价性验证只有一个工作点的输出（尤其只有理想/高 SNR 快拍），就写进提交信息或文档说「等价」。
- 低 SNR 帧上闭式解 p1 明显低于稠密参考，先怀疑自己实现错了，而没先按 SNR 分层看差异集中在哪一段。

---
id: afm761-amplitude-mismatch-dominates-coherence
type: lesson
status: candidate
scope: global
domain: radar-calibration
tags: [afm761, coherence, amplitude, phase-calibration, ablation]
triggers:
  - "AFM761/CCM 通道校准后相干度仍然低，想判断是幅度还是相位问题"
  - "只校相位（phase-only）后相干度反而低于 raw（失败信号）"
  - "比较内置校准 / 自校准 / 幅度消融的相干度"
  - "16 路虚拟通道幅度不一致，怀疑幅度失配拖累相干积累"
  - "设计通道校准方案，纠结要不要估逐通道幅度"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:98dd5861-1cb3-4856-9d6b-85a81856522f
last_verified: 2026-10-18
superseded_by: null
schema_version: 1
related: [afm761-tx-row-residual-phase-pitch-edge, per-channel-phase-calibration-not-power-cycle-stable, calibration-fit-rate-capped-by-cell-purity]
---

# AFM761 暗室数据的相干度瓶颈主要在逐通道幅度，不在相位

**主张**：同一批 AFM761 2026-04-29 暗室 0° 数据（100 帧、内置预设 `afm761-2026-10`）上，raw 相干度 0.633；只施加幅度校正（切片输出标签 `ampUB`）升到 **0.825**；只施加相位校正（`phaseOnly`）反而降到 **0.616**；内置全校准也只有 **0.638**（在其上再做相位消融为 0.599）。30° 同样呈同方向：`raw 0.765 → ampUB 0.952`。所以“校准=校相位”是不够的，比较校准方案时必须把幅度和相位分开消融，否则会把幅度失配误判成相位问题。

**为什么**：16 路虚拟通道的幅度不一致等价于给阵列加了一个固定的空间加权/锥削，直接损失相干积累增益。相位消融在本批数据上没有带来增益，phase-only 甚至低于 raw；这说明在**相干度**这个指标上幅度是主因，但不能反推相位对角度不重要（角度问题见 `afm761-tx-row-residual-phase-pitch-edge`）。

**证据（切片命令 ↔ 结果）**：
- 0°：`raw coh/ampUB/phaseOnly=[0.633 0.825 0.616]  builtin=[0.638 0.826 0.599]`。
- 30°：`raw coh/ampUB/phaseOnly=[0.765 0.952 ...]`（后半截在切片中截断）。
- 同一批内置全校准：`chamber0 full: az=-0.0 el=+2.2 coh=0.638`，没有达到幅度消融的 0.825。
- 数据路径 `data/afm761_20260429暗室/761/0`，内置校准预设 `afm761-2026-10`。

**边界 / 反例**：
- `ampUB` 是幅度消融/上界（用测得幅度，不带相位校正），0.825 不是可实现的自校准结果；不能用它承诺“装上幅度校准就能到 0.825”。
- 只测了 2026-04-29 暗室 0°/30°、100 帧、内置预设这一种组合；换批次、外场走动数据或别的预设未验证。
- 本条讲的是**相干度**。相位偏差对俯仰贴边/角度偏差的影响见 `afm761-tx-row-residual-phase-pitch-edge`；相位错可以导致角度错而相干度不低，两者不矛盾。

**失败信号（未来命中即该想起本条）**：
- 只做 phase-only 后相干度低于 raw。
- 校准后相干度上不去，却一直查相位/阵列几何。
- 看到“校准只校相位”的说法，准备据此设计或评估方案。

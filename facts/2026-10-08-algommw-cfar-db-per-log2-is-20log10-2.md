---
id: algommw-cfar-db-per-log2-is-20log10-2
type: fact
status: validated
scope: project:algommw-plus
domain: radar-dsp
tags: [algommw, cfar, log2, db, threshold, constant]
triggers:
  - "核对/移植 algommw(-plus) 的 CFAR 门限，需要在 log2 域值与 dB 之间换算"
  - "看到 CFAR_DB_PER_LOG2，不确定它对应 20·log10(2) 还是 10·log10(2)（失败信号：dB 口径差一倍）"
  - "CFAR 门限/噪底整体偏移约 6 dB 或固定倍数，怀疑域换算系数用错（失败信号）"
  - "把 CFAR 常数抄到新语言/新头文件时想写 6.02 近似替代精确值"
  - "审查 log2 域检测/门限代码里 dB 与 log2 单位的混用"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8c25-7475-af70-367f07d331f3
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [rdmap-log2-domain-average-is-geometric-mean, panel-db-convention-slope-two-detector]
---

# `CFAR_DB_PER_LOG2` 精确等于 20·log10(2) = 6.020599913279624

**主张**：algommw(-plus) 的 `CFAR_DB_PER_LOG2` 定义为 `6.020599913279624`，数值上精确等于 `20 * log10(2)`（也精确等于 `10 * log10(4)`）——是 log2 域值换算到 dB 的系数（20·log10 幅度口径）。功率口径的每倍系数是 `10 * log10(2) = 3.010299956639812`，两者不能互换；也不要写成 `6.02` 近似。

**为什么**：log2 域的量与 dB 之间差一个固定的口径系数：幅度 dB 用 `20·log10`，功率 dB 用 `10·log10`。拿错口径会让门限/噪底整体差 2 倍（约 6 dB），检测率整体偏移但不会报错，排查时容易误判成算法问题。库内选定的精确值直接回答了该用哪个口径。

**证据（切片命令 ↔ 结果，逐字）**：

- 宏定义：`grep -n "CFAR_DB_PER_LOG2\|bPowerMean" core/include/core/dpu/cfar/cfar.h` →
  `22:#define CFAR_DB_PER_LOG2 6.020599913279624`
- 精确等式（同会话在 algommw-plus 下跑 python 核对）：
  `20*log10(2) = 6.020599913279624`
  `10*log10(4) = 6.020599913279624`
  `define      = 6.020599913279624  same: True`

**反例 / 边界**：

- 本会话只核到宏定义与数值恒等；乘法/除法方向、在门限比较前还是比较后施加，**未**在本会话逐点核对，移植/改动时以实际调用点为准。
- 若目标场景明确是功率域 `10log10`（例如对功率谱做 dB 报数），换算系数应为 3.0103，不要套用本条。
- `6.020599913279624` 是 double 字面量；在 float32 上下文里 `(Real_t)` 收窄后与精确值的差异属于另一类数值问题（见 `fma-contraction-invalidates-bitwise-acceptance-gates` 一类的逐位验收）。

**失败信号（未来命中即该想起本条）**：

- CFAR 门限或噪底整体偏移约 6 dB / 固定 2 倍，而算法公式推导没看出错。
- 代码里出现 `6.02`/`3.01` 手写近似，或两侧分别用 20log10 与 10log10 口径。
- 把 log2 域阈值与 dB 域阈值直接比较，没有经过统一系数换算。

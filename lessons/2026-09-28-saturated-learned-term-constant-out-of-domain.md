---
id: saturated-learned-term-constant-out-of-domain
type: lesson
status: candidate
scope: global
domain: machine-learning
tags: [hardtanh, saturation, domain-shift, additive-residual, auc, score-decomposition]
triggers:
  - "加性学习项 score = 锚 + g(x) 的幅度远大于锚，但加了它 AUC 与纯锚完全相同（失败信号）"
  - "要判断一个学习项在外域（跨场景/跨域）上是否真的起作用"
  - "网络隐层用 hardtanh/tanh 饱和激活，怀疑输出被量化成阶梯"
  - "学习项在训练域 AUC 很高，换域后准备断言它'退化成常数'"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b50b7013-806a-4d2c-bcba-f585ac738de5
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
---

# 学习项跨域失效的机制常是饱和激活 + 域外样本整片落进同一格

## 主张

评估 `score = 锚 + g(x)` 里的学习项 g 时，"幅度大"不能证明它有效；要在目标域上数 g 的有效取值。本次 g 的幅度可达锚的约 100×，但隐层 hardtanh 饱和把输出压成少数饱和格的阶梯函数；域外场景（000028，snr 中位 8.47→24.55）的全部 3,911 个正类点整片落进同一格，g 在该域上成了常数，于是 AUC(锚+g) 精确等于 AUC(锚)。遇到"AUC 不变"先查饱和格与域偏移，不要停在"g 退化成常数"这种表面描述。

## 证据（本会话命令 ↔ 结果）

- 训练域统计：`g 的 std 141.9298  |g| 中位 232.0072  唯一值占比 1.1%  AUC g 单独 0.9533`——幅度大、取值高度量化。
- 机制调查终答：`hardtanh 把 g 变成 4 个隐藏单元饱和符号码的阶梯函数，而 000028 的全部 3,911 个正类点恰好整体落在同一…`；另一条：`g 在正类上逐位相同、在 99.90%（另一折 97.99%）的域上是同一个常数——…000028 是域外数据（snr 中位 8.47→24.55、ener …`。
- 追问起点是"g 幅度压过锚 100×，为何 000028 的 AUC 仍精确等于闭式 s"（diag_anchor.py 文档头）；结论落地为架构被证伪（git：`研究：物理锚定残差 score = s + g(x) —— 提出、仿真与证伪`）。

## 边界 / 反例

- 同域内唯一值占比本来就低（离散特征）时，"1.1% 唯一值"不必然是异常；判定要结合目标域的落格数。
- 饱和不等于失效：若目标域样本分布在多个饱和格，g 仍有判别力；失效特指"目标域整体落进同一格"。

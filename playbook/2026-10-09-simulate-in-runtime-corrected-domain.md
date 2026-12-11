---
id: simulate-in-runtime-corrected-domain
type: lesson
status: validated
scope: global
domain: machine-learning
tags: [simulation, domain-consistency, calibration, feature-engineering, radar, model-training]
triggers:
  - "用物理仿真训练模型，但线上特征先经过标定/流形修正"
  - "训练数据在原始快拍域生成，运行时却输入 cal/c' 修正后的特征（失败信号）"
  - "想换通道标定资产却不确定模型是否必须重训"
  - "仿真 AUC 很高，实测场景效果异常，怀疑训练域与部署域不一致"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pin-generated-model-asset-to-training-recipe, leakage-control-feature-set-auc-one]
---
注入对账：无注入，本会话无需裁决。

# 仿真训练数据必须落在运行时相同的修正域

## 主张

如果部署链路先把快拍变换为修正域（例如 `y = x ⊙ cal ⊘ c'`），物理仿真和特征提取也必须在同一修正域生成训练样本；不要在原始域训练、在修正域推理。换标定是否需要重训，只有在模型输入特征对标定变化不敏感并经过对照验证时才能免训，不能从“模型文件可加载”推断。

## 为什么

会话中的仿真器明确生成修正域快拍 `y = x ⊙ cal ⊘ c'`，并对其运行与真实数据相同的闭式特征；仓内文档同时把网络输入定义为修正域特征，并记录“换 cal/c' 不必重训”。这套约束把训练域、真实数据域和部署输入域对齐；若仿真省略该变换，网络会学习到部署时不存在的通道相位/幅度分布，离线验证的高 AUC 就不能代表线上判决。

## 证据

- 切片第 158 行：仿真模块说明 `corrected domain y = x ⊙ cal ⊘ c'`。
- 切片第 349、397 行：训练数据说明再次写明真实数据经 `cal` 与 `c'` 后生成同一修正域快拍，再走同一个闭式特征。
- 切片第 321–326 行：仓内资产说明把输入描述为修正域特征，并写入“换 cal/c' 不必重训”。
- 切片第 1157 行：运行时 `compute_features` 只依赖 `cal` 与 `c'`，说明这两个资产位于模型输入特征链路上。

## 边界 / 反例

- 本条证明的是域一致性的工程约束，不证明“换任意标定都绝对不必重训”；改变标定若改变输入分布或特征定义，仍需重训/复验。
- 若模型显式把标定参数作为条件输入，域对齐方式会不同，但仍必须把训练时的变换与部署时的变换写成同一契约并做数值对拍。
- 仿真域一致不等于仿真足以代表实测；还要用独立实测场景和 GT/回归集验证。

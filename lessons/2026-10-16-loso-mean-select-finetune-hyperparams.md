---
id: loso-mean-select-finetune-hyperparams
type: lesson
status: candidate
scope: global
domain: reproducible-ml
tags: [loso, cross-validation, hyperparameter, finetune, edge-labeling, rec-at-eqfk]
triggers:
  - "用少量外场场景微调网络，要选 α / epochs / lr 这类超参"
  - "超参扫描只报了单场景指标，想判是否会过拟合某个场景"
  - "各折指标口径不一致（不同误留水平下比召回），想找可比口径"
  - "伪真值训练的模型要在留出场景上验证，需要选配置"
  - "候选模型 JSON 产出多个版本 (model_*.json)，要决定哪个转现役"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:538dee8c-37cc-4d6e-94ce-dd6716ed2e93
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
---

# 少场景微调选超参用留一场景（LOSO）均值 + 等误留召回，而不是单场景指标

## 主张

只有少数外场场景（本例 3 个）做伪真值微调时，超参扫描（α/epochs/lr）应以留一场景（LOSO）的跨场景均值为选择依据，并同时报各场景分解；横向比较还要用「等噪声误留下的召回（rec@eqfk）」这类同口径指标，避免各配置工作点不同却直接比召回。

## 为什么

- 单场景调参会把该场景的噪声/杂波分布记进网络，换场景就失效；LOSO 均值迫使配置在没见过的场景上也成立。
- 不同 α/epochs 的 KEEP 率不同，误留率随工作点漂移；直接比召回会奖励「放得更松」的配置。`rec@eqfk`（把误留对齐到同一水平再比召回）让比较可判。
- 用留出场景（0914）做最终验证，训练/选参场景与验证场景分离，避免选择性偏差。

## 证据（会话切片中的命令 ↔ 结果）

- `scratchpad/loso.py` 输出逐配置分场景与均值，例如 `{'alpha': 0.0, 'init': 'finetune'} | 30m: auc 0.924 rec 0.804 fk 0.018 rec@eqfk 0.804  50m: auc 0.944 rec 0.782 fk ...`。
- `scratchpad/sweep.py` 输出：`{'alpha': 0.1, 'epochs': 8, 'init': 'finetune', 'lr': 0.001} | 均值 auc 0.9537 rec 0.866 fk 0.028 rec@eqfk 0.845 | 各场景 ...`。
- `scratchpad/sweep2.py` 与基线对照：`基线 仿真 {auc 0.95933844665, rec 0.927995, fk [0.149, 0.303, 0.031, 0.051]}；α=1.0 ep=20 | LOSO auc 0.9757 rec 0.91...`。
- 扫描后落盘候选 `model_a1.json` / `model_a3.json`，并另用 0914 作留出验证（`== 0914 (验证) ... 基线 放行 23.9% 召回 66.8% 噪声误留 4.7% ...`）。

## 边界 / 反例

- 场景数 = 3 时 LOSO 均值方差很大，可能被单个场景主导；均值必须和各折一起看，不能只看一行均值。
- `rec@eqfk` 要求误留对齐过程本身可复现；若基线误留水平选得不同，跨报告比数字仍会错。
- 仿真基线与外场微调的工作域不同（ε 失配/域偏移），LOSO 只解决「选哪个配置」，不证明模型在真实运行域也最优。

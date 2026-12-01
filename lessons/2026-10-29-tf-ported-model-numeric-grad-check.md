---
id: tf-ported-model-numeric-grad-check
type: lesson
status: candidate
scope: global
domain: machine-learning
tags: [tensorflow, 梯度校验, 有限差分, 论文复现, 自定义层, 反向传播]
triggers:
  - '从论文仓库移植/改写 TensorFlow 模型（自定义层、手写 loss、自编码器）后准备跑训练或仿真'
  - '移植模型的 loss 不下降或异常，怀疑自定义层反向传播写错'
  - '要拿移植模型的仿真结论做工程判断，但还没确认反向传播实现正确'
  - '论文代码里同时有"复用结构"和"新写结构"，想分别确认两侧梯度都对'
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:70b0f003-90ab-4073-8c08-63859a538a35
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [dual-impl-cross-check-tolerance-grid-anchored]
---

# 移植论文 TF 模型后先做数值梯度校验（rel err ~1e-6）再跑实验

## 主张

把手写的/移植的 TF 模型（本会话是从论文仓库抄来的 `Ensemble_Model`：分类器 + 自编码器）拿去跑研究脚本之前，先用有限差分对解析梯度做数值校验，并且**按子模型分别报相对误差**：本会话 `classifier grad rel err max 1.2487815291373744e-06`、`autoencoder grad rel err max 8.506142292022631e-08`，两个量级都落在 1e-6 以下才继续跑。

## 为什么

自定义层/手写 loss 的解析梯度写错不会抛异常：训练照常跑、loss 照常下降一点，只是数值不对，事后从指标上无法与"论文方法本身在本数据上效果一般"区分开。数值梯度对拍是唯一能在跑实验前把"反向传播实现是否正确"这一维固定住的手段，成本是几十行脚本、秒级运行。分模型报误差还能区分"新写的自编码器"与"从论文抄来的分类器"两条路径——本会话新写部分的误差（8.5e-08）比复用部分（1.2e-06）还小，说明复用代码也不是免费正确的。

## 证据（切片命令 ↔ 结果）

- 校验脚本落在临时目录：`mkdir -p …/scratchpad/checks && cat > …/checks/<…>.py <<'EOF'`，随后运行输出：
  `classifier grad rel err max 1.2487815291373744e-06` / `autoencoder grad rel err max 8.506142292022631e-08`。
- 被校验的模型来自论文仓库源码：`cat $D/ensemble_model.py` 输出 `import tensorflow as tf import numpy as np class Ensemble_Model(): def __init__(self, input_size_sf, hidden_size_sf…`。
- 校验通过后研究脚本才正式跑：`python3 research/dnn-doa/spc865_dnn_doa_study.py > …`，任务输出 `exit 0`。

## 边界 / 反例

- 切片只给出 rel err 的两个数值，没有记录差分步长、dtype（float32/float64）与校验样本数；阈值 `1e-6` 依赖这些设定，换精度或换网络规模要重跑，不能直接套数值。
- 梯度校验只证明"解析梯度与数值梯度自洽"，**不证明**网络结构/损失与论文一致，也不证明方法在本系统配置上有效；本会话后半段对 ±23° 视场的结论与移植是否忠实是两件事。
- 校验是"跑前一次性闸门"，不是回归用例：改过模型代码后应重跑，本会话切片里没有看到它被纳入正式测试。

## 失败信号（未来命中即该想起本条）

- 移植来的模型直接开跑长实验（上千次蒙特卡洛/多轮训练），中途才发现 loss 行为异常。
- 自定义层的 loss 能下降，但结果与论文差一个量级，且无法判断是实现错还是配置不同。
- 只校验了新写的子模型，默认"从论文仓库抄来的部分不会错"。

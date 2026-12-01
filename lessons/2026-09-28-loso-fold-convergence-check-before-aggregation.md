---
id: loso-fold-convergence-check-before-aggregation
type: lesson
status: candidate
scope: global
domain: machine-learning-evaluation
tags: [loso, cross-validation, least-squares, optimizer-convergence, metric-aggregation]
triggers:
  - "聚合 LOSO/交叉验证各折指标，或准备引用『N/M 折为正』之前"
  - "折结果里存了 fit.message / fit.success 等优化器退出状态，却只看总分（失败信号）"
  - "least_squares 输出 STOP: TOTAL NO. OF ITERATIONS REACHED LIMIT 或 success=false"
  - "同一模型的各折指标直接平均/计票，个别未收敛折被静默混入（失败信号）"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:8ecff674-7d5c-4196-b551-ff911945a9ef
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
---

# 聚合 LOSO 折指标前先逐折查优化器收敛状态

**主张**：把 `least_squares` 的逐折拟合结果拿去聚合（平均、"N/M 折为正"之类计票）之前，先逐折读 `fit.success` / `fit.message`；只要混着 `STOP: TOTAL NO. OF ITERATIONS REACHED LIMIT`（或 `success=false`）的折，该折的指标就不是同口径结果，不能静默与其他折平均/计票——要么放宽迭代上限/容差重跑，要么剔除并在结论里注明有效折数。本会话对 `results/closed_form_threshold_loso.json` 的检查显示，折结果里确实同时存在正常收敛与撞迭代上限两类。

**证据（本会话命令 ↔ 结果）**：

```
$ python3 -c "
import json
d=json.load(open('results/closed_form_threshold_loso.json'))
print(set(r['fit']['message'] for r in d['folds']))
m=json.load(...
  ↳ {'STOP: TOTAL NO. OF ITERATIONS REACHED LIMIT', 'CONVERGENCE: RELATIVE REDUCTION OF F <= FACTR*EPSMCH'} {'success': Fals...
```

折 JSON 自带 `fit.message` / `fit.success`，且消息集合里同时出现正常收敛与撞上限两种、`success` 非全 True——说明"未收敛折"在本项目的 LOSO 结果里是实际存在的，检查成本只是一行 print。

**边界 / 反例**：

- 撞迭代上限 ≠ 结果一定错：可能只是容差设得过严、或目标函数已到平台；但"可能无害"不是不检查的理由，先处置（放宽 MaxIter/容差重跑或单独标注）再聚合。
- 拟合若可离线复算就可以重跑；若不可复算，"剔除该折"会改变分母，必须在结论里交代有效折数是几，不能沿用原 N。
- 聚合指标的分母是"有效折数"：未收敛折与收敛折不是同一分布，混着用轻则指标被拉偏，重则"N/M 折为正"的计数里包含根本没拟合成功的折，支撑不起评审结论。

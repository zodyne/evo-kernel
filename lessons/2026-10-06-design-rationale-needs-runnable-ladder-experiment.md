---
id: design-rationale-needs-runnable-ladder-experiment
type: lesson
status: candidate
scope: global
domain: experiment-methodology
tags: [ablation, auc, design-rationale, documentation, experiments, reproducibility]
triggers:
  - "给算法/网络/特征写设计说明书或评审材料，每个'为什么是 X 不是 Y'只有叙述没有数字"
  - "被问某个设计要素（激活函数、层宽、输入特征）是否必要，答不上来"
  - "文档声称'每个设计都必要'但没有消融/外推实验（失败信号）"
  - "交付要求设计选择可证伪，需要补可跑的实验脚本"
  - "实验只留下截图/口头数字，脚本与结果 JSON 没进仓（失败信号）"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6b104b36-8783-4b7e-92b1-13730010d689
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: []
---

# 设计说明书的每个"为什么"要配可跑实验：本例用 AUC 阶梯把每个要素的增量钉成数字

## 主张

当说明书/评审要论证"网络与特征为什么这么设计"时，把每个设计选择做成可跑的阶梯实验——每档只增加一个要素，报出指标（本会话 AUC：固定规则 0.8528 → 免训练闭式解 0.9181 → …每档 +1 个要素），并把脚本与结果 JSON 随文档一起进仓。叙述性理由不可证伪，阶梯给了每档增量一个数字。

## 为什么

"两层是必需的""tanh 比 ReLU 好"这类句子在文档里无法被反驳；而一个每档只变一个要素的消融链能回答"去掉它会掉多少"。本会话正是把"网络搭建"这一节的论证从设计者口吻改成实验支撑：先在 scratchpad 跑 `e_ladder.py` 确认阶梯，再落成仓内 `docs/compute_opt/scripts/ladder.py`，结果写进 `results/*.json`，最后同 commit 进仓——读文档的人可以重跑同一脚本复现每个数字。

## 证据（切片命令 ↔ 结果）

- lab 探针：`e_ladder.py` → `L0 固定规则（烧录常量） AUC = 0.8528  L1 不训练：−(1−p1)/(ε+b)（把亏空除以预期亏空） AUC = 0.9181  L1' 不训练：−(1−p1)…`。
- 仓内正式脚本复跑：`cd /Users/zodyne/Dev/pcf_bundle_v2 && time python3 -B docs/compute_opt/scripts/ladder.py 2>&1 | tail -16` → `固定规则（烧录常量） AUC = 0.8528  [免训练] 取自 adaptive_mlp.json 的 val.auc.fixed −(1−p1)…`。
- 脚本/结果进仓：`git add docs/compute_opt/scripts/ladder.py docs/compute_opt/scripts/extrap.py docs/compute_opt/results/ladder.json docs/compute_opt/results/extrap.json …` → 提交 `dbde23e 算力优化：补 AUC 阶梯与激活外推两个实验`；随后 `12b9451 原理说明书：第 5 节补网络设计依据（tanh、16×16、输入、输出头）与互动实验台`。
- 同一模式还做了激活函数域外推（`extrap.py`）：`relu 1 ε×30 med/p95/flip [0.631, 3.566, 0.077]  SNR120 med/p95/flip [0.93, 12.611, 0.058]`——把"训练域外会不会崩"也量化。

## 边界 / 反例

- 阶梯每档必须只加一个要素，否则增量无法归因；多要素同加时 AUC 变化只是联合效应。
- 单一指标不够：本会话同时报中位数/p95/翻转率，避免只看均值。
- 外推实验的工况在训练分布外，数字不能当作正常性能承诺。
- 数字、脚本、文档要同批进仓并互相引用；只在会话里跑过、结果没落盘的"实验"等于没有。

## 失败信号（未来命中即该想起本条）

- 说明书/答辩里"我们选择了 tanh/两层/16×16"只有理由没有可跑实验。
- 消融把多个要素一起加，指标变化归因不了。
- 实验脚本留在 scratchpad、results 未入库，文档里的数字无法复现。

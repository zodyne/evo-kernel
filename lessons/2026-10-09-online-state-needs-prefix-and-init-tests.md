---
id: online-state-needs-prefix-and-init-tests
type: lesson
status: candidate
scope: global
domain: online-algorithms
tags: [streaming, causality, stateful, initialization, prefix-invariance, regression-test]
triggers:
  - "给逐帧/逐窗在线算法写 EM、滤波器或自适应状态更新"
  - "在线结果可能偷看未来帧，想证明每帧输出只依赖当前及之前输入"
  - "算法从不同初始值启动，最终结果看似相同但没有初始化鲁棒性测试"
  - "把离线整段评估改成流式处理，缺少前缀截断回归闸门"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: test
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [online-em-threshold-median-mstep-avoids-feedback, window-adaptive-gain-needs-causal-budget]
---
注入对账：无注入，本会话无需裁决。

# 在线状态更新要用前缀不变性和双侧初始化测试证明因果性与收敛边界

## 主张

逐帧/逐窗在线算法的测试不能只检查整段最终指标；至少加入两类回归：对同一输入截断未来帧，前缀内每一帧的输出必须逐位/按明确容差不变；从偏低和偏高的合理初值分别启动，关键状态都要回到规定误差范围。前者抓未来信息泄漏，后者抓“只在默认初值下看似收敛”的假适应。

## 为什么

会话中的自适应判决测试明确验证了“第 k 帧的 log-odds 只由前 k 帧决定：截掉后面的帧，前面逐位不变”，并验证 ε 从 `0.005` 与 `0.05` 两侧起跑都能收到真值 ±15%、γ₀ 收到 3° 内；之后完整套件为 `Ran 68 tests ... OK`。这两个性质分别约束在线算法的因果性和初始化鲁棒性，比只比较最终 KEEP 率更能防止状态更新悄悄使用未来数据或依赖一个特定初值。

## 证据

- 切片第 265–270 行：AdaptiveDecisionTests 输出前缀因果测试通过，以及两侧 ε 初值和 γ₀ 误差测试通过；完整套件 `Ran 68 tests in 3.286s OK (skipped=10)`。
- 切片第 631–650 行：实现按帧 `step` 更新，`calibrate` 按时间顺序从头运行并记录当时状态，说明测试对应的是实际在线状态路径而非静态公式。

## 边界 / 反例

- “逐位不变”只适合确定性、固定浮点环境；并行归约或随机算法应改用有理由的容差和随机种子固定。
- 双侧初值范围必须来自允许配置/物理范围；它不证明任意错误初值都能收敛。
- 前缀不变性证明因果依赖，不证明模型分类正确；仍需独立场景、GT 或黄金输出验证。

---
id: variant-oracle-scope-to-component
type: lesson
status: candidate
scope: global
domain: testing
tags: [a-b-testing, regression, oracle, variant, tracker, ci]
triggers:
  - "用 CI 矩阵换 tracker/依赖版本跑回归，基线对账总是失败"
  - "变体流水线里 track_ids/tracks 与基线不同，但信号侧输出一致"
  - "要区分“预期下游差异”和“真回归”"
  - "给 A/B 变体设计 oracle 或放行字段"
  - "同一个回放基线既要测 pinned 版本，又要测换库版本"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port, cross-environment-reconcile-by-output-layer]
---

# 换依赖版本的 A/B 回归：oracle 按被测组件裁剪，跟踪侧差异放行

## 主张

换 tracker 库版本做 A/B 回归时，不能用同一份“全字段逐字节”基线去卡变体：跟踪库变了，航迹 ID、航迹数（tracks）这些下游输出本来就会变，它们是预期差异，不是回归。正确的做法是把 oracle 按被测组件裁剪——变体流水线显式放行跟踪侧字段（本会话 `track_ids` 基线 7、实际 3 仍退出 0），只对信号侧输出做严格对账；默认 pinned 流水线仍按原基线跑。

## 为什么

A/B 变体的目的通常是“只换被测组件，其他不变”。换跟踪库会改变跟踪器的关联/生命周期，航迹 ID 和 tracks 必然漂移；如果把这些字段也当硬失败，每次变体都会被预期差异判红，真正的信号侧回归反而被噪声淹没。把允许差异写成显式字段清单，才能让“变体通过”有可解释的含义。

## 证据（会话切片命令 ↔ 结果）

- 变体回放测试明确把跟踪侧差异标为放行：
  `[变体 · 跟踪侧不同（航迹 ID、tracks）应放行] 退出码 0`；
  `场景 a 跟踪侧有差异（变体，不拦截）：track_ids 基线 7 实际 3`。
- 默认 pinned 流水线仍按原基线跑通：
  `流水线 44（A 默认(pinned)）：success，126 秒`，作业 `check:locks`、`build:arm`、`test:qemu`、`package` 全绿。
- 同会话还构造了 `v1.0.12 → v1.0.10` 的变体包并跑完整流水线，说明变体不是只跑单测，而是端到端回放。

## 边界 / 反例

- 如果变体的目标就是“行为完全不变”（例如只改构建方式、不换算法/库），那就不该放行任何输出差异；此时应使用严格逐字节基线。
- 放行字段要显式列出来（`track_ids`、`tracks` 等），不要写成“忽略所有跟踪字段”或“忽略所有差异”；否则真回归会被一起放掉。
- 默认 pinned 版本必须保留严格基线；变体的宽松 oracle 不能替代主回归。
- 这条只适用于“被测组件之外的预期下游差异”；如果信号侧也变了，仍然要失败。

---
id: ccm-tentative-velocity-not-confirmed
type: lesson
status: validated
scope: project:afm761-dev
domain: radar-pairing
tags: [ccm, pairing, velocity-unwrap, tentative, confirmation-vote]
triggers:
  - "审查/修改 CCM A/B 帧配对或速度展开代码，B 帧只配到一次展开假设"
  - "A 帧没有确认票，B 点标为 Tentative 却仍保存展开速度/确认票（失败信号）"
  - "高速救回路径要把候选速度写入点云输出或确认状态"
  - "下游把 Tentative 点的速度当已确认值使用（失败信号：只配过一次的速度被发布）"
  - "给配对链路加候选/确认两态，决定未确认速度该不该落盘"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23798-098a-7040-bfb4-b826c42c3afd
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [spectra-state-off-conflates-not-computed-with-not-selected, dual-reverse-step-benefit-not-cfar-count]
---
# 未确认的展开速度不得写入确认票或发布状态

## 主张

A/B 帧配对里，B 帧“唯一配对”只说明当前候选集里只有一个展开解，**不等于**该速度已被确认。A 帧没有确认票时，B 点应保持 `Tentative` 且不发布；本次展开速度与确认票也不能写入可被下游当作已确认状态读取的位置。

## 为什么

唯一配对 + 无确认票的高速展开假设（会话示例约 +80 m/s）可能是错配。若 B 点一边标 `Tentative`、一边仍保存本次展开速度和位 0 确认票，下游就可能只读到“已保存的速度/确认票”而忽略 `Tentative`，把只配过一次的假设当确认速度发布。候选状态与确认状态必须在落盘/发布路径上分开，不能只靠一个容易被绕过的标记。

## 证据（切片原文）

末条 assistant 的 P1 结论（只读静态审查，未跑测试；切片在该行截断）：

> 1. **P1｜高速救回会把只配过一次、尚未确认的速度发布出去。高置信。** A 帧启动只缓存；B 帧唯一配对得到约 +80 m/s 的展开假设，但因 A 帧没有确认票，B 点标为 `Tentative`、默认不输出。B 仍保存本次展开速度和位 0 确认票（`dss/ccm_pair.c:2

切片里没有对应的命令/测试输出，故 `verified_by: human`。引用前需对照当前 `dss/ccm_pair.c` 的完整写入路径与下游读取点复核行号和变量名。

## 边界 / 反例

- 本条只针对“未确认的展开速度被写入确认票/发布状态”，不主张所有唯一配对都不可信，也不主张所有 `Tentative` 点都必须丢弃。
- 约 +80 m/s 是该会话的示例值，不是协议常量；换场景/换波形后数值不适用。
- 若下游确实只读 `Tentative` 标记、且速度/确认票字段在发布前被严格清空，则本条不成立——判据是实际发布路径，不是字段名。
- 与 `spectra-state-off-conflates-not-computed-with-not-selected` 同族：那条是状态字段把“未计算/未选”合并，本条是候选点仍携带确认态数据；两者都要求状态与数据在落盘前一致。

## 证据链接

- 会话切片：`session:01a23798-098a-7040-bfb4-b826c42c3afd`，末条 assistant 的 P1 原文。

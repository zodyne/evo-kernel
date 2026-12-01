---
id: wtr10-tracking-first-v2-residual-long-mislock
type: fact
status: validated
scope: project:wtr10
domain: radar-signal
tags: [wtr10, 跟踪优先, 错锁, 强起伏, 评测, 负结果]
triggers:
  - 'WTR10 跟踪优先判决（track.py v2）是否已满足「真实目标信噪比短时变化不跳到其他候选」'
  - '重起伏（lognormal / rician 强起伏）场景下长时错锁率，或准备引用 96.61% 这个数'
  - '想再给 track.py 的错锁问题加一条修复，先查已试过的两条修复'
  - '验收文档/汇报里要写「抗跳变已达成」之前'
  - '要区分 WTR10 目标是「跟踪问题」还是「候选身份判决问题」时'
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0583ac7d-2eaf-440c-8fcf-8b83151b568a
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [two-state-candidate-decision-not-tracking, wtr10-confirmation-frames-n-calibration]
---

# WTR10 跟踪优先判决 v2 仍未满足抗跳变需求：重起伏下 96.61% 长时错锁

## 主张

跟踪优先判决 v2（按目标信噪比历史稳定候选 + R1/R2 挑战者规则，替代每帧 argmax）**没有完全满足** WTR10 的需求口径「真实目标信噪比短时变化时不跳到其他候选」：
重起伏条件下仍有 **96.61% 长时错锁**；已试过的两条修复尝试**均劣于原版**，尚无无回归解法。引用该算法时不要写成“已解决”。

## 证据（本会话命令 ↔ 结果）

- 文档已知限制清单（`sed -n 1566,1580p wtr10_target_selection_algorithm_v2.tex`）逐字含：
  `\item \textbf{P2 是否有可行修复}：现有两条尝试均劣于原版；重起伏下 96.61\% 长时错锁         尚无无回归解法。`
- 末条 assistant 结论逐字为：「按你的需求严格衡量，**'真实目标信噪比短时变化不跳到其他候选'这一条算法没有完全做到。**」
- 该结论承接的三方消融评测（argmax / 旧文档 §L4 / track）由 `run_track_eval.py --seeds 20 --out out` 全量跑出（实测约 8 分钟，`477.03s user … 7:59.73 total`），结果落在 `out/track_eval.json` / `track_traces.json`；随后交付 `wtr10_target_tracking_principle.pdf`（26 页，xelatex 两遍 rc=0、无警告）。
- 对照背景：同仓早前条目 `two-state-candidate-decision-not-tracking` 已证「硬 argmax + 下游平滑救不回身份误选」；本条是跟踪优先路线的实测残余。

## 边界 / 反例

- 96.61% 的评测是仿真口径（按实测 214 帧骨架平铺 + 合成起伏噪声），**不是外场复核**；换数据分布/设备要重标。
- “两条修复尝试均劣于原版” 是文档结论；切片里没有留下这两条尝试各自的对照数字，复现前不要引用具体差值。
- 该数是错误锁定率（长时错锁），不是切换次数；与 `wtr10-confirmation-frames-n-calibration`（N 对切换次数的标定）不是同一指标，别混用。
- `wtr10_target_tracking_principle.tex/pdf` 是原理说明，不是修复补丁；落地位置（固件侧 vs 上位机侧）在文档里仍是待定。

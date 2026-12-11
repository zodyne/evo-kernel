---
id: hardware-premise-must-be-labeled-by-source
type: bullet
status: validated
scope: global
domain: review-methodology
tags: [方案评审, 前提来源, 推断 vs 实测, 波形设计]
triggers:
  - "方案里的关键约束来自模型/子代理推断，而不是手册或实测"
  - "围绕一个「器件上限」做了多段接力设计，还没板测验证"
  - "评估波形方案时只在局部场景里优化一个算法"
  - "要写方案评审的输入清单（哪些前提待验证）"
created: 2026-10-31
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-31-02-49-54-983-3f0v
last_verified: 2026-10-31
superseded_by: null
schema_version: 1
related: []
---

# 波形方案的每个硬件前提都要标来源（实测/手册/推断）：把子代理的推断当成器件事实，会被一次板测推翻整条接力设计

方案设计里把子代理读固件得出的推断（单 profile 步进最多 ~450 MHz）当成器件事实，围绕它做了 4 段接力和接力相位估计；后来板测（单 profile 3 MHz×767≈2.3 GHz 出流）直接推翻。教训：波形方案的每个硬件前提都要标来源（实测/手册/推断），推断类前提先列为待验证项，并在动手前去嵌入式仓库的调试分支和阶段报告里查有没有新实测；另外评估要对准用户的整机目标（量程、检测距离、帧结构、单帧处理），不能只在局部场景里优化一个算法。

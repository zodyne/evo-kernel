---
id: oracle-mismatch-contradiction-vs-underdetermined
type: lesson
status: validated
scope: global
domain: verification
tags: [oracle, reverse-engineering, mismatch, ambiguity, 对拍, 定点, 方法论]
triggers:
  - "反解定点常量/舍入语义时对拍出几十个 mismatch，准备直接判模型错"
  - "同一输入在真值里有多个输出（缺少上下文无法定值），mismatch 数一直降不到 0"
  - "想用『失配数=0』作为收敛判据，但样本本身欠定"
  - "候选常量有多组解（如同一个数可写成几十种有符号 2 的幂组合），不知道选哪个"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235ea-e83d-73b6-b1a4-4169b02460d8
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, dual-impl-cross-check-tolerance-grid-anchored]
---

# 反解定点语义时，先把 mismatch 分成「矛盾」与「欠定」两类：同一输入出现两个真值才算错

## 主张

对拍/反解出现不一致时，不要直接数「mismatch 条数」当错误数。先把样本按输入分组：**同一输入对应两个不同真值 = 矛盾（模型错）**；样本之间不矛盾、只是该样本无法唯一确定输出 = **欠定（ambiguous）**，应剔除出失配统计。本项目 128 个样本里 22 个"失配"，分组后 `contradictions: []`，按无歧义样本重算就是 `0 mismatches`；如果不做这个区分，会为了 22 个欠定样本去改一个本来正确的模型。

## 为什么

反解场景（CORDIC 常量、条件 twiddle、移位量）里，很多样本只能约束候选集合的一部分：同一个模型可以同时解释多个不同输出，因为缺了分支条件。把它们算成失配，会逼你往错误方向调参；而"矛盾"是硬判据——同一输入两个输出，任何确定性模型都过不了，必须改模型。两者混在一个计数里，收敛信号就被噪声淹没。

## 证据（切片命令 ↔ 结果，逐字）

- 表面失配：`python3 reference/probes/fft_reverse_pi4.py | head -8` → `conditional component samples: 128; mismatches: 22 case=1 block=1 j=1 input=226128 implied=159880 model=159879 ...`（22/128 不匹配）。
- 分组查矛盾后：同一条探针再按输入聚合 → `unique inputs: 43 contradictions: [] nonzero: 42`——**22 个失配产生 0 个矛盾**，说明它们只是欠定样本。
- 换 π/8 再做一次同样结论：`cos unique 59 contradictions 0 bad [] mismatch 15 sin unique 59 contradictions 0 bad [] mismatch 15`。
- 剔除歧义样本后的收敛判据：`conditional π/8 twiddles: 126 unambiguous, 2 ambiguous; 0 mismatches among unambiguous samples`；另一轮 `unique 52 contradictions [] near matches 145 [...]` 也是先看矛盾为空再谈近似匹配。
- 候选多解是常态而非异常：枚举有符号 2 的幂表示时 → `representations 49 term counts Counter({6: 17, 7: 17, 5: 7, 8: 7, 9: 1}) [...]`，同一常量 49 种写法都满足约束，靠单个样本"挑最规整的"必然猜错。

## 边界 / 反例

- 矛盾为空 **不等于** 模型对：只说明模型还没被证伪；要等更多样本把候选集合收敛到唯一，或补探针制造可区分样本。
- 判"欠定"需要知道该样本缺哪个自由度；切片里只给了聚合后的 `contradictions: []`，没有逐样本的分支条件，复用到别处时先确认为什么同一输入会有多输出（量化/分支/上下文），而不是把真·bug 归成歧义。
- 剔除歧义样本会缩小结论覆盖面：`0 mismatches among unambiguous samples` 不能外推到被剔除的那 2 个样本；报告里要写清剔除了多少。

---
id: dual-reverse-step-benefit-not-cfar-count
type: fact
status: validated
scope: project:algommw
domain: radar-signal-processing
tags: [dual-reverse-step, ccm, cfar, occlusion, acceptance, dual-v2]
triggers:
  - "评估 dual reverse step / 反向步进对 CFAR 检出数的贡献"
  - "想用 CFAR 候选点变多来论证反向步进或双帧复用的收益（失败信号）"
  - "复核 dual-v2 静止数据上 A/B 两路的 CFAR 候选数与 confirmed_unfold_paired"
  - "解释反向步进为什么能补回目标：是遮挡时另一帧重访，还是检测灵敏度变高"
  - "给反向步进写验收报告，需要 0.86% / 79.3% / 48318 这组锚点"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f54-cb92-757e-98d6-c8885355c007
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [ccm-ab-joint-b-frame-not-detection-channel, ccm-tentative-velocity-not-confirmed]
---

# 反向步进的收益不是「CFAR 检出更多点」：dual-v2 上 A/B 候选数只差 0.86%

## 主张

在 `../ccm/data/Dual/dual-v2` 上复核反向步进（dual reverse step）时，两路配置 A/B 的 CFAR 候选数只差 **0.86%**（A 路累计 `cfar = 48318`，其中 `cfar_near_zero = 45897`、`confirmed_unfold_paired = 0`），并且 B 路的运动 rescue 中 **79.3%** 被判为 far rescue（脚本原文标注 `suspect`）。同一会话的结论是：**反向步进的优势在「遮挡时更容易从另一帧补回目标」，不在「让 CFAR 检出更多点」**。用 CFAR 候选数增长当验收指标，会把这条链路判成「没用」。

## 为什么

反向步进改的是「用哪一帧的数据去补」，不是单帧 CFAR 的判决门限或灵敏度——机制上它不改变同一帧上的候选生成，只改变跨帧重访/救回的机会，所以两路候选数几乎相同（0.86%）而收益出现在 rescue 环节（推断，非切片直接测量）。这也解释了为什么 `confirmed_unfold_paired = 0` 与「S1 静止 700 帧通过」可以同时成立：通过的是「没有把链路跑坏」，不是「检出数变多」。

## 证据（切片命令 ↔ 结果）

- `PYTHONPATH=python python3 build/dualrev-v2-review/revstatic.py ../ccm/data/Dual/dual-v2 > build/dualrev-v2-review/s1.json` → `rev {"A":{"carried_static":1809,"cfar":48318,"cfar_near_zero":45897,"confirmed_unfold_paired":0,"direct_static_input":41…`
- 受控合成场景 S2：`PYTHONPATH=python python3 build/dualrev-v2-review/s2.py > …/s2.json` → `rev A out A/B ['8/8', '8/8'] DOA A/B [0, 8] recover/overlap/add/missing A/B [[8, 8, 8, 8], [0, 0, 0, 0]] rev B out A/B [ …`
- 80 m/s 口径 S3：`PYTHONPATH=python:python/tests/py:build/dualrev-v2-review python3 - <<'PY' … from testdual import synthetic …` → `afmccmdualrev -80.0 [(0, 69.1231, None), (1, 60.9678, None), (2, 69.1404, 0.0169), (3, 60.9478, 0.0184), (4, 69.1655, 0.…`
- 收尾自评行（脚本/README 输出）：`A/B CFAR discrepancy 0.86%; suspect far rescues 79.3% of B moving rescues`
- 回归未破：`python3 -m pytest -q python/tests/py/testdual.py python/tests/py/testpair.py python/tests/py/testpairr19.py -k 'not cp_identity_and_dual_rewind and not …'` → `61 passed, 5 deselected, 3 xfailed in 12…`
- 末条 assistant：`按 80 m/s 口径复核，未修改算法、配置或测试 … 反向步进的优势是遮挡时更容易从另一帧补回目标，不是让 CFAR 检出更多点`，并记 `S1 静止场景 dual-v2 全部 700 帧通过`。

## 边界 / 反例

- A/B 两路配置的**完整定义**（名称、参数、脚本）只存在于 `build/dualrev-v2-review/`（未入仓，`s1/s2/s3` 是会话临时产物）；切片对长命令和输出都做了截断，`48318 / 0.86% / 79.3%` 只能按字面引用，**不能照抄重跑**。
- `79.3%` 是脚本自己打的 `suspect` 结论，会话里没有独立复核，不能当已验证的机制结论。
- S2/S3 是 `testdual.synthetic` 的受控合成场景，外推到外场数据无依据；末条 assistant 也写明「还不能算设计方案全部验收」。
- 反例方向：本条不主张「反向步进没有收益」。收益在 rescue/遮挡补点上，需用 rescue 类指标验收，而不是 CFAR 候选数。

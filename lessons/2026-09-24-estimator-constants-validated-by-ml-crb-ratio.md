---
id: estimator-constants-validated-by-ml-crb-ratio
type: lesson
status: candidate
scope: global
domain: radar-signal
tags: [crb, 最大似然, 抛物线插值, 测距精度, 估计器验证]
triggers:
  - "想用 CRB 核对雷达测距/峰值估计器的解析常数或公式"
  - "低 SNR 下 ML 实测 σ 比 CRB 大几百倍，判断是公式错还是门限效应（失败信号）"
  - "抛物线插值 σ 偏小，准备据此断言数值实现有错（失败信号）"
  - "要为估计器精度是否达到理论极限定判据"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:65149f3f-70e5-4a69-9be8-b0cfb5892785
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
---

# 核对估计器解析常数用高 SNR 段 ML/CRB 比值；抛物线插值 σ 不能拿来对 CRB

## 主张

核对测距/峰值估计器的解析常数时，看**高 SNR 段** ML 实测 σ 与 CRB 的比值：
本次在 SNR≥50 时吻合到 5% 以内，即判定解析常数正确；低 SNR 区该比值可达数百
（snr实测 25.0 时 419.93），属门限/野值效应，不能据此判公式错。
抛物线插值的 σ 偏小是近网格有偏估计所致，只用于前向仿真链的峰细化，**不可用来核对 CRB**。

## 证据（本会话命令 ↔ 结果）

- `python3 run_synth.py 2>&1 | sed -n '30,100p'` → `读法: ML 列与 CRB 列在 SNR>=50 时吻合到 5% 以内 -> 解析常数正确`
- `python3 run_synth.py 2>&1 | sed -n '36,105p'` → `注: 抛物线列偏小是**有偏估计**所致（近网格时抛物线近似退化），它只用于前向仿真链的峰细化，不可用来核对 CRB。`
- 数值表：`SNR_code 20 / snr实测 25.0 / CRB[mm] 5.962 / ML实测σ[mm] 2503.575 / 比值 419.93`。

## 边界 / 反例

- 「5% 判据」来自本合成链路与当前波形/窗/估计器；换链路要重取高 SNR 区间。
- 低 SNR 比值大只说明已进入门限区，不代表常数错；反过来，高 SNR 吻合也不能替代外场实测。

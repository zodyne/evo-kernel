---
id: approximation-change-gate-per-case-improved-worse
type: lesson
status: validated
scope: global
domain: fixed-point
tags: [fixed-point, approximation, 对拍, regression-gate, fft, 均值陷阱]
triggers:
  - "给定点 / 近似内核换写法或调参（迭代次数、量化常数、近似表），要在若干候选里选一个落地"
  - "候选改动让平均误差或最大值降了，但担心有 case 退化（失败信号：只看均值就接受）"
  - "定点链改动前后要给出『确实更好』的证据，而不是单点抽样或只看一条曲线"
  - "对拍输出里出现 improved / worse 计数，要判断 worse 是几例、能不能接受"
  - "exact 命中数涨了，但另有 case 从逐位相等变成差一点（失败信号：这种退化在均值里看不见）"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5f8d-73b6-b1a4-417a4a9dcfe5
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [fft-butterfly-split-shift-per-stage, shift-round-combo-matrix-locate-rounding, regression-test-red-on-unfixed-code, matlab-pcode-equivalence-via-mat-probe-roundtrip]
---

# 近似内核换写法用「逐 case improved / worse 计数」当闸门：worse 必须为 0，均值不算判据

## 主张

定点/近似内核换实现或调参数时，判据不是平均误差、也不是最大值，而是**同一批固定夹具上的逐 case `improved / worse` 计数**：`worse` 必须为 0 才接受。本次一个候选在 48 个 case 上 `improved 14 / worse 34`（没落地），最终落地的是 `improved,worse 18 0 worse []` 那一版，落地后 `realr` 从 `253.16 / 23.895` 降到 `91.0 / 15.806`。

## 为什么

定点链的退化形态是「某个分支翻转 / 某格掉 1 LSB」，在均值上被多数好转的 case 稀释：本例 14 个变好、34 个变坏，总均值仍可能看起来在降。按 case 计数则把「有多少本来对的现在错了」直接摊开，并且 `worse first` 会把退化例逐个打印出来（第一个退化例是 `0.0 → 0.08838834764831846`，即从完全相等退成近似），这类退化正是"均值陷阱"里最容易漏掉的那一类。

## 证据（切片命令 ↔ 结果，逐字）

- 被否的候选（48 例）：
  `count 48 improved 14 worse 34 worse first [(np.float64(0.0), np.float64(0.08838834764831846), np.float64(0.0), np.float6...`（切片按 120 字符截断）
- 落地的候选（同一闸门、同一夹具）：
  `improved,worse 18 0 worse []`
- 落地后的效果（同一批真值）：
  `realr 253.16 23.895 -> 91.0 15.806 realv 774.46 7.078 -> 516.19 6.201 case0 79.12 15.049 -> 26.93 6.239 case1 97.8 21.37...`
- 同一夹具也用来横比参数，而不是逐个单点试：
  `old realr 91.0 15.806 realv 516.19 6.201 imp 32 [55.36244214 6.86501831] imp 64 [70.68238819 8.84694163] imp 128 [84.9...`
  （三档候选各自的 max/mean 同屏可见；注意"迭代更多"并不自动更好，`imp 128` 比 `old 91.0` 还差。）
- 落地的改动确实进了源码与测试：该轮之后 `python3 -m pytest -q tests/test_fft.py` → `9 passed`，继续改到 `10 passed` / `15 passed`。

## 边界 / 反例

- 这条只管「选不选这个改动」，不告诉你参数该取多少；`worse 0` 也可能只是对已捕获夹具过拟合，仍需全量真值与别的判据（形状、逐位、分支覆盖）兜底。
- 48 例只代表本轮已捕获的配置；换配置/换输入量级要重跑同一闸门，不能引用旧计数。
- `worse first` 里元组的列含义不在切片里（只看到 `0.0 → 0.08838834764831846` 这种成对值），读它时要先确认每列是误差还是命中数，别把"误差变大"读成"通过数变多"。
- 切片只保留了计数，没有保留「34-worse 那版被回退」的决策文字；"被否"是从后续落地版本与最终指标（253.16 → 91.0）反推的。

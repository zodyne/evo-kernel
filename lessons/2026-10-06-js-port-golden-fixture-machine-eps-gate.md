---
id: js-port-golden-fixture-machine-eps-gate
type: lesson
status: candidate
scope: global
domain: verification
tags: [cross-language, port, golden-fixture, machine-epsilon, javascript, numeric-parity]
triggers:
  - "把 Python/numpy 参考实现搬到 JS/浏览器（互动课件、playground、演示件），要证明两者算的是同一套数"
  - "跨语言移植只对了曲线/截图看着一致，没有逐字段数值对账（失败信号）"
  - "参考实现与移植件语言不同，逐字节比对不可能，需要裁定容差锚在哪"
  - "导出黄金夹具（model/streams/expected JSON）给移植件做回归，不确定判据怎么立"
  - "交互件里跑出的 ε/γ₀ 与仓内实现不一致，用户在页面上看到的是错的算法"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6b104b36-8783-4b7e-92b1-13730010d689
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port, dual-impl-cross-check-tolerance-grid-anchored]
---

# 跨语言移植数值引擎：导出黄金夹具，把判据锚在机器精度（本会话 1e-14）

## 主张

把 Python/numpy 参考实现搬到另一个运行时（本会话是 JS/浏览器互动课件）时，先在参考侧导出黄金夹具——模型参数、输入流、期望输出各一份 JSON——移植件跑同一夹具，逐字段断言最大相对误差落在机器精度量级（本会话 `1e-14`）。跨 numpy/JS 逐字节一致不可达，退而求其次的"图形形状一样"则抓不住系统性数值错误；夹具 + 机器精度容差是这两者之间可机器判定的硬闸门。

## 为什么

移植件与参考实现语言不同，浮点求值顺序/库实现差异必然使最低位不同，所以不能沿用同运行时的逐字节闸门；但差异量级必须被压到浮点表示本身的误差（~1e-15）才算"同一套数"。夹具把参考实现的中间量（模型、输入流）也固定下来，使失败可以定位到具体字段（ε、γ₀、闭式解各量），而不是只看到"结果不一样"。互动课件尤其需要这条：页面上的引擎就是教给学习者的算法，算错了整份材料都是错的。

## 证据（切片命令 ↔ 结果）

- `export_pg.py` → `model.json 10105 streams.json 1668090 expected.json 1388…`：从参考侧导出模型 + 输入流 + 期望输出三份夹具（附场景列表 `[(3, 0.00049), (1, 0.00126), (8, 0.00326), (0, 0.02265)]`）。
- `export_cf.py` 导出闭式解夹具 → `{ u: 4.26690238697347e-9, v: 8.595224532115253e-9, p1: 1.4416879579037811e-8, flat: 1.2212453270876722e-15 … }`。
- `test_cf.js` 对拍 → `max |Δε|/ε = 7.01e-15  max |Δγ₀| = 1.67e-16  max |Δlo| = 2.22e-15  ALL PASS  CF PASS`；另一处逐量差值 `{ u: 1.4432899320127035e-15, v: 3.4416913763379853e-15, p1: 4.413136522884997e-15, flat: 1.2212453270876722e-15 … }`。
- `node -e "const E=require('./engine.js'),m=E.makeModel(require('./model.json')); …"`：playground 引擎直接加载同一份 `model.json` 复核方向读数。
- `lab/test_engine.js`、`lab/closedform.js` 与 `engine.js` 一并留在 lab 目录，作为可重跑的回归件。

## 边界 / 反例

- 若移植件**有意**改数值路径（近似 tanh、查表、并行归约顺序），容差要按该近似的误差预算放宽，"1e-14 全过"就不再是正确判据。
- 夹具由参考实现生成，参考本身的共因错误不会被这条闸门抓到（需要一个假设层独立的第二实现，见 `dual-impl-cross-check-tolerance-grid-anchored`）。
- 与 `bytes-exact-oracle-gate-for-pipeline-port` 的分工：那条适用于同运行时、可逐字节的管线移植；本条适用于跨语言、只能到机器精度的移植。
- 本会话的 `1e-14` 是 float64 逐点标量链的经验阈值；float32/查表链路应重新估。

## 失败信号（未来命中即该想起本条）

- 跨语言移植 PR 的验证只有"截图/曲线形状对"或"跑起来没报错"。
- 对拍脚本发现超差却只 print 警告、不非零退出（夹具白做）。
- 夹具是手工挑的几条理想样例，没覆盖低 SNR/饱和/边界场景。

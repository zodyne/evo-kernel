---
id: numpy-int-dtype-wraps-with-runtime-warning-only
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [numpy, dtype, int16, overflow, runtime-warning, porting]
triggers:
  - "移植的 DSP/雷达函数直接按输入数组 dtype 做算术，输入是 int16 定点数据"
  - "对拍时 stderr 只有一行 RuntimeWarning: overflow encountered in scalar subtract，stdout 结果照常打印"
  - "同一函数喂 int16 与 float64 得到不同结果，想定位是不是 dtype 引起的"
  - "准备宣布移植实现『跑通了』，但只测过 float64 输入"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5e35-73b6-b1a4-41748dc4fceb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip]
---

# 移植实现按输入 dtype 直接算时，int16 输入会回绕且只留一行 RuntimeWarning（stdout 看起来正常）

## 主张

移植过来的数值函数若保持输入 dtype 参与运算，喂 `int16` 数组会在中间标量减法处溢出回绕，进程不抛异常、stdout 照常打印结果，**唯一痕迹是 stderr 上一行 `RuntimeWarning: overflow encountered in scalar subtract`**；同形状 `float64` 输入没有这行。对拍/验收时先用 `int16` 与 `float64` 各跑一遍同一探针，再决定这个函数在定点输入上算不算等价。

## 为什么

`RuntimeWarning` 不是异常，批处理里 stdout/stderr 常被分开收集（或只看 stdout 的"结果正常"），这行告警极易被漏掉；而它恰好说明那次标量减法已经溢出，结果不可信。同一份代码在 float64 上完全正常，所以只用浮点输入测试的验收会给出假绿。

## 证据（切片命令 ↔ 结果）

- 浮点侧基线：`python3 -c "import numpy as np;from maw_adk_py.anti import anti_interference;x=np.zeros((64,1,1),dtype=np.int16)..."` → `int16 0 double 0.0`（两种 dtype 的零输入都正常返回）。
- 换成非零取值后同一条探针（同样 import、同样 `(64,1,1)` 形状、`dtype=np.int16`）→ 输出只有 `/Users/zodyne/Dev/maw/maw_adk_python/maw_adk_py/anti.py:144: RuntimeWarning: overflow encountered in scalar subtract`，没有异常、没有非零退出码。
- 同一会话后续所有对拍都在 float/复数数据上进行并全部 `err 0`，说明这条告警不会被正常路径暴露出来。

## 边界 / 反例

- 告警出现 ≠ 一定错：先确认溢出点是否落在不影响输出的分支（本例是 `anti.py:144` 的标量减法，须逐处核对）。
- 反过来，`int16` 输入没告警也不等于对：numpy 只在溢出时警告，值域内的整数截断/取整差异依旧静默。
- 本条不主张「MATLAB 整数会饱和」，只主张「numpy 这条路径溢出了，而 stdout 看不出来」；要与 MATLAB 语义对齐需另做真值对拍。

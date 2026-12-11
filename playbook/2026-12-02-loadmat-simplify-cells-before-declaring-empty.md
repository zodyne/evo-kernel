---
id: loadmat-simplify-cells-before-declaring-empty
type: lesson
status: validated
scope: global
domain: matlab-python-interop
tags: [scipy, loadmat, simplify_cells, matlab, cell, struct, 误判]
triggers:
  - "用 scipy.io.loadmat 读 MATLAB 脚本导出的 cell/struct 结果，逐项打印全是 `[]`"
  - "准备据此判定『MATLAB 侧没算出结果 / 导出是空的』（失败信号：同一个 .mat 换个参数就有数据）"
  - "MATLAB 脚本里用 outputs{k} = ... 收集每例输出，Python 侧要取回来逐例比对"
  - "移植 MATLAB 链路做对拍，手上只有 .mat 真值文件，读出来结构对不上"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5e35-73b6-b1a4-41748dc4fceb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip]
---

# `loadmat` 读 MATLAB cell/struct 要加 `simplify_cells=True`，否则逐项打印全是 `[]`，会被误判成「MATLAB 没算出结果」

## 主张

用 `scipy.io.loadmat` 读 MATLAB 脚本里用 cell/struct（如 `outputs{k} = ...`）收集的结果时，不加 `simplify_cells=True`，取到的 `outputs` 是嵌套 object 数组，逐项打印得到一堆 `[]`——看起来像「这些 case 全空、MATLAB 没算出来」。同一个 `.mat` 加上 `simplify_cells=True` 重读，立刻打印出真实的复数/索引值。**在断言「导出为空」之前，先换这个参数重读一次。**

## 为什么

`loadmat` 默认把 MATLAB 的 struct/cell 解成嵌套的 `numpy.object_`/0-d 数组，元素不是「直接可打印的数值」；`print()` 出来就是 `[]`，而文件里其实有数。这类误判代价高：本次若按默认读法的输出下结论，会把已经跑通的 MATLAB 探针判成失败，回头去改本来就对的 Python 侧。

## 证据（切片命令 ↔ 结果）

- 默认读法：`cd /Users/zodyne/Dev/maw/maw_adk_python && python3 -c "from scipy.io import loadmat; ... loadmat('/tmp/anti_agent_cases.mat') ..."` → 形状 `(64, 24, 4)`，但逐例输出 `case 1 1 [] 2 [] 3 [] 4 [] 5 [] 6 [] 7 [] 8 [] case 2 1 [] 2 [] ...`（每个 j 都是空）。
- 同一文件加参数：`python3 -c "from scipy.io import loadmat; import numpy as np; d=loadmat('/tmp/anti_agent_cases.mat',simplify_cells=True);x=d['x'];o=d['outputs']; ..."` → `method 1 j 9 x [1000.+500.j 1000.+500.j 10.+0.j 10.+0.j] out [0.+0.j 0.+0.j 0.+0.j 0.+0.j] idx [1 2 3 4]`，随后 `j 10 x ...` 继续有值。
- 后续对拍都建立在 `simplify_cells=True` 读出的这些值上（如 `1 0 2 46 3 106 ...` 的逐 case 误差计数）。

## 边界 / 反例

- 只有 struct / cell 受影响；纯数值数组（本例 `x` 是 `(64,24,4)`）默认读法就能读。
- `simplify_cells=True` 会把 struct 变成 dict、cell 变成 ndarray，取值写法要跟着改（`d['outputs'][k]['field']` 之类），不能两种读法混用同一套索引代码。
- 本条只主张「默认读法打印成空 ≠ 文件里没数据」，不主张 `simplify_cells` 能解决所有 .mat 结构问题（如 `-v7.3` 需要 h5py）。

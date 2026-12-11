---
id: matlab-oracle-error-pivot-to-saved-capture
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [matlab, oracle, fixture, loadmat, bit-exact, verification, matlab-error]
triggers:
  - "MATLAB 参考侧跑一批 case，报 Unable to perform assignment because the left and right sides have a different number of elements"
  - "核验脚本每个 case 只打印 MATLAB error; no saved packed array，想据此判定移植实现算错（失败信号）"
  - "对拍要一批形状不同的 block（如 (4,1,4)/(8,2,8)/(12,3,4) 混排），MATLAB 侧一次性 sweep 就崩"
  - "仓库里已经有 capture/replay .mat 存着 packed block 与 BlockHeadBitWidth 等字段，但仍在反复重跑 MATLAB 取真值"
  - "移植的编码器对不上，先怀疑算法语义，而 oracle 侧本轮根本没产出"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23c3b-a19f-73b6-b1a4-418fb083d764
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, loadmat-simplify-cells-before-declaring-empty, bytes-exact-oracle-gate-for-pipeline-port]
---

# oracle 侧报 MATLAB error / 没落盘 packed array 时，换用仓库里已存的 capture .mat 当基准，别在 MATLAB 侧调参重跑

## 主张

当 MATLAB 参考侧（oracle）在被测函数内部报
`Unable to perform assignment because the left and right sides have a different number of elements`，
且后续逐 case 核验只输出 `MATLAB error; no saved packed array` 时，**这批 case 根本没有产出 oracle**，
不能拿它当"移植实现不一致"的证据。此时不要继续在 MATLAB 侧调参重跑，把基准换成仓库里**已经存在**的
capture / replay `.mat`：它们里面已存好 packed block 与 `BlockHeadBitWidth` / `DataInputBitWidth` /
`DataOutputBitWidth` / `GroupDataBitWidth` / `GroupHeadBitWidth` 等位宽字段，用 `loadmat` 读回来
按 block 计数 diff 即可。判据从"MATLAB 这次跑没跑成"变成"与已存 block 差几个"，才谈得上收敛。

## 为什么

这条链路的真值来源本来就是**已落盘的 .mat**，不是"每次现场再跑一遍 MATLAB"。把 oracle 的失败当成
实现错误会白改一轮：`MATLAB error; no saved packed array` 说明失败发生在**保存之前**，两边的输入输出
根本没进同一坐标系。把基准切到已存 capture 之后，差异从"有/无真值"退化成可数的整数（本次
`{'records': 8, 'full prototype block diffs': 6, ...}`），下一轮改动才有靶子。

## 证据（切片命令 ↔ 结果）

- sweep 崩在 assignments 维度上：
  `$ PYTHONDONTWRITEBYTECODE=1 python3 -B /tmp/maw_bfp_r0_sweep.py`
  → `compression_goal2_capture.mat 1 ERROR Unable to perform assignment because the left and right sides have a different n…`
- 逐 case 核验显示 oracle 没产出：
  `$ PYTHONDONTWRITEBYTECODE=1 python3 -B /tmp/maw_bfp_r0_verify.py`
  → `compression_goal2_capture.mat 1 MATLAB error; no saved packed array 2 MATLAB error; no saved packed array 3 (0,0) hea…`
  （case 3 起才有头部数据 → 报错不是全局的，是逐 case 的）
- 换成已存 .mat 取真值（同会话后续全部走这条路）：
  `$ PYTHONPATH=/tmp PYTHONDONTWRITEBYTECODE=1 python3 -B -c 'from maw_bfp_r0_verify import *; z=loadmat(CAPTURE,simplify_cells=True)["compression_goal2_tr…'`
  → `8 32 122 [-255. -255. 255. 1279. 255. 767. 255. 1279.] […]`
- replay `.mat` 里确实带着位宽字段：
  `$ PYTHONPATH=/tmp … loadmat(REPLAY, simplify_cells=True); print(z["keys"])`
  → `['BlockHeadBitWidth' 'DataInputBitWidth' 'DataOutputBitWidth' 'GroupDataBitWidth' 'GroupHeadBitWidth']`
- 切基准后差异变成可数：
  `$ PYTHONDONTWRITEBYTECODE=1 python3 -B /tmp/maw_bfp_enc_verify.py`
  → `compression_goal2_capture.mat {'records': 8, 'full prototype block diffs': 6, 'prototype hdr diffs': 0, 'prototype mant…`
  （注意：这是**非零**的差异计数；本条只主张"基准切过去后差异可计数"，不主张当时已收敛）

## 边界 / 未验证

- 切片里 assignment 报错只给了 `case 1` 的首行，看不出左右两边各是多少元素；"异构 block 形状
  （`(4, 1, 4)` / `(8, 2, 8)` / `(12, 3, 4)` 混排在同一个 sweep 里）导致赋值维度不匹配"只是**未验证的猜测**，
  真因可能是 case 内部分支的尺寸假设。要坐实需打印出错行的 `size(lhs)` / `size(rhs)`。
- 已存 capture `.mat` 只覆盖它采过的输入；用它当基准得到的结论范围 = 这些 capture 的覆盖范围，
  不能外推成"整个 packer 与 MATLAB 等价"。
- 切片末条 assistant 自述最终 `46/46 saved blocks` 逐字节相同，该计数**未在任何切片命令输出中出现**，
  本条不引用它作证据。
- 若仓库里**没有**预先落盘的 capture，本条不适用：那种情况下只能修 oracle 的 sweep（逐 case 跑、
  或让 `.m` 显式 `savemat` 每个 case 的中间量），不能凭空造基准。

## 失败信号（未来命中即该想起本条）

- 核验表里一半 case 是 `MATLAB error` / `no saved packed array`，却把它统计进"不一致率"。
- 为了拿到真值反复重跑 MATLAB，而仓库 `reference/` 下已经躺着同名 capture `.mat`。

---
id: reference-output-mat-single-zero-degenerate
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [matlab, scipy, loadmat, golden, 对拍, fixture, dbf]
triggers:
  - "拿 reference/ 目录下的『输出』.mat 当真值，准备直接和移植实现逐元素比对"
  - "loadmat 读出的参考输出是 [[0]] 这样的单元素 uint8，或整片全 0（失败信号：真值没有信息量）"
  - "参考输入 .mat 有 (64, 64, 12) 的复数数据，参考输出却只有一个数，怀疑两者不是同一对"
  - "移植 DBF / 波束形成时想用厂商随包的 08_dbf.mat 判定等价"
  - "对拍失配数为 0 却不敢信，因为真值形状和实现输出对不上"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23679-86c1-73b6-b1a4-417ff8b7eb19
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, mat-file-header-provenance-check, loadmat-simplify-cells-before-declaring-empty, oracle-diff-must-assert-shape-not-just-maxdiff]
---

# `reference/` 里的输出 `.mat` 可能只是一个 `0`：先打印形状/dtype 再决定它能不能当 golden

## 主张

把某个 `.mat` 当对拍真值（golden）之前，先跑一行 `loadmat` 打印**变量名 + 形状 + dtype + 值域**。本例
`reference/3t4r/08_dbf.mat` 的 `dbfsum` 是 `[[0]] uint8`（1×1、唯一元素是 0），而配套输入
`reference/3t4r/07_vfft.mat` 的 `vfft_data` 是 `complex128 (64, 64, 12)` —— 这两个文件
**不构成可用的「输入/输出」对**：拿 `[[0]]` 当真值，任何 N 通道 × N 波束的实现都不可能和它对上形状，
"比对通过"与"比对全错"都不说明任何事。要真值只能自己写 `.m` 探针重跑一遍。

## 为什么

`reference/` 目录名 + 文件名（`08_dbf.mat`）会让人默认它是「第 8 步的产物」，但文件里只留了一个 0，
说明它更可能是占位/未跑完/只存了标量汇总的产物。如果不去打印值就开工对拍
，最常见的两种错误结论是：① 形状硬校验直接抛异常，被当成"实现写错了"去改本来正确的代码；
② 按广播/`ravel()` 比完报"0 处不一致"就宣布等价（广播掩盖形状差的机制见 related 的 shape 断言条目）。

## 怎么做

1. 每个候选 golden 先 `print(d['<var>'], d['<var>'].dtype, d['<var>'].shape)`；值为 0 / 全等 / 单元素
   时直接判"不可当 oracle"。
2. 同一目录里的**输入**件可以继续用（本例 `07_vfft.mat` 的 12 帧 64×64 复数就是有效输入），
   把"输入可信"与"输出可信"分开判。
3. 输出侧真值改由 `.m` 探针生成，并把该轮的 `.m` 与 `.mat` 一起固化（见 related 的探针往返闭环）。

## 证据（切片命令 ↔ 结果）

- `$ python3 -c 'from scipy.io import loadmat; d=loadmat("/Users/zodyne/Dev/maw/maw_adk_python/reference/3t4r/08_dbf.mat"); print(d["dbfsum"],d["dbfsum"].dtype)'`
  → `[[0]] uint8`
- `$ python3 -c 'from scipy.io import loadmat; x=loadmat("/Users/zodyne/Dev/maw/maw_adk_python/reference/3t4r/07_vfft.mat")["vfft_data"]; print(x.dtype,x.shape)'`
  → `complex128 (64, 64, 12)`
- 同一目录的配置件是可读的（`loadmat(.../00_config.mat)` 打印出 `dict_keys([... 'pre_propcess_cfg', 'rfft_cfg', 'power_cfg', 'compress_cfg', 'vfft...])`），
  说明"读不读得出内容"不是问题，问题只是这一个输出变量本身没有信息量。
- 此后全部真值改由远端 MATLAB 探针产生（`dbf_agent_probe.m` / `dbf_agent_cases.mat` / `dbf_agent_jpl.mat` /
  `dbf_agent_edges.mat` / `dbf_agent_wide.mat` / `dbf_agent_dynamic.mat` 等），Python 侧才有可比的数组。

## 边界

- 本条只取证 `08_dbf.mat` 里的 `dbfsum` 这一个变量退化；不主张该文件整体损坏，也不主张厂商件一定有占位——
  判据只是"先看形状+值域"，看到了再决定。
- `dbfsum` 是 `uint8`，同一处理链上别的量（如 `vfft_data` 的 `complex128`）并非如此；dtype 不能按文件名推。
- 输出件形状对、值全 0 也可能是真结果（如空场景），这时要结合输入是否有能量判断，不能只凭"全 0"否掉。

---
id: parity-small-known-case-before-full-size
type: lesson
status: validated
scope: global
domain: verification
tags: [parity, matlab, python-port, benchmark, ordering, harness-validation]
triggers:
  - "要给一条 MATLAB→Python 迁移链路做全尺寸基准对拍（如全通道全帧 7T16R）"
  - "远端 MATLAB 一次跑要 400s+、机器只有 16GB 内存，想先把对拍脚本本身验对"
  - "全尺寸对拍出现不一致，分不清是算法语义差异还是采集/拷贝/脚本的 bug（失败信号）"
  - "手上有一个带厂商随包参考结果的小尺寸案例（如 3T4R），但赶时间想直接上全量"
  - "新写的 compare/对拍脚本还没在任何已知答案上跑过一次"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2395b-e825-73b6-b1a4-41857b4e4c06
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [cfar-vectorization-exact-equality-gate, parity-run-must-use-baseline-profile, matlab-pcode-equivalence-via-mat-probe-roundtrip, replay-parity-check-model-constants-and-warmup-first]
---
# 上全尺寸基准前，先用小尺寸 + 随包参考把对拍脚本跑到 0 误差

## 主张

跑全尺寸迁移基准之前，先用**小尺寸且带厂商随包参考结果**的案例把新对拍脚本走通一遍，
要求硬判据（本例 `equal True` / `max 0.0`，复数结果 187/187 精确相等）；
只有链路本身被判成 0 误差之后，全尺寸跑出来的不一致才能归因到算法语义或环境差异，
否则你无法区分"算法没迁对"和"我的采集/比对脚本写错了"。

## 为什么

全尺寸一次 400s+、还要占满远端内存，返工代价高；而脚本 bug、路径错、变量名/形状错这类失败
在小尺寸案例上会立刻以非 0 误差或直接报错的形式暴露，成本几乎为零。
本例顺序正是：小尺寸 3T 对拍 0 误差 → 全尺寸 7T16R 跑通（412.14 s）→ 逐阶段差分不一致 ⇒ 结论收敛到"Python 与 MATLAB 不完全一致"，而不是"脚本不行"。

## 证据（切片命令 ↔ 结果）

1. 小尺寸案例的硬判据：
   `scp <win-host>:C:/…/maw_7t16r_pi_20261202_run1/out3/detect_mref.mat /tmp/maw_7t16r_3t_detect.mat && python3 -c '…'`
   → `(11, 17) (11, 17) equal True max 0.0`（与随包参考逐元素完全相等）。
2. 全尺寸运行（远端 Windows MATLAB）：
   `/usr/bin/time -p ssh … "C:\Program Files\MATLAB\R2022b\bin\matlab.exe" -batch "addpath(…); …"`
   → 输出里只有 MATLAB 的 `[Warning: Name is nonexistent or not a directory: …cvx…builtins]` 类启动告警；
   末条 assistant 记录该次运行 **412.14 秒**（Python 侧 47.19 秒）。
3. 全尺寸差分结论：`python3 -m maw_adk_py compare-run reference/7t16r /tmp/maw_7t16r_python_run1.mat > …`
   → `✗ compare exit=1`，末条 assistant 明确写「Python 与 MATLAB 不完全一致，不能称为全链等价验证通过」。
4. 末条 assistant 原文：「新脚本先以两参数运行 3T4R：最终复数结果与 ADK 随包参考 **187/187 精确相等**，最大误差 0」
   —— 这句是自述（非命令输出），与证据 1 的 `max 0.0` 相互印证；`187/187` 这个计数未经切片命令直接复现。

## 边界

- 小案例 0 误差**不能**外推成全尺寸等价，本例正是反例（3T 精确相等、7T16R 不一致）；小案例只证明"链路/脚本可用"。
- 判据要挑"全量逐元素相等"这种硬判据，别用聚合统计量；小样本上通过也不代表边界分支被覆盖（见 `cfar-vectorization-exact-equality-gate`）。
- 对拍前还要确认两边吃的是同一份 profile/输入（`parity-run-must-use-baseline-profile`），否则小案例的绿灯也会被配置差异污染。

## 证据链接

- 会话切片：`session:01a2395b-e825-73b6-b1a4-41857b4e4c06`，命令块 5（小尺寸比对）、7/8（全尺寸运行）、13–15（差分与产物固化）、末条 assistant。

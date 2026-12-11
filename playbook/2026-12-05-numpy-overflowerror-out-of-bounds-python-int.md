---
id: numpy-overflowerror-out-of-bounds-python-int
type: lesson
status: validated
scope: global
domain: python-numpy
tags: [numpy, overflow, dtype, int32, uint8, matlab, 定点]
triggers:
  - "对从 .mat 读回的整数数组做减偏移 / 加常数 / 放大，脚本直接抛 OverflowError"
  - "报错文案是 `Python integer -5 out of bounds` 或 `Python integer 8192 out of bounds`（失败信号）"
  - "照 MATLAB 习惯在 uint8/int32 数组上直接算 ±偏移，以为 numpy 会回绕"
  - "同一段定点复刻代码在 numpy 1.x 能跑、升级后报 OverflowError"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235ea-e83d-73b6-b1a4-4169b02460d8
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [numpy-int-dtype-wraps-with-runtime-warning-only, loadmat-simplify-cells-before-declaring-empty, matlab-fixed-fft-int64-accumulator]
---

# 窄整型数组遇到越界 Python 整数会抛 OverflowError，不是回绕——先显式转 dtype 再算

## 主张

当手上的数组是窄整型（`.mat` 里的 `uint8` / `int32` 字段），又拿一个超出该 dtype 范围的 Python 整数去参与运算（如 `x - 5`、`y + 8192`、`z * 8192`），numpy 会**直接抛** `OverflowError: Python integer <n> out of bounds for <dtype>`，而不是像 C/MATLAB 那样静默回绕。这不是算法错，是 dtype/标量提升问题；把数组显式 `astype(np.int64)`（或把常量包成同 dtype）后再算即可。同一段探针在改完之后跑通。

## 为什么

定点复刻代码里到处是"减偏移、加零点、乘增益"，而 MATLAB 的整数运算默认饱和/回绕语义，移植者容易假设 numpy 也一样。实际遇到报错时，第一反应常是"公式写错了"，但报错位置和数值都对不上——真正原因是 Python int 与 numpy 标量的结合规则（NumPy 2 的 NEP 50 提升）拒绝越界常量。认识到这点能省掉一整轮算法排查；也能解释为什么"同样的代码换台机器/换个 numpy 就不报错"。

## 证据（切片命令 ↔ 结果，逐字）

- 子带循环里减偏移：`python3 - <<'PY' ... s=loadmat('/tmp/nci_agent_sfmcw.mat',simplify_cells=True) ...` → `✗ subband 1 Traceback (most recent call last):   File "<stdin>", line 10, in <module> OverflowError: Python integer -5 out`（错误首行在切片里被截断，dtype 名不可见）。
- 常数放大/取整：`python3 - <<'PY' ... from maw_adk_py.fft import _round_away ... for g in ['3t4r','7t16r']` → `✗ Traceback (most recent call last):   File "<stdin>", line 8, in <module> OverflowError: Python integer 8192 out of bound`（同样截断在 dtype 名处）。
- 两处都不是进程崩溃或数值错，而是探针在构造阶段就中止；把该步改成显式 dtype 转换后，同型探针继续输出结果（`subband 1 0 [34] 1 [35] 2 [36] ...`；`3t4r [(np.float64(0.0), np.int64(0), 12, 13, '_round_away'), ...]`）。

## 边界 / 反例

- 切片只保留错误首行，`for uint8` / `for int32` 的后缀被截断；本条不声称是哪一个 dtype，只声称"越界 Python int → OverflowError"这一行为。
- 与已入库的 `numpy-int-dtype-wraps-with-runtime-warning-only` 互补而非矛盾：那条是 `int16` 标量减法**静默回绕**只留 RuntimeWarning（numpy 旧行为/不同路径），本条是**硬报错**。两者共同结论是：定点移植不要依赖 numpy 的整数溢出语义，先显式定宽再算。
- 显式转 int64 只是让脚本能跑；MATLAB 那边到底是饱和还是回绕仍需单独对拍（见 related 的 int64 累加条目），别把"不报错了"当成语义已对齐。

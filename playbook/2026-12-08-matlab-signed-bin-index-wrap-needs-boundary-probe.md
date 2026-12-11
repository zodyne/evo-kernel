---
id: matlab-signed-bin-index-wrap-needs-boundary-probe
type: lesson
status: validated
scope: global
domain: matlab-python-migration
tags: [matlab, doa, bin-index, signed, wraparound, synthetic-probe, golden]
triggers:
  - "MATLAB DOA/角度输出里有一列 bin 索引超出 [-N/2, N/2)，例如 FFT 长度 512 时出现 486"
  - "把 MATLAB 导出的角度/俯仰 bin 当无符号索引用，steering vector 取出来和参考差一大截（失败信号：比值 0.23、最近邻跑到 511）"
  - "同一 angle bin 在参考里有时是 -26 有时是 486，要判定这是编码还是 bug"
  - "想用真实样例的几个角度点反推 MATLAB 的 bin 编码"
  - "要给角度 bin 编码定型，需要写覆盖 [-N/2, N/2-1] 回绕边界的合成探针"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5f39-73b6-b1a4-417922d0d96f
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [algommw-doppler-bin-unsigned-fold-single-source, suc221-elevation-display-sign-convention, dual-impl-cross-check-tolerance-grid-anchored]
---

# MATLAB 导出的角度 bin 是有符号的：486 与 -26 是同一个 bin，定型只能靠扫回绕边界的合成探针

## 主张

MATLAB DOA 输出里的角度（俯仰）bin 列是**有符号**编码：负 bin 以 ≥ N/2 的值出现，同一个 bin 既可能打印成 `-26`，也可能打印成 `486`（486 = -26 + 512）。把它当无符号索引去取 steering vector **不会报错**，只会静默取错——本例按 485 取 `ev`，与参考的比值掉到 `0.231`、最近邻落到 `511`。所以这套编码不能靠真实样例反推（真实数据只落在半边），必须写**覆盖 [-N/2, N/2-1] 回绕边界**的合成探针让 MATLAB 自己把整圈映射吐出来，再在 Python 侧按 `n >= N/2 → n - N` 解码。

## 为什么

索引错位是静默失效：shape 对、不抛异常、下游角度看起来"就是个角度"，只有和参考逐值比才暴露；而真实样例（本次俯仰最负只到 -26）落在半个区间内，无论如何扫不到回绕分支，用它反推编码只能得到"这不是个合法 bin"或"索引越界"的错结论。合成探针把边界（-256 / -255 … 255）逐格钉死之后，回绕口径才是可复现、可进回归的。

## 证据（切片命令 ↔ 结果）

- 错位时的症状（按无符号/错位索引取 steering vector）：`$ … from maw_adk_py.doa import _doppler,_eleva…`
  → `e 485 ref (6733539+11062561j) ev e (-9326793.65001246+9324606.949471842j) closest 511 err 2730357.79390162 ref/ev (0.231…`
- 覆盖回绕边界的合成探针（从 `-256` 起逐格，每例都 `err []`）：`$ … scp -q tests/doa_goal_bins.m <win-host>: && ssh … 'ma…`
  → `angles -256 err [] indices [   1.+0.j -255.+0.j    5.+0.j    0.+0.j] -255 err [] indices [   1.+0.j -254.+0.j    5.+0.j …`
- 真实样例解码成负 bin 后逐列相等：`$ … p=s.loadmat("tests/doa_goal_fixed3_out.mat",simpli…`
  → `0 0 out (17,) [   1.+0.j -156.+0.j] err [] …`；另一次 → `0 real shapes (1, 23) (1, 23) az (46+0j) (46+0j) ev (-26+0j) (-26+0j) order [  7.+0.j 219.+0.j] [  7.+0.j 219.+0.j]`
- 同一行里 -26 出现在俯仰列：→ `0 real error [] shape (23,) main [  1.  +0.j  92.  +0.j 152.96+0.j  27.41+0.j   5.  +0.j   1.  +0.j   46.  +0.j -26.  +0…`
- 会话末条 assistant 自述（不计入 `verified_by`）：`俯仰索引采用有符号 bin 加一的表示：12 个覆盖 -256 至 255 边界的合成探针与 MATLAB 一致。真实样例中的 486 已修正为 -26。`

## 边界 / 反例

- 切片里没有把 486 折成 -26 的那行实现。`+1` 偏移（会话自述里的"有符号 bin 加一"）未在任何命令输出中被单独验证（`indices` 首列恒为 1，但与偏移的关系未证明）。能证的只有：负 bin 会以 ≥ N/2 的值出现、须按 `n - N` 回绕；`+1` 与本例的 512 要按该轴 FFT 长度从 config 再核。
- 只覆盖俯仰（el）列；方位列在切片里只出现正值（`az (46+0j)`、`az (-119+0j)`），是否同一编码未单独验。
- 边界探针只证明"MATLAB 与当时的 Python 实现逐例一致"，不证明端点语义齐全（0、N/2 端点、偏移方向都需另跑）。
- 12 例这个数字来自会话自述；切片里能直接看到的是 `-256` / `-255` 两例及其 `err []`。

---
id: maw-power-stage-reduction-semantics
type: fact
status: validated
scope: project:maw
domain: radar-dsp
tags: [maw, matlab-porting, power, indexing, int32]
triggers:
  - "移植/实现 maw_power_process 或同类功率统计阶段，要决定每个发射组取哪一条接收通道"
  - "功率真值形状是 (3,64) int32（3 发射组 × 64 距离门），实现输出的组数或距离维对不上（失败信号）"
  - "沿整个距离维取 max 得到比真值系统性偏大的结果，怀疑把多个接收通道一起算进去了（失败信号）"
  - "ridx_min / ridx_max 的边界 bin 差一，首尾距离门对不上（失败信号：按 1-based 闭区间解释）"
  - "空距离区间该返回 [] 还是 0，拿不准"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23679-8769-73b6-b1a4-4181081b8ee6
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [matlab-find-and-colon-are-column-major, matlab-pcode-equivalence-via-mat-probe-roundtrip, oracle-diff-must-assert-shape-not-just-maxdiff]
---

# maw_power_process 的归约口径：每个发射组只取第一个接收通道，在零基闭区间 `ridx_min..ridx_max` 沿距离维取 max，空区间返回 0

## 主张

`maw_power_process` 的功率统计不是「所有接收通道求和/取 max」，也不是「全距离维取 max」：

1. 按**发射组**分组，每组只取自己的**第一个接收通道**（不是所有 RX 的功率累加）；
2. 距离维使用 `ridx_min..ridx_max`，**零基、两端包含**；
3. 沿该区间取**最大值**；区间为空时返回 **0**（不是 `[]`，也不是跳过该组）。

输出维度与真值 `05_power.mat` 的 `power_cube` 一致：`(3, 64) int32`，即 3 个发射组 × 64 个距离门。

## 为什么

这三条中任何一条取错都会给出「看起来正常」但数值/形状不对的结果，且不会抛异常：

- 取所有 RX 的功率和 → 每组的数值不再对应「单通道功率」，但输出仍是每例 3 个值，形状检查发现不了（本例对拍过程中出现过 3 组值 `[38254 38171 38576]` 对参考 `[37720 37856 38059]` 的中间态与 `reference compare 190`）；
- 全距离维取 max → 把 `ridx` 区间外的补零段也算进来（`rfft_mref_tmp` 里确实存在 `0.0` 的距离门），边界 bin 全错；
- 把 `ridx_min/ridx_max` 按 MATLAB 习惯当 1-based → 首尾各偏一个 bin，只在区间端点处露馅；
- 空区间返回 `[]` → 下游按数组聚合时要么抛错，要么静默变 0 维，和「返回 0」的契约不一致。

## 证据（切片命令 ↔ 结果）

- 首条 user 给定真值：`05_power.mat` 的 `power_cube` 为 `(3x64, int32)`，即输出是「发射组 × 距离门」二维、不是逐 RX 一维。
- 单例对拍：`python3 -c "... reference/3t4r/04_rfft.mat rfft_mref_tmp ..."` → `0 0 [413904 404762 416618] [413904 404762 416618]`——每例恰好 3 个值（3 个发射组），参考与实现逐值相同。
- 通用探针正是按这组语义维度扫 case：`python3 -c "... power_agent_general.mat simplify_cells=True ..."` → `0 {'ridx_min': 1, 'ridx_max': 4, 'channel_num': 1, 'rx_num': 1, 'chirp_num': 1} => 101 err []`（每例带 ridx 区间、通道数、rx 数、chirp 数，`err` 为空）。
- 边界探针：`python3 -c "... power_agent_edges.mat simplify_cells=True ..."` → `1 out [[279110 117054 329759] [117618 261451 361859]] err []`、`... 3 uint8 (0, 0) - 4 uint8 (2, 3) 0 ...`——即边界/空区间 case 仍按二维数组导出，空结果与零值结果分开存。
- 语义结论本身来自末条 assistant 的探针总结原文：「每个发射组取其 **第一个接收通道**；距离索引为零基、两端包含，沿距离维取最大值。空距离区间返回零。」切片只保留了探针的输出片段、没有逐例期望值，故本条按 `human` 记，未升为 `command`。

## 边界 / 反例

- 本条只钉「选择 + 索引 + max + 空区间」这四条归约口径；同轮探针还扫了 `channel_num` / `rx_num` / `chirp_num` 的输入契约，但切片对末条 assistant 那句「输入可包含多余 chirp」是截断的（只到 `多余 chirp`），不把未展开的行为写进本条。
- 输出 dtype 是 `int32`；参考侧探针的中间量可能是 `double`（见 `power_agent_precision.mat` 的 `classes ['double' ...] ['single' ...]`），不能拿中间量 dtype 反推最终输出 dtype。
- 若某个发射组的第一个接收通道本身全零，取 max 后该组为 0 是合法结果，不是「没算」。

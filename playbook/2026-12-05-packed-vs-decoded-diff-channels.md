---
id: packed-vs-decoded-diff-channels
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [bfp, ege, bitstream, 对拍, diff, compression, pytest]
triggers:
  - "移植/复刻压缩-解压链路，对拍脚本只输出一个『不一致 case 数』或只比解压后的数值"
  - "packed 位流对不上但解压值一致（或反过来），要判断该改编码器还是解码器"
  - "改动后 mismatch 数下降了，但不知道降的是打包侧还是解压侧（失败信号：两条通道共用一个计数）"
  - "准备宣布压缩链路已等价，手上只有单侧全 0 或一个合并后的总差异数"
  - "MATLAB 对拍的 packed / decoded 两列数对不上，怀疑两个脚本统计口径不同"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5fe3-73b6-b1a4-417c934aa369
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [bfp-mantissa-quantize-signed-saturate, matlab-pcode-equivalence-via-mat-probe-roundtrip, matlab-oracle-error-pivot-to-saved-capture]
---

# 压缩链路对拍要同时报「packed 位流不一致数」与「decoded 数值不一致数」，收敛判据是两路都为 0

## 主张

复刻「打包 → 位流 → 解压」这条链路时，对拍输出**按 case 给两个独立计数**：
`packed`（与 MATLAB 打包出的位流不一致数）和 `decoded`（解压后复数值不一致数），
不要只报一个「不一致 case 数」或只比解压值。两路是独立的失败面：`packed` 非零指向位序/填充/头字段，
`decoded` 非零指向解码器与数值核心（量化、指数）。本次 `decoded` 一路已到 0（case 1–4）
而 `packed` 仍是 1–6，若只看「有没有差异」或只比解压值，会得到「已经等价」的错误结论。

## 为什么

同一个「对不上」在两侧的含义完全不同：打包侧错了，解压自己的位流仍可能自洽（编码器-解码器互逆但都不等于参考），
只比 decoded 就会漏；解码侧错了，packed 却可能逐字节相同。把两路分开报，改动的影响面才可归因：
本次连续几轮只动了打包路径，`packed` 从 `5/5/6/5`（case 1–4）降到 `2/3/1/3`，`decoded` 列不变，
说明改的是编码器而不是数值内核；反过来 `decoded` 单独到 0 才能说解码器已对齐。

## 证据（切片命令 ↔ 结果）

- 两路同时为 0 才被当作通过（夹具级汇总，格式为 `cases, packed mismatches, decoded mismatches`）：
  `$ cd /Users/zodyne/Dev/maw/maw_adk_python && PYTHONPATH=. python3 tests/compression_agent_diff_local.py && python3 -m pytest -q`
  → `compression_agent_blocks.mat cases, packed mismatches, decoded mismatches: 18 0 0`
  （同一条命令的 `✗` 来自末尾链上的全量 `pytest -q`，与这段统计无关）
- 逐 case 两列计数，且 MATLAB 侧失败的 case 单列而不计入：
  `$ PYTHONPATH=. python3 tests/compression_goal_diff.py`
  → `mode 0 reshape 0 1 packed 5 decoded 16 2 packed 5 decoded 16 3 packed 6 decoded 16 4 packed 5 decoded 16 5 matlab failed`
- 同一个脚本在改动后重跑，只有 packed 列下降：
  `$ PYTHONPATH=. python3 tests/compression_goal_diff.py`
  → `mode 0 reshape 0 1 packed 2 decoded 16 2 packed 3 decoded 16 3 packed 1 decoded 16 4 packed 3 decoded 16 5 matlab failed`
- 单独的解码通道能独立收敛到 0（同一时段 packed 仍非零）：
  `$ PYTHONPATH=. python3 tests/compression_goal_decode.py`
  → `1 decoded differences 0 2 decoded differences 0 3 decoded differences 0 4 decoded differences 0 5 ValueError invalid exp…`

## 边界 / 未验证

- `compression_goal_diff.py` 的 `decoded`（16）与 `compression_goal_decode.py` 的 `decoded`（0）**不是同一个口径**
  （一个可能是 Python 打包后再解码、一个可能是参考位流解码），切片不足以判定二者比较对象。
  本条只主张「两路分列、各自收敛」这个结构性事实，不用 `decoded 16` 推任何结论。
- 「`packed` 非零 ⇒ 位序/填充错」是定位方向，不是已证实的根因；本次真正修的是尾数饱和与块内推进顺序
  （见 related 的 bfp 条目），所以 `packed` 计数下降不能单独归因到某一行代码。
- 只适用于有可靠参考位流的场景；若参考侧本轮没产出（`matlab failed` / `MATLAB error; no saved packed array`），
  该 case 必须从两列统计里剔除，否则分母混入「无真值」case（见 related 的 oracle 条目）。
- 两列之外还应有一个「参考侧失败 case 数」，本次脚本已把 `matlab failed` 打在第五列，未做成单独字段。

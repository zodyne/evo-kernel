---
id: pairinfo-pass-must-report-missing-tlv23-frames
type: lesson
status: validated
scope: project:afm761
domain: signal-processing
tags: [pairinfo, tlv23, uart, truncation, acceptance, coverage, adc_replay]
triggers:
  - "板端回放的 pair_info 对账判 PASS / mismatch 0，准备写进验收结论"
  - "run 汇总里出现『无 TLV23 N』而 N 不是 0，却只报了 mismatch"
  - "读一份板端 manifest，看到 crc_bad / trunc 非零，想判断这批结果还能不能采信"
  - "要把 20 帧的板上结果与主机模型逐点对拍，先确认有几帧真正参与了比对"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [board-replay-completion-needs-manifest-and-nonzero-artifacts, count-only-acceptance-gates-miss-value-drift, firmware-identity-read-back-from-board-hello]
---

# `pairinfo_cmp` 的 PASS 不含截断帧：报结论必须同时写「无 TLV23 N 帧」

## 主张

板上 UART 传输截断（manifest 里 `crc_bad` 非零、`trunc` 列出帧号）的那些帧会**整帧没有 TLV23**，因此它们的逐点 `pair_info` 根本没有参与对账。于是会出现 `pair_info 不同 0 / mismatch 0 / PASS` 与 `无 TLV23 6`（或 8）同屏的事实。结论必须写成"`pairinfo` PASS，20 帧中 N 帧无 TLV23 未参与比对"，否则 PASS 会被下游读成 20/20 全帧逐点一致。

## 为什么

`pairinfo_cmp` 的语义是"有 TLV23 的那些点与主机模型逐点比"，它对缺失帧是跳过而非失败；`mismatch` 计数天然只统计"比过的"。这类"分母缩水但结论仍绿"的闸门最容易被当成全量通过——尤其当报告主判据只写一行 PASS 时。本会话两个 run 给出了干净的对照：截断 6 帧的 run 报 `无 TLV23 6`，截断 8 帧的 run 报 `无 TLV23 8`，两者 `pair_info 不同` 都是 0。同一批 `compare` 报告还自己声明了层级覆盖是 `L1: partial`、`L0/L2/L3/L4/L5: unavailable`，也就是说这张 PASS 的覆盖面本来就窄。

## 证据（切片命令 ↔ 结果，逐字）

- 板端 manifest：`ssh afm761-win "… r21-fast-m1-cap3 && python -X utf8 -c \"import json…"` → `frames 20 elapsed 1103.8 crc_bad 6 trunc [302, 303, 306, 309, 314, 316] host_crc 0`。
- 同一 run 取回后的汇总：`scp -r … && …` → `74M out/adc_replay/board-20261205/r21-001/r21-fast-m1-cap3 帧 20  无 TLV23 6  pair_info 不同 0  点 6656  类别 已确认/单帧/压住/待确认/沿用`。
- 第二个 run 同样对齐：manifest → `frames 20 elapsed 1099.6 crc_bad 8 trunc [301, 304, 306, 307, 310, 312, 314, 315] host_crc 0`；汇总 → `帧 20  无 TLV23 8  pair_info 不同 0  点 4655`。
- 对账汇总仍是绿：`for r in r21-reacq r21-fast-m1 …` → `r21-reacq  total 7664 mismatch 0 half_bin 3  r21-fast-m1  total 7055 mismatch 0 half_bin 1  r21-fast-m1-cap3 …`；收尾原话 `主判据 PASS：pairinfo_cmp 四次全 PASS`。
- 覆盖率另一条自述：`python3.14 -m adc_replay compare …` → `exit=0 first_unexplained_layer None layers {'L0': 'unavailable', 'L1': 'partial', 'L2': 'unavailable', 'L3': 'unavailabl…`。

## 边界 / 反例

- 截断帧不是"数据错"，而是"这段没比"：不能据此声称主机模型在那些帧上也一致。
- 反过来也成立：`mismatch 0` 只对"有 TLV23 的点"有效，点数（`total` / `点`）与帧数要一起报，单报 mismatch 无法判断分母。
- 若要提升覆盖率而不是只标注，得先治 UART 截断（`crc_bad` 归零、`trunc` 为空）；本会话里同一固件换 run 后仍出现 5/6/8 个截断帧，说明这是稳定的链路现象而非偶发。
- `half_bin` 非零（本例 3 / 1）是另一维的近似口径，不得与"帧缺失"合并成一个数。

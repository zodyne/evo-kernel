---
id: pcr-raw-probes-tlv-bin-empty-use-board-uart
type: lesson
status: validated
scope: project:afm761
domain: embedded-verification
tags: [adc-replay, pcr, tlv, raw-probes, board-uart, lossloc]
triggers:
  - "想拿 PCR 回放 run 目录下 raw_probes/*/tlv.bin 做 TLV 丢字节/截断分析（失败信号：每个 tlv.bin 都是 0 字节）"
  - "manifest 里 crc_bad / trunc 非零，要找 TLV 级证据，手上只有 raw_probes"
  - "raw_probes 每个子目录都有 tlv.bin，看起来像逐帧 TLV 已落盘"
  - "要跑 lossloc.py 定位 UART 截断位置，先确认喂的是 board_uart.bin 而不是 raw_probes"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [pairinfo-pass-must-report-missing-tlv23-frames, board-replay-completion-needs-manifest-and-nonzero-artifacts]
---

# PCR 回放的 `raw_probes/*/tlv.bin` 是 0 字节空壳：TLV 截断分析只能喂 `board_uart.bin`

## 主张

本次核查的 r21-reacq 这个 PCR 回放 run 里，`raw_probes/<probe>/tlv.bin` 目录结构齐全但**字节数全为 0**（20 个文件 min/med/max 都是 0）。要分析 `crc_bad` / `trunc` 的丢字节位置，输入必须是 run 根目录的 `board_uart.bin`；`lossloc.py` 的文档串写的就是「回放 `board_uart.bin` 里截断的 TLV 包」。

## 为什么

`raw_probes` 下有子目录、有 `tlv.bin` 文件名，只 `ls` 会以为有逐帧 TLV 可查；实际字节数为 0，任何基于它的解析都会得到"没有包 / 没有截断"的假结论。同一条 run 的真实链路数据在 `manifest.json` 与 `board_uart.bin` 里（manifest 有帧记录，board_uart.bin 是 UART 原始流），帧级对账和 TLV 级截断定位都从这两处取。

## 证据（切片命令 ↔ 结果，逐字）

- 空壳：`T=out/adc_replay/board-20261205/r21-001/r21-reacq && ls -l $T/raw_probes/*/tlv.bin | awk '{print $5, …}'` → `tlv sizes: min 0 med 0 max 0 (n=20) bytes`。
- 同一 run 的真实数据在别处：`ssh afm761-win "… r21-reacq && … import json;m=j…"` → `{'frames': [{'frame': 300, 'logical': 0, 'received': 768, 'triggered': 768, 'consumed': 768, 'armed': 2, 'adc_crc': 3641…`；run 目录清单也含 `board_uart.bin config.json host_uart.bin manifest.json raw_probes`。
- 截断定位工具读的是 board_uart：`ls out/adc_replay/hardware-handoff-r20/lossloc.py` → 存在；`python3.14 out/adc_replay/hardware-handoff-r20/lossloc.py out/adc_replay/board-20261205/r21-001/r21-f…` → 文档串 `"""回放 board_uart.bin 里截断的 TLV 包：用 P6 点云量化重建 TLV21，定位丢字节的位置。"""`。

## 边界 / 反例

- 本条只对本次 r21 PCR 回放（`pcr` 模式）成立；切片没有展示其他模式是否会把 TLV 写进 `raw_probes`，别外推。
- `tlv.bin` 为 0 **不代表** run 没数据：同批 run 的 `manifest.json` / `board_uart.bin` 都有内容，`pairinfo_cmp` 等帧级对账照常做。
- `lossloc.py` 本次在 `hardware-handoff-r20/`，不在 r21 handoff 里；用它时按 r20 那份取，别在 r21 目录里找。

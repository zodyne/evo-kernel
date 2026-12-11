---
id: host-model-tools-must-come-from-handoff-tar
type: lesson
status: validated
scope: project:afm761
domain: embedded-replay
tags: [adc_replay, host-model, handoff, pythonpath, bit-exact, tlv23]
triggers:
  - "板端 TLV23 逐点对账出现成百上千个 pair_info 不同，准备判定板端实现有 bug"
  - "跑 adc_replay 主机模型复核板端结果，PYTHONPATH 指向仓库工作树的 tools/"
  - "同一份 ADCR 换一轮复核就从「有差异」变「0 差异」，说不清是哪边变了"
  - "handoff 里同时有 host-rNN.tar 和仓库 tools/，不确定该用哪份跑主机模型"
  - "逐位对拍结论要写进验收报告，需要先证明主机侧跑的是同一版代码"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24dee-4d29-772d-bfcf-af92b41ffb46
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [handoff-host-hash-check-on-extracted-copy, pairinfo-pass-must-report-missing-tlv23-frames, adc-replay-compare-exit-zero-not-layer-coverage]
---

# 板端逐点对账的主机模型，必须用同一份 handoff tar 里解出来的 `tools/` 跑

## 主张

判"板端 pair_info 与主机模型是否逐点相同"时，主机侧的 `PYTHONPATH` 必须指向**本次交付的那份 `host-rNN.tar` 解出的 `tools/`**，不能指向仓库工作树的 `tools/`。r27 同一条命令、同一份板端产物，只改 `PYTHONPATH`：仓库 `tools` → `frame_000306.npz pair_info 不同 492`（另两帧 415、62）；换成 `/tmp/host-r27/tools` → `pair_info 不同 0`。

## 为什么

这一步是"板端实现 == 主机模型"的逐位对拍，模型侧代码本身就是被测对象的一半。工作树的 `tools/` 可以带未提交改动、也可以是上一轮留下的旧版本，于是差异会归因到板端——而板端其实没错。差异点数量级（492 点）看起来像真 bug，实际是拿两份不同的模型做对照。换成随包交付的 `tools` 后差异归零，说明唯一的变量就是模型侧代码版本。

## 证据（切片命令 ↔ 结果，逐字）

- 仓库 tools 跑对账：`T=out/adc_replay/board-20261208/r27-001 && H=out/adc_replay/hardware-handoff-r27 && export PYTHONPATH=tools && …` → `total 27406 mismatch 0 half_bin 8 tlv_crc_bad_count 19 frame_000306.npz pair_info 不同 492 415 62 frame_000307.npz pair_in…`（多帧均有差异）。
- 解交付包：`rm -rf /tmp/host-r27 && mkdir -p /tmp/host-r27 && tar -xf out/adc_replay/hardware-handoff-r27/host-r27.tar /tmp/host-r27 …` → `P0_OK_with_tar_tools 2c4fedac0d4d352c8606b31b7d5ec86b 898b0b57bd5e8d9b6c4e77386d1252b4`。
- 换 PYTHONPATH 重跑（旧结果先 `mv` 走）：`export PYTHONPATH=/tmp/host-r27/tools && python3.14 -m adc_replay…` → `帧 39  无 TLV23 19  pair_info 不同 0  点 9649  类别 已确认/单帧/压住/待确认/沿用 […]`。
- 同一批 run 的其余层不变：`first_unexplained_layer: None`、`cfar … match 39`、`total 27406 mismatch 0 half_bin 8 tlv_crc_bad_count 19`——差异只出现在"模型代码版本"这一个维度上。

## 边界 / 反例

- 本次**没有**逐文件 diff 两份 `tools/`，只验证了"换 PYTHONPATH 结论就翻"这一件事；具体差在哪个文件（提交/未提交改动/旧版本）未查。要写原因，得先跑 `diff -r` 或比哈希。
- 反过来也成立：报告里如果只写"pair_info 0 差异"，必须同时写清主机侧 `PYTHONPATH` 指向交付包的哪一份 `tools`，否则结论不可复现。
- 已解包的 `tools/` 要放在交付目录之外（本次是 `/tmp/host-r27`），别覆盖工作树，否则下一轮又会混淆。

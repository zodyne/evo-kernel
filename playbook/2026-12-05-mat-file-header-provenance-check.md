---
id: mat-file-header-provenance-check
type: lesson
status: validated
scope: global
domain: matlab-python-migration
tags: [matlab, mat-file, provenance, fixture, golden, scipy]
triggers:
  - "把 .mat 当 golden / 回归夹具前，要确认它到底由哪台机、什么时间生成"
  - "reference/ 目录里的 .mat 不确定是厂商原始件还是本轮远端 MATLAB 重新跑的产物"
  - "要确认 scp 回来的 .mat 真出自远端 MATLAB，而不是本地脚本另存的一份"
  - "需要在不糊屏的前提下看一眼 .mat 的文件头（base64 / 二进制文件取证）"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a236ab-5648-73b6-b1a4-4183ff6c4833
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, recorded-frame-fixture-with-external-golden, extraction-brief-provenance-baseline]
---

# .mat 当 oracle 前先读 128 字节头：`Platform:` 与 `Created on:` 才说明它从哪来、什么时候生成

## 主张

MATLAB 写的 `.mat` 开头是明文头，形如 `MATLAB 5.0 MAT-file, Platform: PCWIN64, Created on: <星期> <月> <日> <时:分:秒> <年>`。把某个 `.mat` 当 golden / 回归夹具之前，先取出这段头核对 `Platform` 与 `Created on`——**文件躺在 `reference/` 里并不等于它是厂商原始件**，它可能是某一轮远端 MATLAB 重新跑出来的产物，拿它当独立 oracle 会把「自己这轮的输出」当成「外部真值」。

取头不必 cat 二进制：`base64 < f.mat` 的输出解码回来就是这段 ASCII，适合在 agent 会话里看。

## 证据（切片命令 ↔ 结果）

- `base64 < /Users/zodyne/Dev/maw/maw_adk_python/reference/3t4r/00_config.mat` → `TUFUTEFCIDUuMCBNQVQtZmlsZSwgUGxhdGZvcm06IFBDV0lONjQsIENyZWF0ZWQgb246IFdlZCBEZWMgIDIgMTY6NTI6NTQgMjAyNiAgICAgICAgICAgICAg`（解码即 `MATLAB 5.0 MAT-file, Platform: PCWIN64, Created on: Wed Dec  2 16:52:54 2026`）。
- 该文件的头时间戳（12-02 16:52:54）与本次远端 MATLAB 临时目录名 `maw_adk_pi_20261202165010`（12-02 16:50:10）落在同一轮运行窗口内——也就是说这份「参考件」的产生时间与会话当时的远端跑数窗口重合，不能仅凭 `reference/3t4r/` 这个路径就认定它是外部独立真值。
- 同型确认远端产物来源：`mkdir -p …/tests/fixtures && scp … '<win-host>:C:/Users/lycan/AppData/Local/Temp/maw_adk_pi_20261202165010/…'` → 回传后 `whosmat` 列出 `cfar_cfg / compress_cfg / dbf_cfg / doa_cfg …`，说明夹具确实是远端 MATLAB 保存的 struct 包，可直接用于逐字段对账。
- 对照组：`du -h …/00_config.mat` 只有 `4.0K`，文件小到能整份 `base64` 输出；文件大小本身给不出来源信息，头里的 `Platform` / `Created on` 才能。

## 边界 / 反例

- 本条只证明「MATLAB 保存的 `.mat` 头里带 Platform 与 Created on」，**没有**在本次切片里验证 scipy `savemat` 写出的头长什么样；要区分「MATLAB 写」与「scipy 写」需另跑一次对照。
- 头时间戳是生成时刻，不是数据采集/版本时刻：同一天内多次重跑会刷新它，所以它是「是不是这一轮产物」的判据，不是「数据新旧」的判据。
- 若 `.mat` 是 v7.3（HDF5）格式，头不是这段 ASCII；本次切片里的文件都是 v5 头，v7.3 未验证。

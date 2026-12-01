---
id: freeze-eval-baseline-with-check-mode
type: lesson
status: candidate
scope: global
domain: reproducible-ml
tags: [baseline, freeze, regression, eval-loop, check-mode, keep-count]
triggers:
  - "重训/换模型前要给评估脚本加回归基线与 --check 模式"
  - "重构离线评估代码后，想证明旧网络的 KEEP 计数没变"
  - "换了网络文件/缓存后，判断指标变化是预期效果还是链路回归"
  - "评估结果只存在打印日志里，换机器/换时间无法复现对比"
  - "想用固化文件而不是『上次跑出来多少』来对账回归"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:538dee8c-37cc-4d6e-94ce-dd6716ed2e93
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
---

# 重训/重构前先固化评估基线，并给评估脚本一个 --check 回归模式

## 主张

在重训或改动离线评估链路之前，先把当前网络在各场景的判决结果固化落盘（评估指标 json + 逐帧 KEEP 掩码 npz），并让评估脚本提供 `--check` 子命令逐场景比对「本次 KEEP 计数 / 固化值」。这样之后无论重构特征提取、加缓存还是换模型，都能立刻区分「预期的模型变化」与「评估链路回归」。

## 为什么

- 只打印指标不落盘时，回归只能靠人记或翻日志，跨机器不可复现；固化文件把「上一版网络的行为」变成可执行判据。
- 重构（例如给特征提取加磁盘缓存）本身可能改变结果；先有冻结基线，重构后能证明旧网络的输出逐场景不变。
- 换新网络时，`--check` 在旧网络文件上应保持全一致；新网络的差异则进入对比报告（metrics/图）单独解释，两种变化不会混为一谈。

## 证据（会话切片中的命令 ↔ 结果）

- `python3 python/eval_retrain.py --freeze final` → `已固化：docs/retrain_real/results/baseline_final.json + baseline_final_keep.npz`（此前 `--freeze` 也生成过 `baseline.json + baseline_keep.npz`）。
- `python3 python/eval_retrain.py --check` → `[sim] data/cal/adaptive_mlp_sim.json 30m: 一致 · KEEP 6,342 / 固化 6,342；50m: 一致 · KEEP 11,898 / 固化 11,898；80m: 一致 · KEEP 4,725 / 固化 4,725；0914: 一致`。
- 同一工具另产出 `docs/retrain_real/results/compare.json` 与对比图，用于解释新网络的指标变化（召回/误留/不计放行），与 `--check` 的回归职责分离。

## 边界 / 反例

- 本例 `--check` 比的是逐场景 KEEP 计数（输出可见口径）；判断「每个点标签都没变」需要额外的 npz/掩码逐点比较，不能由计数一致推出。
- 固化文件必须随代码进版本管理（或至少可获取），否则换机器/换会话就无法做回归。
- 基线会随模型换代过期；换代时应把旧基线改名保留（如 `baseline_sim`），不要直接覆盖，否则失去对照。

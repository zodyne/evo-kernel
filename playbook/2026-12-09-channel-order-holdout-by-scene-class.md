---
id: channel-order-holdout-by-scene-class
type: lesson
status: validated
scope: global
domain: radar-calibration
tags: [channel-order, holdout, static-clutter, moving-targets, validation-split, permutation]
triggers:
  - "验证通道序/排列自标定的泛化能力，要挑一批留出数据"
  - "手上只有一段静止场景数据，想知道能不能拿它验收覆盖运动目标的解（失败信号：同批静态格既定标又验收）"
  - "想用跨帧或邻近距离 bin 当独立验证集，怀疑是假独立"
  - "交付包里要证明排列解在没参与定标的格子上也成立"
  - "静态杂波与运动目标并存的数据，train/test 该怎么切"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25516-54ca-74ae-b37a-c95c0d9187a3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [calibration-set-not-validation-set, selfcal-holdout-crossframe-is-fake-independence, known-angle-holdout-validates-doa-geometry]
---

# 通道序/排列类验收按「场景类别」切留出：静态杂波格只做定标，运动目标格只做验收（本切片 681 vs 333，16 个任务全解出）

## 主张

验证通道序/排列这类"解本身"是否正确时，留出集要按**场景类别**构造：用**静态杂波格定标（train）**、用**运动目标格验收（test）**，并显式声明 test 格从未进入定标。该切分下验收脚本自报 `train = static clutter (681)`、`test = moving cells (333)`、`never seen by calibration`，随后 `SOLVED T1..T8/R1..R8`——即排列解在完全没参与定标的格类上仍然成立，这才算泛化证据。

## 为什么

跨帧、邻近距离 bin 这类留出在静止场景里是假独立：同一批散射体、同一批距离旁瓣，测试格与定标格共享物理来源，通过率不携带"解可迁移"的信息。按场景类别切则天然不重叠——静态杂波格与运动目标格是两批不同的散射体，且运动目标正好是定标时看不到的那一维。用同一批格既定标又验收，只证明拟合能力。

## 证据（本会话命令 ↔ 结果）

- 数据规模先被钉死：`$ python3 - <<'PY' … x=np.load('results/cells.npy') … m=(x['r1']>.97)&(x['snr']>300)` → `total, frames, strong, static, moving, guards: 2592 66 1014 681 333 0`（static 681 / moving 333 与下文 train/test 数完全对应）。
- 验收跑法：`$ python3 -u - <<'PY'` … `# valid.py looks for cells.npy beside the script; select the packaged results directory without copying files` → `train = static clutter (681), test = moving cells (333), never seen by calibration SOLVED T1..T8/R1..R8 natural held-o…`
- 同会话另有对打分函数的三式对拍（24 条真实快拍，最大偏差 `1.1102230246251565e-16`），说明"全解出"不是打分实现自洽造成的假通过。

## 边界 / 反例

- 切片只保留到 `SOLVED T1..T8/R1..R8` 为止，**没有给出验收指标数值、阈值与失败样本**；"全解出"是脚本自报的汇总行，不等于每个任务都有可复核的分项记录。
- 该验收脚本（`valid.py`）按自身所在目录找 `cells.npy`，本次是用 `runpy` 在进程内把它指向打包的 `results/` 而不是复制数据文件；切片把这段 `os`/`sys` 操作截断，**不能照抄重跑**，只能引用汇总行。
- 若运动目标格与定标格来自同一批采集（同一次飞行、同一批杂波），类别标签不保证物理独立，此切分退化为假独立；应先核对两类格是否来自不同采集/不同场景。
- 本条不替代"换一批数据重拟合、看解是否一致"（自标定场景下的真判据），两者互补：类别留出证明可迁移，重拟合证明解唯一。

---
id: no-gt-trajectory-smooth-vs-accurate
type: lesson
status: validated
scope: project:afm761-dev
domain: verification
tags: [trajectory, odometry, ground-truth, proxy-metric, point-cloud-overlap, evaluation]
triggers:
  - "用无 GPS/无真值的实录评估轨迹或里程计改动，准备说『更准了』"
  - "用户说轨迹看起来抖/漂，要先分清是观感问题还是精度问题"
  - "手上只有一份 .bin 实录，想量化轨迹质量（失败信号：把『看着顺』当验收）"
  - "想拿点云重合度/条纹（streaks）这类代理指标当轨迹精度的证据"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a24024-0f16-765d-b149-b2eb8aaf2026
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: []
---

# 没有真值的实录上，"轨迹更平滑"与"轨迹更准"必须拆成两个命题

## 主张

只有实录（无 GPS/RTK 真值）时，对轨迹/里程计改动的评估要把两个命题拆开：**平滑**（被估计量自身的抖动、跳变）与**准确**（与真实运动的偏差）。实录能提供的只有代理指标——点云重合度、失锁/断帧、异常跳变与"条纹"（`streaks`）计数——这些能证明"没有变坏/没有撕裂"，**不能**证明精度提升。没有真值时，精度结论只能来自带已知轨迹的合成数据。

## 为什么

平滑是可以从单条轨迹内部算出来的量（差分、曲率、跳变计数），精度必须有外部参照。把两者混在一个"看起来好多了"的结论里，最容易发生的事是：为了让轨迹顺滑而加平滑/约束，误差反而增大，但因为没有真值，评审无法反驳。把命题拆开后，"平滑改善"有证据、"精度未验证"是显式缺口，后续补合成数据或标定路线才有落点。

## 证据（切片）

- 同一份实录上的代理指标：`$ PYTHONPATH=. python3 /tmp/afm761_fit_compare.py /Users/zodyne/Desktop/afm761_20261204_151605.bin 7400` ↳ `orig 6174 7401 [(0, 646), (1, 564), (2, 820), (3, 975), (4, 977), (5, 962), (6, 835), (7, 395)] streaks >= 5 48 max 178`
- 同一份实录的稳定性基线：`$ PYTHONPATH=. QT_QPA_PLATFORM=offscreen python3 /tmp/afm761_motion_probe.py <同上 .bin>` ↳ `stats 14301 LinkStats(state='opening', error='', received=14301, gaps=0, duplicates=0, resets=0, crc_bad=0, ...`（另一次带 `QT_QPA_PLATFORM=cocoa --gl` 复跑，stats 前缀一致）
- 末条 assistant 自述该验证口径：`先把"轨迹看起来更平滑"和"轨迹算得更准"分开验证……实录没有 GPS 真值，只能验证点云重合度、失锁和异常跳变。`

## 边界 / 反例

- 本条是**验证口径**的经验，不是"某个指标阈值好/坏"的结论：切片没有给出 streaks/重合度与真值误差的相关性标定，所以不能把 `streaks >= 5: 48, max 178` 当合格线。
- 有合成真值时另当别论：带已知轨迹的数据可以直接算位置/航向误差，此时"平滑"就不再是主证据。
- 代理指标会被参数影响（拟合窗口 7400、帧数 14301、trail 限制等），跨数据集比较前要先固定这些口径，否则"指标变好"可能只是口径变了。

---
id: recover-deleted-feature-from-git-history
type: lesson
status: validated
scope: global
domain: git
tags: [git-show, git-grep, restore-feature, redesign, afm761-viewer]
triggers:
  - "要给现有查看器/工具重新加回一个之前被砍掉的功能（世界坐标、里程计、建图）"
  - "git log 看到某笔提交把相关模块整个删了，想知道当时是怎么实现的"
  - "准备从头重写一个仓库里曾经存在过的模块（失败信号：没先查 git 历史）"
  - "在旧提交上 grep 调用点，输出被大 .bin/.mat 二进制污染"
  - "旧方案文档里同时存在『已改为另一条路线』的变更记录，不确定哪部分还能复用"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24024-0f16-765d-b149-b2eb8aaf2026
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [stale-pyc-preserves-pre-edit-co-names, archive-baseline-from-head-not-worktree]
---

# 重做一个被删掉的功能前，先从旧提交里把方案文档和实现捞出来

## 主张

当功能是被某笔提交整体删掉的（本例 `795a4a8` 删掉 viewer 的 RTK/世界坐标与雷达里程计相关模块），重新实现前先做两件事：`git show <commit>^:<path>` 把被删的**方案文档与模块**读出来（模块分工、接口语义都在 docstring 里），`git grep <pattern> <commit>^ -- . ':!*.bin' ':!*.mat'` 在旧树里定位调用点。历史里的方案/实现是"曾经跑过的工作版本"，比从零设计更快收敛，也让"这次为什么改路线"有对照。

## 为什么

删掉的功能往往只在提交里留下痕迹：当前树里 `rg` 一无所获（本会话首轮 `rg --files` / `rg -n '世界坐标|world coord'` 只找到零散命中，实现本身不在工作树里），但旧提交里模块、docstring、调用点都完整。跳过这一步的代价是重新设计一套与既有方案不兼容的接口，最后还得回头对齐。同时旧方案文档里的**变更记录**能避免把已被否决的路线整体复活。

## 证据（切片命令 ↔ 结果）

- `$ git show --format=fuller --stat 795a4a8 -- .; git grep -nE 'GNSS|RTK|world|合成建图|自车' 795a4a8^ -- README.md ...` ↳ `commit 795a4a8f... Author: zodyne ... AuthorDate: Thu Dec 3 14:20:19 2...`
- `$ git show 795a4a8^:viewer/RTK_WORLD_MAP_PLAN.md` ↳ `# 雷达 + UM982 RTK 车载建图：改动方案（方案 A，三维）  ## ★ 2026-11-20 变更：改为纯雷达推算，不接 RTK`
- `$ git show 795a4a8^:viewer/radar_odometry.py; git show 795a4a8^:viewer/heading_align.py` ↳ `"""Radar-only odometry: integrate the Doppler ego-motion fit into a 2D pose track, and correct the heading by scene alig...`
- `$ git show 795a4a8^:viewer/radar_ego_motion.py; git show 795a4a8^:viewer/world_map.py` ↳ `"""Radar ego-motion from Doppler, and calibration of the radar mounting against RTK. Per frame (no RTK needed): static ...`
- `$ git grep -nE 'estimate_ego_motion\(|_feed_world|_add_world|boresight|rear.axle|static_only|_world_flat' 795a4a8^ -- mmwave_pointcloud_viewer.py world_...` ↳ `795a4a8^:mmwave_pointcloud_viewer.py:1214: self._static_only_check = QtWidgets.QCheckBox("只累积静止点")`

## 边界 / 反例

- 捞回来的是**历史方案**，不等于当前需求：本例方案文档明确写着 `★ 2026-11-20 变更：改为纯雷达推算，不接 RTK`，即 RTK 那条支路已被否决。先读变更记录，再决定复用哪部分，别整体复活。
- 旧树 grep 必须带 pathspec 排除（`:!*.bin`、`:!*.mat`、`:!*.mp4`），否则命中被采集数据/视频淹没——本会话每次历史 grep 都带了这些排除项。
- 本条只覆盖"删除发生在 git 历史里"的情形；源码被就地改过、又没提交时，git 帮不上忙（见 related 的 `__pycache__` 还原路径）。
- 切片没有显示旧模块被逐行复用的结果，所以本条主张的是"先取回再判断复用范围"，不是"直接搬旧实现"。

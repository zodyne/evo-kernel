---
id: dup-cell-key-count-needs-frame-scope
type: lesson
status: candidate
scope: global
domain: measurement-methodology
tags: [duplicate-key, frame-boundary, groupby, point-cloud, counting-scope]
triggers:
  - "统计点云/检测帧里的重复单元键（(距离门,多普勒门)、(az,el) 之类），准备报一个重复率"
  - "把多帧数据拼成一张表后 drop_duplicates / groupby 数重复键（失败信号：忘了带帧号/文件列）"
  - "重复比例高得离谱，据此准备判数据源或索引有问题"
  - "同一个键在多帧里都出现，要区分『帧内冲突』与『跨帧同格』"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [dup-key-overwrite-severity-by-payload-identity, usframeidx-duplicate-drops-frames, pointcloud-backfill-needs-src-index]
---

# 数「重复格键」必须先按帧切：同一份数据 6 点 vs 6507 点

## 主张

`(rpos,vpos)` / `(az,el)` 这类单元坐标只在**同一帧内**才代表同一个点。把多帧拼成一张表后数重复键，会把每帧都会复现的同一格算成重复：必须先按 `(file, frame)`（或等价的记录边界）分组，再数组内重复。报重复率时口径要与数字一起出现。

## 为什么

单元坐标的自然取值空间很小（每帧都会重新占用同一批格子），跨帧重复是**常态而非异常**。跨帧合并口径数出来的「重复点」大部分是不同帧的无关点，据此判数据源有问题或据此定 severity 都会错。

## 证据（命令 ↔ 结果）

同一条 `dupstat.py` 对同一份 19567 点数据给出两套口径：

- 按帧分组（正确）：`十字测角 点 19567 | 帧内重复 (rpos,vpos) 点 6（3 组, 最大组 2）| ... | 重复点中 nmsonly 入云 6`
- 漏 `file` 列（跨帧全局去重）：`... 漏 file 列时误算 6507`

另一个脚本 `check_keys.py` 打的是场景级键表：`十字测角: 键 16009（重复键 2949 组 / 6507 点）| 整组进云键 16009 上不一致 0（其中重复键 0）` —— 6507 这个数与上面「误算」口径一致，说明它是跨帧口径的产物，不是帧内冲突数。

## 边界

「整组一致 / 整组不一致」这类检查（进云标记是否成组保持）**可以**用跨帧键做，因为它问的是同格多点的判决一致性，与帧边界无关；只有「重复率高不高」这类计数必须先切帧。

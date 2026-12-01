---
id: pointcloud-backfill-needs-src-index
type: lesson
status: candidate
scope: global
domain: point-cloud-datapath
tags: [point-cloud, in-cloud-mask, backfill, cell-key, duplicate-key, replay]
triggers:
  - "离线/回放工具要标出『哪些点进了最终点云』（in_cloud / kept 掩码），准备用 (距离门,多普勒门) 这类单元坐标回查输入下标"
  - "用格坐标反查时同帧有两个点落在同一单元（失败信号：重复键）"
  - "点数总数对得上，但逐行配对/回放核对发现 KEEP 判决与入云标记错位"
  - "要给点云生产函数加一个『每个输出点来自哪个输入点』的旁路下标数组"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [dup-key-overwrite-severity-by-payload-identity, usframeidx-duplicate-drops-frames, probe-label-reconcile-gate-before-breakdown]
---

# 点云「是否出云」的回填别用格坐标反查，让生产侧随点带输入下标

## 主张

把「输入点 → 有没有进最终点云」这类旁路标记回填到逐点结果时，不要用 `(rpos,vpos)` 这类**格坐标**当键去反查输入下标：同一帧内会有多个点落在同一格，反查会张冠李戴。正确做法是让点云生产者随点携带输入下标（本仓加了 `SP_getPointCloudSrcIdx()`），消费侧按行配对。

## 为什么

格坐标不是唯一键。本会话实测：十字测角场景 19567 个点里，帧内 `(rpos,vpos)` 重复的点有 6 个（3 组，最大组 2）；跨帧看则重复键 2949 组、覆盖 6507 点。只要有一组重复点的新旧判决不同（KEEP vs REJECT），`in_cloud` 就会标到同格的另一个点上，而点云总点数、KEEP 总数都不会露馅。

## 证据（命令 ↔ 结果）

- `dupstat.py` → `十字测角 点 19567 | 帧内重复 (rpos,vpos) 点 6（3 组, 最大组 2）| 漏 file 列时误算 6507 | 重复点中 nmsonly 入云 6`
- `check_keys.py` → `十字测角: 键 16009（重复键 2949 组 / 6507 点）| 整组进云键 16009 上不一致 0（其中重复键 0）| 未整组进云键 0 超上界 0`
- 生产侧改动：`2618103 feat(tcm893): 点云同步记录每点的输入下标,新增 SP_getPointCloudSrcIdx()`；消费侧 `0dad319 fix(pcf_offline): in_cloud 改用生产侧输入下标,不再按 (rpos,vpos) 反查`
- 改后核对 `check_srcidx.py` → `十字测角 adaptive A 点云不变 True | B 计数不符帧 0/1330 | C 逐行配对 True | D 点序一致 True in_cloud 变动 0(非重复键 0) 旧 1601→新 1601`
- 端到端 `check.py` → `十字测角: 1330 帧 19567 点 | 全部通过   生产判决 KEEP 1601 / 19567；与 golden 参考判决翻转 0 点；入云 1601，n_upstream 0`

## 边界

- 本次替换后 `in_cloud` 逐点**没有变化**（十字测角：重复点少且判决一致）——这是防错重构，不是结果修复。别因为「改完数字没变」就认为原来的反查是安全的；换个重复键密集的场景（同场景 000027 的点数是十字测角的 12.7 倍）才会真正改变标记。
- 携带下标的字段是生产侧旁路数组，不参与判决；不要让它成为判决的隐含输入。

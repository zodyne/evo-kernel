---
id: remove-redundant-pointcloud-stage-only-after-byte-regression
type: lesson
status: candidate
scope: global
domain: performance-optimization
tags: [point-cloud, nms, redundant-work, memory, byte-regression, embedded]
triggers:
  - "点云链路里想删除 NMS/去重/索引表等看似冗余阶段"
  - "准备删掉每帧清空的大数组，只有代码推理没有行为回归（失败信号）"
  - "上游已经做了判决，想证明后处理不会再改变保留点"
  - "优化后输出‘看起来一样’，需要全量逐字节回归而不是抽几帧"
  - "生产路径和离线工具都依赖同一中间缓冲，担心删阶段改变航迹"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: test
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port, timing-claim-needs-pointwise-reconcile, performance-fixed-vs-perpoint-by-mode-subtraction]
---

# 删除点云后处理前，必须用全量输出回归证明它确实是冗余阶段

## 主张

只有当上游判决已经决定保留点、且下游阶段被证明不会再改变这些点时，才应删除 NMS、索引表或重复筛选；删除后必须在完整录制集上比较点云、判决和航迹输出，优先用逐字节/逐文件哈希门禁，而不是只看平均耗时或抽样帧。

## 证据（会话切片中的命令 ↔ 结果）

- 代码修改提交为 `perf(pcf): 点云生成去掉 NMS 和每帧清 2 MiB 的索引表`；此前 `SP_GeneratePiontCloud` 每帧清 `bestIdx[512][1024]`，板上独立测得 2 MiB `memset` 平均 `1053 µs`，只清 16 项为 `0.043 µs`。
- 删除后在 0914 全部 `8,957` 帧上跑新旧库，比较 `points.csv`、`tracks.csv`、`labels.bin`，结果分别为 `identical`；切片明确记录“输出的点云、航迹、判决文件逐字节一致”。
- 上面的逐字节回归在本机（模拟雷达平台）完成，ARM 库另在 QEMU 里核对了点数与判决；去掉 NMS 之后的库没有上板运行（板子失联，用户取消了上板验证）。`1053 µs` 是删除前的库在板上测得的数，删除后的收益未在板上复测。

## 边界

- 逐字节相同只证明该输入集上的行为等价，不证明所有雷达场景都等价；应覆盖边界点数、重复单元、空帧和满仓等条件。这次只在 0914 一个场景、生产邻域半径 (0, 1) 下验证过，改半径或换场景后 NMS 是否仍不丢点没有证据。
- 删除阶段可能改变内存峰值、输出顺序或下游跟踪的空帧行为，必须分别核对离散标签、点云顺序和航迹状态。
- 性能收益应与正确性结果分开报告；“更快”不能替代行为回归。

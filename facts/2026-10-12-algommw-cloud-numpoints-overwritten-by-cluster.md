---
id: algommw-cloud-numpoints-overwritten-by-cluster
type: fact
status: validated
scope: project:algommw
domain: radar-dsp
tags: [algommw, pointcloud, ulnumpoints, dbscan, cluster, cfar]
triggers:
  - "在 algommw 里读 Cloud_t/点云的 ulNumPoints，想当 CFAR 检出点数用（失败信号：23 个检出读出 20）"
  - "统计 algommw 的 CFAR 检出点数，准备从最终点云的 ulNumPoints 取"
  - "移植/审查 algommw 点云链路，想找谁改写了 ulNumPoints"
  - "点云点数比检测点数少，怀疑链路丢点（失败信号）"
  - "点云里出现『质心』概念，想确认 Cloud_t 的计数语义"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a1170f-46e1-737d-982c-a577248a1935
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [algommw-cluster-mode-off-per-cell-points, algommw-profile-single-config-source]
---

# Cloud_t 的 ulNumPoints 在 cluster 阶段被改写成质心数，不是 CFAR 检出点数

## 主张

algommw 点云 `Cloud_t` 里的 `ulNumPoints` **不是"进入点云的检出点数"**：cluster（DBSCAN）阶段会把它改写成质心数——`core/src/dpu/cluster/dbscan.c:256`：

```c
pxCloud->ulNumPoints = ulNumCentroids;
```

所以一帧 23 个 CFAR 检出最终点云报 20 个点时，差额不一定是"丢点"，而是 cluster 把点合并成了质心。要数 CFAR 检出点数，应在 CFAR 输出/上游统计，或明确区分"检出点计数"与"点云质心计数"两个口径。

## 为什么

`ulNumPoints` 名字听起来就是"点云里点的个数"，而它确实是最终点数——但在 cluster 生效的链路里，语义已经从"逐 CFAR 单元的检出点"变成"簇质心"。用同一个字段同时回答"CFAR 检出了多少"和"点云里有多少"会得到系统性偏小的检测数，且全链路不报错。

## 证据（会话切片，命令 ↔ 结果）

- 追查命令：`echo "=== 谁在改 ulNumPoints（23→20 的原因）===" && rg -n 'ulNumPoints\s*=' core/src/ | grep -v '==' | head -20`。
- 结果命中：`core/src/dpu/cluster/dbscan.c:256:        pxCloud->ulNumPoints = ulNumCentroids;`（其余命中在切片里被截断）。
- 同一批核对还读过 `Point_t`/`Track_t` 的完整定义与 `sensor.py` 的容量镜像，确认 `Point_t.usRangeBin/usDopplerBin` 是 CFAR 单元级字段。

## 边界 / 反例

- 该改写只在 cluster 生效的 profile 下发生；`[cluster] mode = "off"` 时点云逐 CFAR 单元一个点，`ulNumPoints` 等于单元数（对照 `algommw-cluster-mode-off-per-cell-points`，其取证只覆盖 AFM761 profile，SR61 的 cluster 开关值当时未取证）。
- 本次只拿到"唯一的赋值点"这条静态证据，未逐帧插桩确认 23→20 就是这一行造成；引用时按"代码里这是改写点"表述，不要扩写成"已逐帧验证"。
- `ulNumCentroids` 与检出点数之间的具体合并规则（epsilon/minPts、是否含质心加权）本次未取证。

---
id: data-package-additive-extension-keep-legacy-byte-identical
type: lesson
status: candidate
scope: project:pcf_bundle_v2
domain: data-delivery
tags: [data-package, byte-regression, cloud, tracker, compatibility, additive-change]
triggers:
  - "给已交付给下游跟踪侧的数据包新增文件/列（原始点云、逐点标签、软分数）"
  - "数据包容器/打包脚本升级后，旧文件 cloud.bin / tracks.csv / frames.csv / meta.json 是否还能逐字节对上"
  - "只验证新解析器能读新包，就准备宣布兼容（失败信号）"
  - "重跑打包后统计表或参考航迹与上一版不一致（失败信号：不只是格式变了）"
  - "下游已按旧包写死解析，要证明这次改动是纯加法"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a378de45-befc-4a97-8b28-bc28aba72832
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port, remove-redundant-pointcloud-stage-only-after-byte-regression, suc221-marginal-points-support-track-continuity]
---

# 数据包做“加法式”升级时，用旧文件逐字节不变来证明兼容

## 主张

给已交付的数据包新增内容（本次是在 15 个场景里新增 `cloud_all.bin` / `points_all.csv`：原始点云 + 逐点标签，同时保留旧的 `cloud.bin` / `tracks.csv` / `frames.csv` / `meta.json`）时，兼容性的判据应是**旧文件在新包里逐字节不变**，而不是“新解析器能读新包”。本次对照上一版（旧容器格式）得到 `cloud.bin / tracks.csv / frames.csv / meta.json 逐字节相同 60/60`、`5 个门限的参考航迹逐字节相同 75/75`；重建一次后统计表与上一版逐字相同、JSON 数字也相同，C 版回放与参考航迹 `75/75` 相同、不同 0。

## 为什么

“新解析器能读”只能证明新代码自洽，不能证明旧消费方看到的数据没变。数据包是给下游跟踪侧的交付物，下游可能按文件名、目录列表或列序写死解析；只有把旧文件的字节流作为 oracle，才能把“格式扩展”与“数值/顺序漂移”分开。本次正是靠 60/60 与 75/75 才敢说容器格式换了但喂给跟踪器的内容没变。

## 证据（切片命令 ↔ 结果）

- 新旧包对照（15 个场景）：
  `15 个场景，对照上一版（旧容器格式）：cloud.bin / tracks.csv / frames.csv / meta.json 逐字节相同 60/60；5 个门限的参考航迹逐字节相同 75/75（容器格式换了，喂给跟踪器的…）`。
- 重建后的复核：
  `统计 rc=0 重建包上的统计表与之前逐字相同 json 数字也相同： True 重建包：C 版回放与参考航迹逐字相同 75 / 75，不同 0`。
- 包内同时存在新旧产物（说明是加法而非替换）：
  `620404 cloud_all.bin 132692 cloud.bin 444027 cloud.csv 60304 frames.csv 500 meta.json 2183132 points_all.csv …`。
- 交付前完整性：`unzip -tq … No errors detected …` 并记录 zip 的 sha256。

## 边界 / 反例

- 逐字节相同只覆盖这批场景 + 这套打包脚本；新增文件自身的语义（标签列序、坐标系、单位）没有被旧文件 oracle 覆盖，需要独立读取器逐列核对。
- “旧文件不变”不等于“下游不会坏”：若下游按 `*.bin` 通配或按目录条目数解析，新增 `cloud_all.bin` 仍可能改变其行为；这类消费方要单独排查。
- 本次只比对了 5 个门限的参考航迹；换门限集合或换跟踪器版本后需重跑。
- 若升级本身就要修数值（而非纯加法），逐字节相同反而是失败信号，应改用带容差的逐点/逐帧对账。

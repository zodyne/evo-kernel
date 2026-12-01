---
id: cross-environment-reconcile-by-output-layer
type: lesson
status: candidate
scope: global
domain: verification
tags: [embedded, qemu, hardware, host, replay, parity, tolerance, oracle]
triggers:
  - "同一嵌入式算法要在本机、QEMU 和真实板上对账"
  - "QEMU/本机跑通但还不能说明板上结果一致（失败信号）"
  - "逐字节对拍失败，想区分判决标签差异与跟踪浮点漂移"
  - "需要把板上内存盘验证和生产库部署隔离开"
  - "跨环境报告只写‘结果一致’，没有逐层输出口径"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port, timing-claim-needs-pointwise-reconcile, pointcloud-backfill-needs-src-index]
---

# 跨本机、QEMU、真板对账要按输出层分别定判据，并把新库放内存盘而不是生产路径

## 主张

跨环境验证嵌入式算法时，应固定同一份回放输入，分别运行本机、QEMU 和真实板，然后按输出层逐项对账：离散标签/帧计数可要求逐字节或逐项完全一致，几何/跟踪浮点量应给字段级最大差与允许误差。设备验证应把新库放在板上内存盘或临时路径，由测试程序显式加载，避免覆盖生产库；“本机通过”或“QEMU 通过”不能冒充真板验证。

## 证据（会话切片中的命令 ↔ 结果）

- `radar_sim` 用同一 `UCM221_Target_20260914_171039` 回放 8,957 帧、50,005 输入点；本机与板上 `frames.n_in/n_keep/n_cloud/n_tracks/stale` 全部相同，`points.keep` 不一致点数为 0，`labels.bin` 逐字节相同。
- 同一对账还明确量化了浮点边界：点坐标 `azimuth` 最大差 `1.00e-05`，其余列多为 `0`；轨迹 `x/y/z` 最大差分别 `0.002/0.001/0.003`，而 frame/id/age/stale 完全相同。
- QEMU 的 ARM 库对 Python float64 原版在 111,723 点上出现 10 个翻转（9.0e-05）；另一轮优化版板上对账记录了 0/5 翻转等结果，说明 QEMU 与 Python、板上与本机的口径不能混写成一个“全等”结论。
- 板上新库只在内存盘临时加载运行，生产路径的库没有替换；断联后 `route -n get <板地址>` 显示走 Wi-Fi 网关/`en0`（具体地址已脱敏），`traceroute` 第一跳后超时，最终 30 分钟仍不可达。

## 边界

- 不同编译器、数学库、浮点模式和频率会造成合法的末位差异；不能把所有输出都强行要求逐字节一致，也不能把离散判决翻转隐藏在平均误差里。
- “内存盘临时加载”证明的是测试未覆盖生产文件，不证明现场主程序已经联调；真实主程序、启动脚本和回滚流程仍需单独验证。
- 网络断联时先记录 `route -n get`、`traceroute`、接口地址和丢包结果；不要为了追测擅自改系统网络配置。

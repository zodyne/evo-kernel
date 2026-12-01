---
id: embedded-realtime-budget-measure-single-core-loaded
type: lesson
status: candidate
scope: global
domain: embedded-timing
tags: [realtime, sched-fifo, single-core, load-test, frame-budget, zynq]
triggers:
  - "要在嵌入式板上回答‘最坏帧能否在 5 ms/帧期限内完成’"
  - "只在空闲多核上测帧耗时，准备把平均耗时当实时余量（失败信号）"
  - "部署时是单核运行（CPU1 下线）或与系统/FPGA 共核，测试却没压同核满载"
  - "要比较 CFS 与 SCHED_FIFO、后台负载对帧响应时间的影响"
  - "两次板上计时相差数倍，没有记录运行主频与调度配置"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [performance-fixed-vs-perpoint-by-mode-subtraction, perf-number-must-state-build-config]
---

# 实时帧预算要在单核 + 同核满载下测，空闲多核的均值不算余量

## 主张

在嵌入式板上验证逐帧算法的实时预算时，要把测试条件压到部署最坏情形：把 CPU1 下线到 `nproc=1`、在同一个核上施加访存+计算满载（nice 0）、按真实帧周期投喂，并对比 CFS 与 SCHED_FIFO；每次运行记录主频与调度配置。空闲多核上的平均帧耗时不能当余量，因为共核竞争和调度档位会显著改变最坏帧。

## 为什么

部署现场通常是系统线程、FPGA 采集与判决内核共用一个核，空闲核上的测量与共核满载不是同一个系统。本会话把 CPU1 下线后，进一步用 CFS/SCHED_FIFO、低优先/同优先负载、20 ms 周期到达等组合分别跑，才得到能写进报告的最坏帧数字；同一份代码的运行间还出现了不同主频档。

## 证据（会话切片中的命令 ↔ 结果）

- `/sys/devices/system/cpu/cpu1/online` 读出 `online: 0`；此后每个 run 头部打印 `nproc=1`，确认单核条件。
- 测试程序包含 `sched_setscheduler(0, SCHED_FIFO, &xParam)`，编译无警告。
- 单核跑法的组合：`单核 空闲`、`单核 低优先级后台负载（访存+计算，nice 19）`、`单核 满载同核负载（访存+计算，nice 0）+ 查表 -O3 提到 SCHED_FIFO 50`，按 `周期到达（间隔 20.0 ms）`投喂；满载 FIFO 档输出 `响应时间 ms：平均 4.20 p50 4.21 p90 4.25 p99 …`，对应设计预算 5 ms/帧。
- 结果文件 `single_paced_bg19_lut.txt`、`single_paced_bg19_rat.txt`、`single_paced_cfs_cpu_rat.txt`、`single_paced_fifo_lut.txt` 等被报告生成器收录，并据此提交了「板上单核实测：CPU1 下线，系统与内核共用一个核」。

## 边界

- 这是单板单会话的数字；报告明确写了板间差异（硅片、温度、内存时序）没有测。
- 「雷达主程序没有运行」：测试只覆盖判决内核，共核竞争由人造负载代表，没有覆盖真实 FPGA 采集与其它线程。
- 主频可变：会话中出现过 382.9 MHz 与 764–766 MHz 两种档位，跨 run 比较前先确认主频/调度一致，否则会把频率差当成算法差。

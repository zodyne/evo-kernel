---
id: algommw-cfar-threshold-log2-conversion-at-init
type: fact
status: validated
scope: project:algommw-plus
domain: radar-dsp
tags: [algommw, cfar, log2, db, threshold, init]
triggers:
  - "移植/核对 algommw(-plus) 的 CFAR 门限语义，要确定运行期门限比较在 dB 域还是 log2 幅度域"
  - "看到 cfar.c 里 xRangeThrLog2 / xDopplerThrLog2 这类变量，不确定它与配置里的 dB 门限是什么关系"
  - "给 CFAR 改 init 路径或加维度，准备把 dB→log2 换算放进逐单元循环（失败信号：门限域口径不一致或重复换算）"
  - "CFAR 门限整体偏移、检测率异常，怀疑 dB 与 log2 域混用"
  - "CFAR 门限缓存声明为 file-static，准备按普通配置变量移植到新框架（失败信号：漏掉 init 期换算）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-debf-7184-a4b7-4bc0472239c0
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [algommw-cfar-db-per-log2-is-20log10-2, rdmap-log2-domain-average-is-geometric-mean, ti-sdk36-manual-cfar-order-is-doppler-first]
---

# 主张

algommw-plus 的 CFAR 距离/多普勒门限以 **log2 幅度域**缓存：`xRangeThrLog2`（及同一族的 `xDopplerThrLog2`）是文件静态 `Real_t`，dB→log2 幅度的换算在 **init 阶段只做一次**，逐单元检测阶段使用 log2 域门限。

# 为什么

配置侧给出的门限是 dB 值，而检测/噪底路径在 log2 幅度域工作；若把「dB 门限」直接当作运行期门限移植，或在逐单元循环里重复换算，会得到门限口径错位（整体偏移）或重复开销。先确认门限缓存变量的域与换算时机，是移植/审查这条路径的前置事实。

# 证据（切片命令 ↔ 结果，逐字；切片对长命令/长输出有截断）

- 命令（切片尾部截断）：
  `$ cd /Users/zodyne/Dev/algommw-plus && echo "--- cfar order/thr ---"; grep -n "xThrDb <= ( Real_t ) 0\|bDopplerOn = \|bRangeOn   = \|① doppler 维先行\|② ra`
- 结果：
  `↳ --- cfar order/thr --- 30:static Real_t     xRangeThrLog2; /* dB → log2 幅度,init 时换算一次 */ 31:static Real_t     xDopplerTh…`

即 `core/src/dpu/cfar/cfar.c:30` 的变量声明与注释直接给出「dB → log2 幅度，init 时换算一次」。

# 反例 / 边界

- 第 31 行（doppler 侧）在切片里被截断：`xDopplerThrLog2` 这个变量名与「同族缓存」是按第 30 行的命名/注释模式推断的，未逐字取自切片。
- 换算所用的系数与方向、以及配置侧 `xThrDb`（grep 模式中出现）到缓存的赋值点，本会话没有逐点核对——换算常数见 `algommw-cfar-db-per-log2-is-20log10-2`（待审）。
- 本条是源码注释/声明级事实（read-only 审计会话），不是运行期实验；改代码前以 cfar.c 的 init 实现为准。
- 「init 时换算一次」是注释自述；若把该 TU 移植到带多实例/热重载的新框架，需自己保证换算随实例 init 重做。

# 失败信号（未来命中即该想起本条）

- 审查 CFAR 代码时把 dB 域配置值直接当作逐单元比较用的门限，忽略 log2 幅度缓存。
- 逐单元循环里出现 `log2(`/`exp2(` 做门限换算，或移植后门限整体偏移一个固定域系数。
- 新框架里 `xRangeThrLog2` 未在 init 重算就被使用（例如多实例切换后仍沿用上一实例的缓存）。

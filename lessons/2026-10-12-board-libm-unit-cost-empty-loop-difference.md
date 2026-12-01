---
id: board-libm-unit-cost-empty-loop-difference
type: lesson
status: candidate
scope: global
domain: performance-profiling
tags: [embedded, libm, benchmark, per-call-cost, difference-method, arm]
triggers:
  - "要在 ARM 板上估算 libm 函数（atan2f/tanhf/powf…）的逐点代价"
  - "没有板上 profiler，只有整段耗时，想按调用次数×单价找逐点热点（失败信号）"
  - "函数计时被编译器优化掉，或空循环基线里保留了哪些工作量说不清"
  - "给逐点优化排优先级前，要先量出各函数在这块板上的单价"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4a381c25-ef03-482b-848b-d26923e9a048
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [ablation-replace-to-measure-function-share, performance-fixed-vs-perpoint-by-mode-subtraction, timing-claim-needs-pointwise-reconcile]
---

# 板上 libm 单价用「带调用循环 − 空循环」差值法测，基线要保留可见工作量

## 主张

在目标板上测数学函数单价时，用同一段循环的两个版本相减：带函数调用的循环减去空循环，再除以调用次数；空循环保留取数与一次浮点加，防止编译器把循环消掉。每档取多次试验的 min 与中位数。拿到单价后乘以逐点调用次数，就能按「单价×次数」给逐点函数排优化优先级，而不是凭函数名字猜。

## 为什么

板上没有 profiler 时，整段耗时无法拆到函数级；差值法只用一个自包含的 benchmark 程序，不需要插桩。关键在于基线不是空转：空循环必须留下编译器不能删掉的真实工作，且 min/中位数要多轮取样，才能避开缓存和调度毛刺。

## 证据（会话切片中的命令 ↔ 结果）

- 板上程序自述口径：`单次代价 = (带函数的循环 − 空循环) / 调用数；空循环含取数与一次浮点加。min 与中位数取自 9 次试验。`
- 生产口径（无 `-fno-math-errno`，核 1 @ 765.8 MHz）实测表：`atan2f 254.6 ns`、`tanhf 275.9 ns`、`powf 180.8 ns`、`expf 99.3 ns` 等；两次同板会话的结果文件 `libm_O2.txt` 与 `libm_O2_first_run.txt` 用于看重复性（拆分实验两轮最大差 10 ns）。
- 按调用次数折算的逐点输出：`atan2f ×15 3.79 µs、rintf ×14 0.42 µs、sinf ×6 0.59 µs、cosf ×6 0.59 µs、sqrtf ×10 0.21 µs`；据此识别逐点主项。

## 边界

- 差值法量的是「该循环形态下的边际代价」，含调用点上下文的寄存器/流水线效应；换循环写法后单价可能不同。
- 编译档位会改变结论：会话同时保留生产口径与 `-O3`、有无 `-fno-math-errno` 的档位，不能把不同档的数字混用。
- 主频可变的板子上每次计时都要记录主频；本会话出现过 382.9 MHz 与 764–766 MHz 两种档位，跨 run 比较前先排除频率差。

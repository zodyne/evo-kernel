---
id: ablation-replace-to-measure-function-share
type: lesson
status: candidate
scope: global
domain: performance-profiling
tags: [profiling, ablation, tanh, transcendental, ns-per-point, hotspot]
triggers:
  - "想给逐点热点里的 tanh/exp/log 上近似实现（有理式/查表），但不知道它占多少代价"
  - "只有整段计时，不知道时间花在哪一段（失败信号：凭感觉挑优化对象）"
  - "在 C 里把 tanh 换成恒等、或删掉某段计算，前后对比 ns/点"
  - "近似实现要报收益，先要拿到原函数的占比数字"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [timing-claim-needs-pointwise-reconcile]
---

# 量化某个函数的占比：编译一个把它换成恒等的对照版，只看时间

## 主张

判断某个函数（本例：网络前向里的 `tanh`）值不值得做近似，最省事的办法是编译一个**把它替换成恒等**的对照版：结果无效、只读时间。前后之差就是该函数在这段逐点代码里的占比。

## 为什么

逐点代码的耗时分布往往与直觉相反（本例 tanh 占了网络前向约 70%，而整条前向本身比闭式解还便宜），不做替换消融就只能猜。这个对照版不需要额外工具（不需要 profiler / perf / 插桩），改一行、重编、跑同一个基准即可。

## 证据（命令 ↔ 结果）

- `cost.c`（`sed` 掉 tanh 后重编，输出标注「仅计时，结果不对」）→ `=== REAL=float 去掉 tanh（仅计时，结果不对）  闭式解    206.3 ns/点  ×闭式解 1.00  网络前向    92.0 ns/点  ×闭式解 0.45  前向+EM    110.4 ns/点`
- 同仓算力报告结论文本（`docs/compute_opt/README.md`）→ `tanh 是网络前向的大头。double 下前向 332 ns/点，把 tanh 换成恒等之后是 97 ns，所以 tanh 约占 70%`
- 顺带可读出的量级：float 下去掉 tanh 的网络前向（92.0 ns/点）比闭式解特征（206.3 ns/点）还便宜——所以「网络贵」这个先验在本例不成立，别按先验排优化顺序。

## 边界

- 对照版的输出是错的，**只能**用于计时；不能进对账、不能当基准实现、不能合进产品路径（本例在输出里直接写了「仅计时，结果不对」）。
- 占比是相对整段逐点代价的；换数据类型（double→float）、换激活实现后要重测，不能把一个数字用到底。

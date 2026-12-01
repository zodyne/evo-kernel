---
id: constexpr-table-yields-only-5pct-over-runtime
type: lesson
status: candidate
scope: global
domain: cpp
tags: [cpp11, constexpr, 编译期计算, 性能, benchmark, probe]
triggers:
  - "打算把三角函数/波束系数表搬进编译期（constexpr 静态表），并默认它会有数量级提速"
  - "评审 C++11 元编程方案，要论证「编译期求值换运行时性能」的收益有多大"
  - "同一内核有 CT（编译期表）与 RT（运行期现算）两条实现，要选一条作为默认路径"
  - "性能优化清单里把「预计算表」排在前几位，却没有实测数据支撑"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1740d764-15ad-4a03-8df0-f6490be3fb0a
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
---

# 编译期表相对运行期现算实测仅 ~1.05x：别把 constexpr 表当性能主线

## 主张

把系数/三角函数表移到编译期（`constexpr` 静态表）相对运行期现算，在本机实测只快约 5%：波束扫描 64×8 每次 **CT 218.6 ns vs RT 229.2 ns（RT/CT = 1.05）**。所以「编译期求值 ⇒ 大幅提速」是会被高估的假设，必须先测再决定投入；constexpr 表的价值更可能落在无 libm 依赖/省启动计算/省 RAM，而不是稳态 cycles。

## 证据（session 1740d764 切片，命令 ↔ 结果）

- 探针用同一套 C++11 限制编译（`-std=c++11 -pedantic-errors -Wall -Wextra -Werror -fno-exceptions -fno-rtti -O2`），同进程内交替计时 CT/RT 两条实现：
  `$ cd libmmw/probes && bash -c 'F="-std=c++11 ... -O2 -Iinclude"; p=p07_bench_ct_vs_rt; ...'`
  ↳ `[P07] A beam scan 64x8   : CT    218.6 ns  RT    229.2 ns  RT/CT = 1.05`
  ↳ `[P07] B cov predict 6x6  : CT     27.5 ns  RT   ...`（该行在切片里被截断，只取到 CT 值）
- 结论方向由上一条的比值给出：CT 只比 RT 快 4.6%，不是数量级差异。

## 为什么

`-O2` 下运行期路径本身已被大量 CSE/常量折叠优化，且这两类内核的瓶颈常在访存与调用开销，不在那几个 `sin/cos`；表本身也是内存访问，把计算换成查表并不消除访存。收益小不等于没用——但要按实测值（~5%）排优先级，而不是按「编译期」这个标签排。

## 边界 / 反例

- 单机、单编译器（Apple clang 17）、`-O2`、两个内核（beam scan 64×8、cov predict 6×6）；换目标机/换 `-O0`/换无 FPU 的嵌入式目标，比值会明显不同（无 libm 时 RT 可能贵得多）。
- RT 路径若每次都要真调 `sinf/cosf` 且无法内联，CT 的优势会放大；本测的 RT 路径很可能已被优化器折叠掉一部分。
- 表变大后 constexpr 会拖慢编译、增大镜像（本会话另有 `TwiddleTable<16384>` 的实例化开销迹象），这部分代价未计入本条比值。
- 大表 + 缓存压力场景下，CT 甚至可能更慢；本条只否定「编译期表=大幅提速」这一默认假设。

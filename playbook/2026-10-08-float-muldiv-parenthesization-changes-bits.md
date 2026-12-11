---
id: float-muldiv-parenthesization-changes-bits
type: lesson
status: validated
scope: global
domain: numeric-parity-testing
tags: [浮点, bit-exact, 表达式改写, deg2rad, golden-gate]
triggers:
  - "把 `x*M_PI/180.0` 这类先乘后除的换算表达式改写成 `x*(M_PI/180.0)`（预折叠常数），准备按数值等价放行"
  - "逐位对拍 / golden 闸门在重排浮点乘除顺序后出现个别点漂移（失败信号）"
  - "C→C++17 移植或性能优化时要重写角度→弧度等浮点公式，判断能否改动"
  - "只拿一个采样点（如 30°）比对两种写法的位型相同，就宣布改写等价（失败信号）"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8c6f-7475-af70-36804c51d566
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [fma-contraction-invalidates-bitwise-acceptance-gates, float-noise-near-tie-decision-flip, cpp-mode-libm-symbol-diff-per-tu]
---

# 浮点先乘后除 vs 预折叠常数：不保证逐位等价

## 主张

`x*M_PI/180.0`（先乘后除）与 `x*(M_PI/180.0)`（预折叠常数）在 IEEE 浮点下**不保证逐位相等**：双精度实测 599 个采样值（x=0.1..59.9）中有 163 个位型不同。逐位对拍 / golden 闸门语境下，把换算公式改写成预折叠常数不能以「数学等价」为由放行，必须按目标类型批量比对位型。

## 为什么

浮点乘除不满足结合律：`(x*π)/180` 与 `x*(π/180)` 的中间舍入不同——前者在除以 180 前保留 `x*π` 的舍入结果，后者先把 `π/180` 舍入一次再乘。两者的差都能落在 1 ulp 量级，只有在具体采样点上才可能相同，所以单点通过没有判别力，批量扫描才有。

## 证据（本会话切片，命令 ↔ 结果）

- 单点对照（x=30.0）：`form1 x*M_PI/180.0 0.5235987755982988 3fe0c152382d7365  form3a x*(M_PI/180.0) 0.5235987755982988 3fe0c152382d7365` —— 这个点恰好相同。
- 批量扫描（`for i in range(1,600): x=float(i)*0.1`，比较 `x*np.pi/180.0` 与 `x*(np.pi/180.0)`）：`num x where x*M_PI/180.0 != x*(M_PI/180.0): 163`，`first 3: [(0.7000000000000001, '0x1.90562e34075b6p-7', '0x1.90562e34075b…` —— 599 点里 163 点不同，首个差异在 x=0.7。
- 被审计的移植仓里两种写法真实并存：`core/src/dpu/doa/music.c:166` 是 `( Real_t ) sin( xAzDeg * ( Real_t ) M_PI / ( Real_t ) 180.0 )`（先乘后除）；`beam.c:838` 是 `Real_t xToRad = ( Real_t ) ( M_PI / 180.0 );`（预折叠），同一文件 `beam.c:898` 又有 `double dToRad = M_PI / 180.0;`（运行时除法）。统一/改写这些写法时会真的碰到本条。

## 反例 / 边界

- 本条实验是 numpy 双精度；float32 下未做批量扫描。本会话只另用 `static_assert` 探针确证了 music.c 表达式类型是 float（`music-form-is-float static_assert rc=0`），引用时不要把 163/599 平移到 float。
- 163 是特定网格上的计数，换采样域数字会变；结论是「不保证等价」，不是「有 163 个角会漂」。
- 并非所有重排都改变位型（x=30 就相同）；判别力来自扫一批值——单点相同是假阴性，单点不同即已证伪。
- 如果验收判据本身是容差而非逐位，本条不构成阻塞理由。

## 失败信号（未来命中即该想起本条）

- 优化/移植 diff 里把 `x*C/D` 预折叠成 `x*(C/D)`，review 只写「数学等价」就通过。
- 逐位闸门只覆盖一两个角度点，就宣布换算公式改写无影响。

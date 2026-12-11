---
id: cast-target-classification-before-staticcast-sweep
type: lesson
status: validated
scope: global
domain: refactoring
tags: [c-to-cpp, old-style-cast, static_cast, reinterpret_cast, audit, clang-warning]
triggers:
  - "C→C++ 迁移决定把全库 `(T)` 旧式转换机械换成 static_cast，先要判断替换是否安全"
  - "开 -Wold-style-cast 后拿到一长串 cast 清单，不知道怎么先分类再动手"
  - "写脚本全量改 cast 前，要确认存不存在必须用 reinterpret_cast/const_cast 的指针目标"
  - "估算 cast 清理工作量：按 TU 计数并统计转换目标类型分布（失败信号：只报总数不看类型）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-df02-7184-a4b7-4bc3acf0fc09
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [cast-rewrite-must-absorb-function-call-parens, cast-auto-rewrite-pollutes-comments-audit-diff, mass-cast-rewrite-macro-holes-need-handfix]
---

# 旧式 cast 全量改 static_cast 前，先按转换目标类型分类：指针目标为 0 才敢机械替换

## 主张

在 C→C++ 迁移中评估「`(T)` → `static_cast<T>` 能否全量机械替换」，第一步不是写改写脚本，而是**按转换目标类型分类清点**：若指针/`void*` 目标为 0，则不存在必须人工判断的 `reinterpret_cast`/`const_cast` 站点，替换可按 static_cast 走；反之要先把这些站点挑出来单独处理。本会话实测 core/src：指针目标 `count: 0`，目标类型集中在 `Real_t`(365)、`double`(167)、`int32_t`(43)、`dAng`(18)、`uint32_t`(16) 等标量，该判断因此有据。

## 为什么

`(T)` 在 C++ 里的语义取决于 T：算术/枚举类型的旧式转换对应 `static_cast`；指针类型的旧式转换可能对应 `reinterpret_cast` 或 `const_cast`，`static_cast` 未必合法、也未必语义等价。只统计总数（或只按 TU 计数）回答不了“能不能机械替换”；按目标类型分类才能把「可脚本化」与「需人工」分开。

## 证据（切片命令 ↔ 结果，逐字；切片对长命令有截断）

- 指针目标清点：
  `echo "=== old-style casts whose target is a pointer type (need reinterpret/const_cast) ==="; grep -rnE '\( *[A-Za…（命令截断）`
  → `=== old-style casts whose target is a pointer type (need reinterpret/const_cast) === count:        0`
- 目标类型分布：
  `echo "=== unique cast target types in core/src (top 40) ==="; grep -rhoE '\( *[A-Za-z_][A-Za-z0-9_]* *\)' core/sr…（命令截断）`
  → `=== unique cast target types in core/src (top 40) ===  365 Real_t  167 double  43 int32_t  18 dAng  16 uint32_t  12 …`
- 按 TU 的旧式转换密度（决定工作量分布）：
  `=== old-style cast count per TU (M4 check) ===    5  core/src/types/mount.c    7  core/src/types/waveform.c   23  core/src/…（截断）`

## 边界 / 反例

- 目标类型分布用的是文本正则 `\( *[A-Za-z_][A-Za-z0-9_]* *\)`，会把少量非 cast 的括号表达式（如 `( x )`）算进来，只是分类参考，不是精确 AST 统计。指针目标那一项的筛选命令在切片里被截断，只能引用其结果 `count: 0`，不能照抄重跑。
- 本条只负责「先分类」这一步；脚本改写的具体坑（把函数调用 `(T) f(x)` 的括号吃掉、注释里的 `(T)` 被误改、宏体里的 cast 不覆盖）分别见 related 各条。
- 目标全为标量只说明 `static_cast` 语法上可行，不保证数值语义等价（enum↔int、float→int 等情形仍要按点核对）。

## 失败信号（未来命中即该想起本条）

- cast 清理直接开 clang-tidy/脚本全量替换后才发现有指针目标，被迫回滚或逐条修。
- 汇报里只有「旧式 cast N 条」一个总数，没有目标类型分布与指针目标数。
- 把 `(Real_t)`、`(double)` 这类标量转换与 `(T*)` 混在同一批“机械替换”里。

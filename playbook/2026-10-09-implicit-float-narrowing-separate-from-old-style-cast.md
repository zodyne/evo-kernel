---
id: implicit-float-narrowing-separate-from-old-style-cast
type: lesson
status: validated
scope: global
domain: porting
tags: [c-to-cpp, clang-warning, float-narrowing, implicit-conversion, migration-audit]
triggers:
  - "C→C++17 迁移前清点编译警告，把 -Wold-style-cast 与隐式浮点收窄混成一张『N 条警告』清单"
  - "编译日志出现 'double' to 'Real_t' (aka 'float') 收窄警告（implicit conversion loses floating-point precision），要判它是风格问题还是数值风险"
  - "给迁移验收定『零警告』口径：要按 warning flag 分组计数（失败信号：只报一个总警告数）"
  - "写批量改写脚本清理 -Wold-style-cast 时，想确认隐式收窄能不能靠同一种改写一并消掉"
  - "警告清单只列了固定几个 -W 标志，却冒出清单外的警告类别（失败信号：按声明的标志集估算清理量）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3ce-d63b-7184-a4b7-4bd2e6c4fa64
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [cast-target-classification-before-staticcast-sweep, algommw-real-t-switchable-typedef]
---

# 隐式浮点收窄（-Wimplicit-float-conversion）与 -Wold-style-cast 是两类：前者是数值语义审查，不能并进 cast 批量替换

## 主张

C→C++17 迁移的警告清查里，`-Wimplicit-float-conversion`（隐式 double→float 收窄）是与
`-Wold-style-cast` 并列但**独立**的类目：前者是数值语义问题——C 代码里一直静默的收窄，切到
C++ 编译后被点名；后者是 cast 语法问题，修复是 `(T)` → `static_cast<T>`。两者应**分开计数、分开
安排修复**。实测同一份 `core/src` 的 C++17 清查给出 `old-style: 629 / implicit-float-conversion: 4 /
shadow: 0`，其中一条收窄在 `beam.c:838`（`'double' to 'Real_t'`）。同时，PLAN 里声明的计数口径
（M4 行）只列了 6 个 `-W` 标志，不含 `-Wimplicit-float-conversion`——按声明标志集估算清理量会漏掉这一类。

## 为什么

`(double)` 旧式 cast 是**显式**语法转换，`-Wold-style-cast` 只盯这种括号写法的风格，与赋值/初始化时的
隐式转换无关。而 `Real_t xV = sin( ( double ) xElDeg * xToRad );` 这类站点是 `double` 表达式赋给
`float`（`Real_t`）变量：C 里允许静默收窄，C++ 编译时 clang 用 `-Wimplicit-float-conversion` 报
`implicit conversion loses floating-point precision`。把它清掉的方式不是改写 cast 语法，而是逐点决定
「显式 `static_cast` 固化收窄」还是「保留 double 中间量 / 调整类型」——即一次数值语义决策。两类混在
一起写，会把数值风险降格成风格批量改写。

## 证据（切片命令 ↔ 结果，逐字；切片对长命令/长输出有截断）

1. 分项计数（命令尾部被截断）：
   `$ cd /Users/zodyne/Dev/algommw-plus && rm -rf /tmp/warn && mkdir -p /tmp/warn && for f in $(find core/src -name '*.c'|sort); do clang++ -x c++ -std=c++1…（切片截断）`
   → `old-style: 629 implicit-float-conversion: 4 shadow: 0 other warnings:    4 [-Wimplicit-float-conversion]  629 [-Wold-style-cast]`
2. 该类目的一条实例（`/tmp/warn/all.txt` 第 474 行）：
   `474:core/src/dpu/doa/beam.c:838:25: warning: implicit conversion loses floating-point precision: 'double' to 'Real_t' (a…（切片截断）`
3. 两类警告的触发条件是分开的——最小探针里 `static_cast<float>(d)` 不报，`(float)d` 才报旧式 cast：
   `$ cd /tmp && printf 'float f(double d){return static_cast<float>(d);}\nfloat g(double d){return (float)d;}\n' > wprobe.cpp && clang++ -std=c++17 -fsynta…（切片截断）`
   → `wprobe.cpp:2:26: warning: use of old-style cast [-Wold-style-cast]     2 | float g(double d){return (float)d;}`
4. PLAN 声明的标志集不含该类目（同一结果里露出第 55 行 M4）：
   `55:| M4 | C 惯例计数 | `-Wold-style-cast -Wsign-conversion -Wshadow -Wcast-qual -Wmissing-prototypes -Wpedantic` | 629 / 0 /…（切片截断）`

## 边界 / 反例

- 切片只展示了 4 条隐式收窄里的 1 条详情（`beam.c:838`），其余 3 条的位置与类型未取证；4 这个数只对
  `core/src` 的这一次清查成立，不能当跨仓基线。
- 清查命令在切片里被截断（编译标志不可见），计数不能照抄重跑；引用时应注明来源会话与命令截断。
- 本条**不主张**「加 `static_cast<Real_t>` 就对了」：是否固化收窄、还是改中间量/类型，取决于各站点数值
  语义，切片没有任何修复后的复测。
- 只覆盖 clang（Apple 平台）；C 侧是否默认报该警告、换编译器或换标志集后的行为未验证。

## 失败信号（未来命中即该想起本条）

- 迁移汇报里只有一个旧式 cast 总数，没有 `-Wimplicit-float-conversion` 分项。
- 看到 C 老代码里 `sin/cos` 结果赋给 `float` 一直编译通过，就默认这行不需要处理；切 C++17 后它进了
  implicit-float-conversion 清单才被当新问题。
- 用同一份 `(T)` → `static_cast` 批量脚本去消化全部警告，或反过来因为「都是警告」而把浮点收窄也
  记成风格类改动。

---
id: public-c-header-compile-matrix-and-negative-probe
type: playbook
status: validated
scope: global
domain: c-abi
tags: [c-header, abi, static-assert, cross-language, compile-matrix, negative-test]
triggers:
  - "新增一个要被 C 库和 C++ 代码同时 include 的对外头文件"
  - "头文件里用 static_assert 校验与消费方结构体（如 OrionPoint）的布局/大小"
  - "只在一个编译器/方言下编译通过就准备交付新头文件（失败信号）"
  - "布局断言写在 #if 里，担心它根本没进编译单元（失败信号：负例不报错）"
  - "换 C99/C11/C++11 任意一档就报未知类型或断言失败"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a378de45-befc-4a97-8b28-bc28aba72832
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [falsifiable-probe-for-type-tightening, c11-static-assert-warns-under-cpp-pedantic, ctypes-mirror-offsetof-full-compare, clang-fdump-record-layouts-verifies-struct-layout]
---

# 对外 C 头文件要过“四方言 + 消费方头 + 负例”这道编译矩阵

## 主张

新增一个对外 C 头（本次是 `pcf_point_if.h`，含点结构体与对 `OrionPoint` 的布局断言）时，验收至少要有四项**通过**：C99 单独编译、C11 单独编译、C++11 单独编译、与消费方头文件（`vtracker.h`）一起编译；再加一项**必须失败**的故意错配，且失败信息要来自头里的布局断言，而不是“找不到文件”。本次四项全部通过、负例按预期失败，才敢说这个头能同时给 C 库和 C++ 跟踪侧用。

## 为什么

- C99 没有 `static_assert`（C11 才有），只测 C11 会漏掉 C99 消费方；
- C 与 C++ 的结构体对齐/空基类/`enum` 底层类型规则不同，同一份字段声明在两种语言下 `sizeof` 可能不同；
- 只和本头文件编译，不能证明它和真实消费方的结构体布局一致；
- 没有负例，就无法排除断言被宏条件跳过、或错误在更早的 include 阶段发生——那种“失败”不证明断言有效。

## 证据（切片命令 ↔ 结果）

- `单独编译 c99 通过 单独编译 c11 通过 单独编译 C++11 通过 与 vtracker.h 一起编译通过（OrionPoint 布局检查成立）`
- 负例：`--- 故意造错（应该编译失败，且报错来自我们的检查，不是找不到文件）`，随后报错指向该头文件里的检查。

## 边界 / 反例

- 编译期布局一致只证明 `sizeof`/对齐/偏移这一层；字段的单位、坐标系、填充值语义仍需运行期或读取器对账。
- 负例要放在一次性探针目录里，不要进正式构建；断言宏要按语言分支（C11 `_Static_assert` vs C++ `static_assert`），否则开了 `-pedantic` 会引入方言告警。
- 本次只覆盖三种方言 + 一个消费方头；若还要给 ARM 交叉编译器或 C++17 用，需把对应方言加进矩阵。
- 断言通过依赖消费方头的当前版本；消费方结构体一改，这个头应重新编译而不是假定仍然成立。

---
id: index-type-name-clashes-posix-index-func
type: lesson
status: candidate
scope: global
domain: cpp
tags: [cpp, naming, posix, ambiguous, index]
triggers:
  - "给 C++ 库选下标/长度类型名，想用 `index`"
  - "编译报 reference to 'index' is ambiguous，候选里有 char *index(const char *)（失败信号）"
  - "公共头间接包含 <string.h>/<strings.h> 之后再定义名为 index 的类型"
  - "从别的语言/项目把 `index` 类型名搬进公共头"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [named-using-declarations-avoid-shim-ambiguity]
---

# 类型名 `index` 会与 POSIX `index()` 二义，下标类型用 `index_t`

## 主张

C++ 库的公共头里不要把下标/长度类型命名为 `index`：只要该 TU 间接看到 `<string.h>/<strings.h>` 里的 POSIX `char *index(const char *)`，所有对该类型的未限定使用都会变成 `error: reference to 'index' is ambiguous`。改名为 `index_t`（或加命名空间前缀）即可。

## 为什么

错不在你的头文件本身，而在包含顺序与平台头：任何系统头把 `index()` 带进来后，你的类型名与函数名在两个不同作用域里同时可见，编译器必须报二义。该问题只在「先 include 系统头、后用类型」的 TU 上出现，且 macOS/Linux（glibc/musl 的 strings.h）都会复现，容易漏检。

## 证据（切片命令 ↔ 结果）

- `bash docs/sketch/check.sh host` → `FAIL host c++17 build /Users/zodyne/Dev/mmw/docs/sketch/arch_sketch.cpp:464:10: error: reference to 'index' is ambiguous`。
- 最小复现 `docs/probe/index_clash.cpp` 在容器内各工具链同样报错，候选之一即 `MacOSX.sdk/usr/include/_strings.h:76 char *index(const char *)`。
- 机械改名 `perl -pi -e 's/\bindex\b/index_t/g' arch_sketch.cpp` 后 `check.sh` 全过（`OK host c++17 build / OK host c++17 run`），草图自检 `index_ok` 通过。

## 边界

- 只有当 POSIX `index()` 声明在该 TU 可见时才触发；但公共头无法保证消费者的包含顺序，按「会触发」处理。
- 与「libm 遮蔽 shim + using namespace 导致 call to 'X' is ambiguous」是同一根因族：裸名字撞 C 库全局符号（见 related）。

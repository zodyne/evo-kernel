---
id: global-delete-libm-float-overload-conflicts
type: lesson
status: validated
scope: global
domain: cpp-toolchain
tags: [libc++, math.h, using-declaration, delete-overload, clang, cpp17]
triggers:
  - "C→C++ 迁移里想用全局 `float sin(float) = delete;` 封死 libm 的 float 重载，编译报 declaration conflicts with target of using declaration already in scope"
  - "macOS/libc++ 上重声明 sin/cos 等数学函数报冲突，想弄清这个重载名是谁先引进来的"
  - "想用删除 float 重载的探针证明『float 实参会落到 float 版 libm』"
  - "设计 libm 遮蔽 / delete 守卫时，先确认该形状在全局作用域能不能编译"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-df02-7184-a4b7-4bc3acf0fc09
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [libcxx-math-h-global-using-aliases, using-declaration-conflicts-with-shim-in-namespace, falsifiable-probe-for-type-tightening]
---

# 全局 `float sin(float) = delete;` 在 macOS C++ 下编不过：libc++ 的 `<math.h>` 已用 using 声明把重载引进全局

## 主张

想用「在全局作用域写 `float sin(float) = delete;`」来封死 libm 的 float 重载（从而在 C→C++ 迁移中强制 double 路径），在 macOS/libc++ + clang 下直接编译失败：

```
<stdin>:2:7: error: declaration conflicts with target of using declaration already in scope
```

原因是 libc++ 的 `<math.h>` 已经用 `using std::__math::sin;` 这类 using 声明把含 float 版在内的整套数学重载引入未限定可见的作用域；此时再写同名同参数型别的声明属于 ill-formed，既不是“覆盖”也不是“加重载”。要在迁移审计里查 float 实参的落点，别再走全局 delete 探针这条路，改用调用点清单 / 产物符号表去确认真实重载解析。

## 为什么

using 声明把 `std::__math::sin` 这个名字引入当前作用域；同作用域随后再做与之冲突的同名声明（同参数型别表）时，C++ 判定 ill-formed（clang 诊断 `declaration conflicts with target of using declaration already in scope`），而不是把两个实体并进重载集。注意方向：既有条目 `using-declaration-conflicts-with-shim-in-namespace` 记录的是反向冲突（同作用域已有声明时再写 `using std::sin;`），本条是先有 using 声明、后写 `delete` 声明引发的冲突。

## 证据（切片命令 ↔ 结果，逐字；切片对长命令有截断）

```
$ cd /Users/zodyne/Dev/algommw-plus && printf '#include <math.h>\nfloat sin(float)=delete;\nint main(){ float x=0.5f; double d=sin(x); (void)d; }\n' | clang++ -std=c++17 -fsyntax-only -x c+（命令截断）
<stdin>:2:7: error: declaration conflicts with target of using declaration already in scope
     2 | float sin(float)=del（切片截断）
```

同一会话随后转向源码调用点清点与显式 `( double )` 实参核对，说明 delete-探针路线被放弃：

- `=== libm call sites in core/src (double-path candidates) ===      106 --- per file ---   27 core/src/dpu/doa/beam.c   16 …`
- `838:         Real_t xV     = sin( ( double ) xElDeg * xToRad );`

## 边界 / 反例

- 切片只验证了**全局作用域 + clang/libc++（macOS SDK）**这一个组合；在命名空间内做同名 shim / delete 是否可行不在本条证据内（见 related 各条），不要从本条推出「任何地方都不能 delete float 重载」。
- 报错来自 libc++ 的 using 声明机制；libstdc++/MSVC 的 `<math.h>` 实现不同，换平台要重新探针。
- 「编译失败」只否定这种写法，不等于「无法证明 float 实参的落点」——调用点清单与产物符号比对仍是可行路径。

## 失败信号（未来命中即该想起本条）

- 设计了一个全局 delete-guard 头，第一次编译就报 `declaration conflicts with target of using declaration already in scope`。
- 把该冲突误读成“自己的 shim 里已有同名声明”，去命名空间里找冲突源（全局 libc++ 头才是来源）。
- 拿删除重载的探针当“证据”却没先跑最小编译，铺开到整批后才集体失效。

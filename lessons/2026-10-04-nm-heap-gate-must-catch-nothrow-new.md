---
id: nm-heap-gate-must-catch-nothrow-new
type: lesson
status: candidate
scope: global
domain: verification
tags: [nm, 零分配, static-memory, nothrow, stable_sort, embedded]
triggers:
  - "用 nm -u 扫未定义符号做「无堆」构建门禁"
  - "门禁全绿但运行时观察到分配，怀疑漏检（失败信号）"
  - "核对无堆待检符号清单：operator new/delete 的各种重载"
  - "用了 std::stable_sort 等看似无分配的 std 算法"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [nm-u-blind-to-hardware-and-libcxx-math]
---

# nm -u 无堆门禁必须覆盖 nothrow operator new，否则 stable_sort 静默漏检

## 主张

用 `nm -u` 扫未定义符号做无堆门禁时，匹配清单必须覆盖 nothrow operator new（`__ZnwmRKSt9nothrow_t`）及 aligned 等变体；只匹配 `_Znwm`/`__Znwm` 会漏掉 `std::stable_sort` 这类内部走 nothrow new 分配临时缓冲的代码。

## 为什么

C++ 标准库算法/容器可以在实现里选 nothrow 或 aligned 分配路径，符号名与普通 `operator new` 不同，按普通 `_Znwm` 正则扫不到；这类分配在构建期不暴露，运行到该代码路径才发生。

## 证据（切片命令 ↔ 结果）

- `bash docs/probe/alloc/hidden.sh`（对已过门禁的代码再扫隐藏分配）输出：`stable_sort  heap: __ZdlPv __ZnwmRKSt9nothrow_t    guard: ...`，partition/merge 等同样命中 nothrow 版本——即「源码里没有 new，产物里却有分配」。
- `docs/probe/alloc/alloc_count.cpp` 的替换清单显式包含 `nothrow_new`、`aligned_new`、`new_array` 等 6 种形式，计数器与门禁按同一清单覆盖。
- `docs/05-roadmap-and-verification.md` §4 把「第 0 层 nm 检查」定为无堆验证的第一道闸门；本会话在同文件补上了 hidden.sh 这层（源码不可见分配的检查）。

## 边界

- `nm -u` 只看未定义符号，内联/编译器融合出来的分配或库内部分配要用反汇编、`nm` 全表或运行期计数器交叉验证（符号表盲区见 related）。
- 不同工具链的 mangling 前缀不同（macOS `_Znwm...` 与 ELF 平台去掉前导下划线），正则要写成 `^_?` 兼容两种。

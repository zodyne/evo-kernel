---
id: c-zero-init-braces-break-under-cxx17
type: lesson
status: candidate
scope: global
domain: porting
tags: [c, cpp17, aggregate-init, zero-init, enum, clang, migration]
triggers:
  - "把 C 源码/测试逐字搬进 C++17 工程后，某行 `T x = { 0 };` 编译报 cannot initialize / cannot narrow / no viable conversion"
  - "要做 C→C++17 兼容性扫描，提前找出所有 `= { 0 }` 零初始化站点"
  - "给聚合类型写零初始化，纠结 `= { 0 }` 与 `= {}` 的区别（首成员是 enum 或非标量时）"
  - "迁移时把 `{ 0 }` 改成 `{}` 后同一 TU 立刻编过，想确认这不是巧合"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-df02-7184-a4b7-4bc3acf0fc09
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [c-compound-literal-address-of-rejected-by-cxx17, algommw-plus-type-widths-for-offsetof]
---

# C 的万能零初始化 `T x = { 0 };` 在 C++17 下不万能：首成员不能由 int 0 初始化时直接编译失败，改用 `= {}`

## 主张

C 惯用的 `T x = { 0 };`（首个成员给 0、其余零初始化）在 C++17 下只在**首个成员可由 int 字面量 0 初始化**时才合法。若首成员是 enum（或任何不能从 `int` 收窄初始化的类型），clang 报 `cannot initialize …`（聚合初始化里 0 不能初始化该成员），换写成 `T x = {};` 即可编译。C→C++17 逐字迁移前，应把 `= { 0 }` 当作独立扫描类目，而不是默认它“反正是零初始化”。

## 为什么

C 的 `{ 0 }` 是“括号内给首成员 0，其余成员零初始化”的通用写法，语言允许 int 初始化任意标量；C++ 的列表初始化要做逐成员的合法性判断：0 必须能初始化首成员。enum 没有 int→enum 的隐式转换（C++ 禁止该方向的收窄），于是整个聚合初始化失败；`{}` 走 value-initialization，enum 首成员取 0 值（首个枚举量），语义等价且合法。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- 原样编译报错：`for t in tests/integration/test_end_to_end.c tests/unit/test_doppler_ddm.c tests/unit/test_doa_scan.c; do clang++ -x c++ -std=c++17 -fsyntax-only …`
  → `tests/integration/test_end_to_end.c:26:28: error: cannot initialize …`（切片截断）。
- 第 26 行内容由独立 grep 定位：`26:    ChainCfg_t xConfig = { 0 };` —— 报错的第 28 列正是 `0`（同一行还有 `69: Tracks_t xTracks = { 0 };`）。
- 打补丁后编过：`sed '26s/ChainCfg_t xConfig = { 0 };/ChainCfg_t xConfig = {};/' tests/integration/test_end_to_end.c | clang++ -x c++ … -fsyntax-only`
  → `=== (empty above = compiles) ===`（与未打补丁版对照，唯一改动就是把 `{ 0 }` 换成 `{}`）。
- 会话自己的扫描命令把这类站点标注为「first-member enum risk」：`grep -rnE '= *\{ *0 *\}' tests core | …`
  → 命中 `tests/CMakeLists.txt:8:#   test_end_to_end.c:26   ChainCfg_t xConfig = { 0 };` —— 仓库把该行作为已知 C-only 阻塞点记在案。

## 边界 / 反例

- 本条的机制证据只覆盖「首成员不可由 0 初始化」这一形态（会话标注为 enum 风险）；`ChainCfg_t` 首成员的确切类型切片未直接展示，故主张限定在「不能由 int 0 初始化的首成员」这一语言判据上，不扩写成“所有 `{ 0 }` 都不过”。
- `{}` 与 `{ 0 }` 对纯标量 POD 等效，但对含用户构造函数的非聚合类型本就不通用——本条针对 C 聚合体迁移。
- 反向边界：首成员是 `int`/`unsigned` 等标量时 `{ 0 }` 在 C++17 下完全合法，不必也无须全库改写。

## 失败信号（未来命中即该想起本条）

- C→C++ 迁移后编译错误正好落在 `= { 0 };` 的花括号/`0` 列上。
- 全树 `= { 0 }` 扫描的命中清单没有被当成独立修复批次，被逐条手改或误判为别的问题。
- 把该错误误诊为“缺 include / 结构体没定义”，而同一 TU 去掉 `{ 0 }` 就编过。

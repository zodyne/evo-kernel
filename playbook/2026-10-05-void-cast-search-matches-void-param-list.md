---
id: void-cast-search-matches-void-param-list
type: lesson
status: validated
scope: global
domain: c-style
tags: [c, regex, ripgrep, audit, void-cast, attribution]
triggers:
  - '审计「某函数返回值被 (void) 忽略」或统计被忽略的返回值'
  - '用 rg "\( void \)" / "\( *void *\)" 在 C 源码里搜强制转换 / 忽略表达式'
  - '命中清单首条是 static ... fn( void ) 这样的 void 参数列表（失败信号：把它当成被忽略的返回值）'
  - '文档或报告断言「符号 X 在 file:line 被 (void) 忽略」，要核对那一行操作数是谁'
  - '拿文本模式的命中行反推调用点或给符号归属（失败信号）'
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-e429-7475-af70-369e42efea69
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [static-audit-regex-must-pin-function-signature, located-quote-claims-must-be-grepped-in-source]
---

# `( void )` 文本命中区分不了「忽略返回值」与「void 参数列表」

**主张**：用 `rg '\( void \)'`（或更宽的 `\( *void *\)|\(void\)`）审计 C 代码里「被 `(void)` 忽略的返回值」时，正文里的 `( void )` 有两种来源：调用语句里的 cast（`( void ) f( ... );`），以及函数签名里的空参数列表（`static uint32_t prvFindFree( void )`）。两者文本完全相同，模式本身无法区分。因此：

1. 命中清单不能直接当「被忽略的返回值」清单 —— 首条命中可能就是一个函数定义；
2. 不能用某条 `( void )` 命中行给符号归属 —— 「符号 X 在 file:line 被忽略」必须按 X 的函数名全仓 grep 找到调用点，再看那一行的 `( void )` 操作数是不是 X。

**为什么**：`( void )` 是子串级模式，丢掉了它在行内承担的语法角色（cast 前缀 vs 参数列表）。行形态上两者本来可分：被忽略的表达式形如 `( void ) <obj>( ... );`，参数列表形如 `<ret> <fn>( void )`（`( void )` 前紧跟函数名、整体已在签名中）；但模式命中里不含这层信息，只有回到行内 / 符号级才能判。函数命名审计（如 `prv` 前缀）只约束函数，签名行恰恰是最容易被误收的一类。

**证据（session:01a0b3e6-e429，切片命令 ↔ 结果）**：

- 宽模式（`rg -n '\( *void *\)|\(void\)'`，在 `../algommw`）：
  `core/src/dpu/track/track.c:207:static uint32_t prvFindFree( void )` 与 `core/src/dpu/track/track.c:562:        ( void ) eTrac…`
  —— 同一次搜索里既有参数列表（:207）也有真忽略表达式（:562）。
- 收窄成「精确」模式（`rg -n '\( void \)'`）后，`track.c:207` 仍是首条命中
  （`=== exact: rg -n '\( void \)' track.c unit.c === core/src/dpu/track/track.c:207:static uint32_t prvFindFree( void )`）—— 加空格限定排不掉它。
- 同一模式在重写仓 `algommw-plus` 结果一致（`core/src/dpu/track/track.c:207:…`）。
- 同一切片里，PLAN.md:159 断言「`bMat4Inv` 在 `track.c:562` 被 `(void)` 忽略——保持忽略」，而 `track.c:562` 的 `( void )` 操作数文本以 `eTrac…` 开头；`bMat4Inv` 在仓内命中 `core/src/math/matrix.c:64`（定义）等位置。这是「模式命中行 ≠ 符号归属」的现场用例：核对「某符号被忽略」时，符号名命中和 `( void )` 命中要分开取、再求交。
- 诚实标注：切片把每条结果截断到约 100 字，上面的命中集合不完整；但「:207 在宽/窄两版模式里都出现」这一点不依赖被截断部分。

**边界 / 反例**：

- 不要反向过度：`( void )` 命中里确实混着真忽略点；本条不是说「看到 `( void )` 都不可信」，而是「模式只用来枚举候选，归属要按符号名 + 行形态另做一步」。
- 若项目约定签名一律写 `fn(void)`（无空格）而忽略一律写 `( void )`，当前模式恰好可分 —— 靠的是格式约定而非语义；一次格式化（clang-format）就会失效，别把这种巧合当判据。
- 注释 / 字符串里的 `( void )` 同样会入集；这与参数列表误收是两类噪声，先各自排除再数。
- `file:line` 型断言本身还会随编辑漂移；符号名比行号稳，定位以符号名为主。

**失败信号（未来命中即该想起本条）**：

- 「被忽略的返回值」统计 / 报告里出现 `static … fn( void )` 这类函数定义行。
- 写「某符号在 file:line 被 (void) 忽略」时，只给出 `( void )` 的模式命中，没有该符号名自己的全仓命中。
- 拿 `rg '\( void \)'` 的命中条数直接当「忽略点个数」下结论。

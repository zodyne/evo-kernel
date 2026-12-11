---
id: c-vs-cpp-libc-fortify-symbol-drift
type: lesson
status: validated
scope: global
domain: cpp-toolchain
tags: [c-to-cpp, libc, fortify, nm, symbol-table, per-tu, audit]
triggers:
  - "切 C++17 后逐 TU 比对未定义符号表，只用 libm 名字表（sin/cos/sqrt）出符号差异面"
  - "准备声称『C 与 C++ 双模式只差数学库符号』或『只有 N/25 个 TU 不一致』（失败信号：libc 符号也漂移）"
  - "同一 .c 的 C 与 C++ 产物 nm -u 里出现 ___memset_chk / ___snprintf_chk 与 _memset / _snprintf 对不上（失败信号）"
  - "复核 PLAN/报告里按 libm 过滤器算出的逐 TU 符号差异数字"
  - "要把『C→C++ 移植的符号漂移只发生在 math TU』写进审计/验收结论"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3cd-9e46-7184-a4b7-4bcca36f906f
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [cpp-mode-libm-symbol-diff-per-tu, libm-call-audit-via-artifact-symbols, nm-u-blind-to-hardware-and-libcxx-math]
---

**主张**：同一份 `.c` 分别用 C 与 C++ 模式编译后，逐 TU 比对未定义符号表时漂移**不限于 libm**——`core/src/chain/chain.c`（无数学调用）的 C 侧引用 fortify 变体 `___memset_chk` / `___snprintf_chk`，C++ 侧引用普通版 `_memset` / `_snprintf`；因此只用 libm 名字表（sin/cos/sqrt…）筛出来的「符号差异面」是不完整口径，会把非 math TU 的 libc 层漂移排除在外。

**为什么**：`nm -u` 看到的是两侧各自实际引用的未定义符号集；C 与 C++ 两种编译模式对同一处 libc 调用可能选到不同的符号实现（fortify `_chk` 变体 vs 普通符号，或其中一侧被内联掉），这一层变化与源文件里有没有数学调用无关。审计若先按 libm 名单过滤再数 DIFF 的 TU 数，chain.c 这类差异根本不会进入清单。

**证据（切片命令 ↔ 结果逐字）**：

1. 逐 TU 对比循环（命令尾部在切片中被截断，只能看到建目录 `cm`/`cpm` 与遍历 `find core/src -name '*.c'`）：
   `$ cd /tmp/av && R=/Users/zodyne/Dev/algommw-plus; rm -rf cm cpm; mkdir -p cm cpm; n=0; diffcount=0; for f in $(cd $R && find core/src -name '*.c' | sort`
   ↳ `DIFF core/src/chain/chain.c :: 1,2d0 < ___memset_chk < ___snprintf_chk 33a32,33 > _memset > _snprintf  DIFF core/src/cha…`
   —— diff 的 `<` 侧（目录名 `cm` 即 C 侧）是 `___memset_chk`/`___snprintf_chk`，`>` 侧（`cpm`，C++ 侧）是 `_memset`/`_snprintf`；同一循环后面还有别的 DIFF（切片截断）。
2. 同会话的逐 TU **libm** 符号表只报出 1 个 TU 差异：`[-O0] MATHDIFF core/src/dpu/doa/music.c :: C=[_cos _sin ] C++=[_cosf _sinf ] [-O0] math-diff TUs=1 [-O3] …`。
   —— 若只引用「libm TUs=1」当符号差异面，chain.c 的这次 DIFF 会被漏掉：至少 2 个 TU 在符号层不同（一个 math、一个 libc）。

**反例 / 边界**：

- 方向（C 侧 `_chk`、C++ 侧普通符号）按循环里的目录命名 `cm`/`cpm` 与 diff 的 `<`/`>` 语义推断；切片未保留循环体内的编译命令与 flags，无法从切片证实两侧 flag 完全一致（同会话的 libm 循环锁了同一 `-O` 档，对象对比循环的命令被截断）。
- `___memset_chk` 与 `_memset`、`___snprintf_chk` 与 `_snprintf` 语义等价，这一层漂移**不威胁数值/行为等价**；它威胁的是「符号差异只发生在 math TU」这类**审计口径**结论，不要拿它当数值不等价的证据。
- fortify 变体的命名与出现条件跟工具链/平台绑定（本例为 macOS + Apple clang）；glibc 下 `_FORTIFY_SOURCE` 给出的 `__*_chk` 形态与默认开关可能不同，换环境要重跑。
- 本条不推翻 `cpp-mode-libm-symbol-diff-per-tu`，只限定它：那条给的是按 libm 名字表定位**数学**漂移的方法，不能代表全部符号漂移面。

**失败信号（未来命中即该想起本条）**：

- 报告写「C/C++ 双模式符号差异只有 music.c（1/25 TU）」，而取数命令只过滤了 libm 名字。
- 逐 TU 对比脚本把所有非数学符号差异当噪声剔除，再宣称差异面已收敛。
- 用「libm 符号集相同」或「对象文件不逐字节相同」单向推断数值路径等价/不等价。

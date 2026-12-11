---
id: cpp17-hardware-math-identical-across-modes
type: lesson
status: validated
scope: global
domain: cpp-toolchain
tags: [libm, cpp17, c99, fsqrt, disassembly, bit-exact, porting]
triggers:
  - "C→C++17 移植审计：想用同一段代码的 C/C++ 双模式汇编对比来判『数值路径没变』"
  - "双模式汇编在 float sqrt/fabs 上逐行相同，准备据此放行整个 TU / 整库（失败信号）"
  - "libm 依赖对账：要区分硬件指令型数学调用（fsqrt）与会落到不同 libm 符号的调用（sin/cos → ___sincos_stret）"
  - "逐 TU 符号表比对显示两侧相同或不同，想用汇编/对象文件对比去补强或推翻结论"
  - "验收报告只引用『汇编相同』就宣称 C/C++ 数值等价（失败信号）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-debf-7184-a4b7-4bc0472239c0
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [cpp-mode-libm-symbol-diff-per-tu, nm-u-blind-to-hardware-and-libcxx-math, mmw-cpp17-port-golden-equivalence]
---

# 主张

在 arm64 clang 上，含 float `sqrt`/`fabs` 的同一段代码按 C 与 C++ 两种模式分别编译，汇编中对应行**完全相同**（都是 `fsqrt s0, s0` / `fabs s0, s0`）：硬件指令型数学调用不会产生 C/C++ 模式差异。因此用「双模式汇编对比」判定 C→C++17 是否改变数值路径，对这类调用没有分辨力，只会得到假阴性；有分辨力的是**逐 TU 的 libm 符号表**——同一份 `libm_gate` 输出里 `music.c` 的 sin/cos 在两侧就落到不同符号（`___sincos_stret`）。

# 为什么

C 与 C++ 模式下，float 参数的开方/取绝对值在 Apple arm64 上被 clang 直接降为硬件指令，不经过任何 libm 符号；汇编自然逐行相同。真正会按编译模式改变的是调用解析到的 libm 符号（如 `sin`/`cos` → `_sin`/`_cosf`/`___sincos_stret`），这只能从符号表看出来。把「汇编相同」当成「整条数值路径没变」的证明，会把符号层的差异放过去。

# 证据（切片命令 ↔ 结果，逐字；切片对长命令/长输出有截断）

1. 双模式探针（命令尾部截断）：
   `$ cd /Users/zodyne/Dev/algommw-plus && cat > /dev/null <<'EOF'` / `EOF` / `printf '#include <math.h>\nextern float A[4];\nfloat f(float t){ return (float)sqrt((`
   → `↳ 11:	fsqrt	s0, s0 20:	fabs	s0, s0 === C++ === 11:	fsqrt	s0, s0 20:	fabs	s0, s0`
   —— 两段汇编的对应行同为 `fsqrt` / `fabs`。
2. 同会话对照（libm 闸门）：
   `$ ... bash tools/libm_gate.sh build 2>&1 | tail -30`
   → `↳ == A. per-TU C vs C++ math symbol sets ==   DIFF core/src/dpu/doa/music.c        1,2c1,2        < ___sincos_stret`
   —— 同一仓库里 `music.c` 的 C/C++ 符号表存在差异，差异行出现 `___sincos_stret`。

# 反例 / 边界

- 本机为 Apple arm64 + clang（会话中另一条同类探针的 C 侧 flags 可见为 `clang -x c -std=c99 -O3 -ffp-contract=off`；本条探针两侧的完整 flags 切片未回显，x86/glibc/libstdc++ 未验证）。
- 只实测了 float `sqrt`/`fabs` 这一对；会落到 libm 符号的调用（sin/cos 等）不在「汇编相同」的结论范围内。
- `DIFF` 行只显示了 diff 的 `<` 侧符号 `___sincos_stret`，C++ 侧符号在切片中被截断；不能说成「已定位到具体替换符号」。
- 「该探针表达式汇编相同」不等于整个 TU/整库汇编相同，也不等于数值等价；逐位端到端对拍仍是最终闸门。

# 失败信号（未来命中即该想起本条）

- 审计/验收里用同一表达式的 C/C++ 汇编相同，推出「切 C++17 没改数值路径」。
- 排查 C→C++ 数值差异时先看汇编，发现硬件数学指令相同就停止，没有再做逐 TU 符号表比对。
- 报告把 `fsqrt` 这类硬件指令列进「libm 依赖差异清单」，或反过来因为汇编相同而漏掉 `___sincos_stret` 一类符号差异。

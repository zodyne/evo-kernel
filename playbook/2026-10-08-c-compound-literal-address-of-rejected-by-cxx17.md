---
id: c-compound-literal-address-of-rejected-by-cxx17
type: lesson
status: validated
scope: global
domain: porting
tags: [c, cpp17, compound-literal, clang, syntax-only, migration]
triggers:
  - "把 C 源码/测试逐字搬进 C++17 工程后编译失败，报 taking the address of a temporary object"
  - "C 代码里出现 &(struct){...} 这类复合字面量取址，判断它在 C++ 下还能不能编译"
  - "C→C++ 迁移里决定某个 .c 该保留 C 编译器还是改写成 C++"
  - "要对一批 .c 做 C++17 兼容性扫描（clang++ -x c++ -std=c++17 -fsyntax-only）"
  - "compile_commands.json 里部分测试 TU 仍用 /usr/bin/cc + gnu99 编译（失败信号：与『全量按 C++17 编译』的宣称不符）"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8d3d-7475-af70-368626dd1ff0
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [c11-static-assert-warns-under-cpp-pedantic, mmw-cpp17-port-golden-equivalence, cmake-project-languages-must-list-cxx]
---

# C 复合字面量取址 `&(T){...}` 在 C++17 下是硬错误，不是可调选项的风格问题

## 主张

C99 复合字面量**取址**写法 `&(T){...}` 在 C++（clang++ -std=c++17）下直接编译失败：
`error: taking the address of a temporary object of type 'S'`。把含这类写法的 `.c` 逐字搬进
C++17 仓库时，不能靠加编译选项绕过——该 TU 要么保留 C 编译器（实测 `/usr/bin/cc -std=gnu99`），
要么改写为「先建命名临时变量、再取它的地址」。

检测方法（本会话实际做法）：`clang++ -x c++ -std=c++17 -fsyntax-only` 逐个 `.c` 扫描得到
OK/FAIL 清单，再解析 `build/compile_commands.json` 看每个 TU 实际用的编译器与语言标准。

## 为什么

C++ 标准里没有复合字面量，`(T){...}` 在 C++ 下最多是编译器扩展；而它的**取址**
在 clang 下被判定为「取临时对象地址」的硬错误。这个结论来自一个不依赖 CMake/测试套件的
最小探针（`/tmp/probe_cl.cpp`），所以「编译不过」不是构建配置问题，是源文件语言归属问题。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- 最小探针（C-only 惯用法）：
  `$ cd /tmp && cat > probe_cl.cpp <<'EOF' … struct S { int a; }; void f(const S*); void g() { f(&(S){0}); } EOF … clang++ -x c++ -std=c++17 …`
  → `probe_cl.cpp:3:14: error: taking the address of a temporary object of type 'S' [-Waddress-of-tem…`（切片截断）
- 同一模式在测试代码里复现：`### test_doppler_ddm.c full:` →
  `tests/unit/test_doppler_ddm.c:130:53: error: cannot initialize a member subobject of type '…`（切片截断）
- 全测试集 C++17 兼容扫描：`for f in $(find tests -name '*.c' | sort); do out=$(clang++ -x c++ -std=c++17 -fsyntax-only -Icore/include -Icore…)`
  → `=== OK tests/integration/test_doa_beam.c === OK tests/integration/test_doa_dml.c === FAIL tests/integration/test_end_to_…`（切片截断）
- 实际编译语言分布：`test TU count: 24 C-compiled: 3     ('tests/unit/test_doppler_ddm.c', 'gnu99', '/usr/bin/cc')     ('tests/unit/test_doa_…`（切片截断）
- 仓库自己已写明这是有意为之：顶层 `CMakeLists.txt` 里 `project(algommw_plus C CXX)` 旁的注释
  `# C 只为 P0 阶段 3 个含 C-only 惯用法的测试 TU 服务(见 tests/CMakeLis…`（切片截断）

## 边界 / 反例

- 本条只验证了 clang（本机 `Apple clang version 17.0.0`）对 **取址形态** `&(S){0}` 的行为；
  不带取址的 `(S){0}`、以及 GCC/G++ 下的行为，切片没有证据，不在主张范围内。
- `test_doppler_ddm.c:130:53` 报的是 `cannot initialize a member subobject`，与探针的
  `taking the address of a temporary` 不是同一句错误；它只证明该 TU 存在 C-only 惯用法，
  不能据此断言第 130 行就是复合字面量取址。
- 「保留 C 编译」是工程选择而非唯一解；改写为命名临时变量也能过 C++，但会动到被要求
  「逐字搬入」的源文件，取舍要回到迁移约束。

## 失败信号（未来命中即该想起本条）

- 迁移后编译报 `taking the address of a temporary object of type`，而源文件在旧 C 仓库一直编得过。
- `compile_commands.json` 里出现 `cc … -std=gnu99` 的 TU，却被报告/文档笼统写成「全量按 C++17 编译」。
- 有人提议「把 `-std=c++17` 换成 `-std=gnu++17` 就能过」：对本条的错误形态无效（它不是语言扩展警告）。

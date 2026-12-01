---
id: header-const-reference-multiple-definition
type: lesson
status: candidate
scope: global
domain: cpp-linkage
tags: [cpp, inline, linkage, odr, header, multiple-definition]
triggers:
  - "共享测试头里定义查找表或表引用，被多个 .cpp 同时包含"
  - "链接期报 duplicate symbol / multiple definition，符号来自头文件里的 const 引用"
  - "往同一个可执行目标里加第二个 .cpp 后突然出现 ld 重复符号"
  - "纠结头文件里的具名常量该写 inline、static 还是不写"
  - "把查表数据从 .cpp 挪进头文件，想让多个测试文件共用"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:ba506484-4a08-4a57-8ae7-72030f4d5ec6
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
related: [inline-constexpr-header-still-needs-include-guard]
---

# 头文件里定义 `const T&` 不是 const 对象，没有内部链接，多 TU 包含就重复定义

**主张**：命名空间作用域的 `const std::vector<double> &xRefRho2Table = ...;` 是一个**引用**，不是 const 对象——`const` 修饰的是被引用的类型，引用本身没有 const 资格也没有内部链接。把它写进测试侧共享头（`tests/sil/sil_golden.h`）后，两个 TU（`test_sil_platform.cpp` 与 `test_sil_refmode.cpp`）各留一份定义，链接期就是 multiple definition。解法是给头里的这个定义加 `inline`（C++17 inline variable），而不是加 `static` 或把它挪走。

**为什么**：`const` 整型/对象在命名空间作用域默认内部链接，这条经验被误推给了「const 引用」。引用不适用该规则，所以头文件里每个包含者都产生一次外部链接定义。`inline` 让链接器把它们合并成一份，且保留单一地址语义。

**证据（切片命令 ↔ 结果）**：
- 加第二个 TU 后，连续两次构建都只挑链接类信息看：`cmake --build --preset host-debug --target mmw_sil_tests 2>&1 | grep -E "duplicate|ld:|Undefined|symbol" | head -8`。
- 随后的修复命令：`sed -i '' 's/^        const std::vector<double> &xRefRho2Table/        inline const std::vector<double> \&xRefRho2Table/' tests/sil/sil_golden.h`——把同一张表从「命名空间作用域的 const 引用」改成 `inline` 定义。
- 该头确实被两个 TU 共享：CMakeLists 第 150 行 `add_executable( mmw_sil_tests tests/sil/test_sil_platform.cpp tests/sil/test_sil_refmode.cpp )`。

**边界 / 反例**：
- 切片只留下「排查链接符号」和「改成 inline」两条命令，**没有留下链接器原文**，故本条按人的判断标 `human`，不是 `command`。入库前建议补一次 `-Wl,--allow-multiple-definition` 关闭/打开对照，或抓一次 `duplicate symbol` 原文。
- 反例：`const double xK = ...;`、`const std::array<double,N> xTab = {...};` 这类**对象**在命名空间作用域有内部链接，多 TU 包含不会报重复定义（代价是每 TU 一份副本）。
- 只在类内 `static constexpr` 或函数内 `static` 时，问题形态完全不同，不要套用本条。

**失败信号**：往同一 gtest 目标里加了第二个 .cpp，构建突然报重复符号，而「新增代码」看起来只是测试；符号名与某个头里的 `const ... &` 表名一致。

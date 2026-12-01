---
id: cmake-inner-configure-explicit-generator
type: lesson
status: candidate
scope: global
domain: build-system
tags: [cmake, generator, windows, visual-studio, toolchain, cross-platform]
triggers:
  - "CMake 编排里的内层/子构建执行 cmake -S <src> -B <build> 不指定 -G，还要支持 Windows 原生"
  - "Windows 上子构建突然要求 MSVC / 用到了 Visual Studio 生成器，与设定的 MinGW/自定义工具链不兼容（失败信号）"
  - "同一套编排在 Linux/Docker 正常，Windows 原生 configure 选错生成器"
  - "审查跨平台 CMake 工程：外层 configure 指定了生成器，内层调用有没有跟上"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:d38c7bfb-ed0e-4021-88aa-3776207f28b4
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
---

# 内层 configure 必须显式 `-G`，否则 Windows 会落到 Visual Studio 生成器

**主张**：CMake 编排层里再调用 `cmake -S <src> -B <build>` 做子构建时，要显式传 `-G <generator>`；不指定生成器时，Windows 原生会默认选中 Multi-Config 的 Visual Studio 生成器，它要求 MSVC 那一套，与工程设定的工具链不兼容。本会话给内层 configure 补生成器选项后提交 `2321bda 子构建补生成器选项（Windows 原生必须指定，否则会选到 VS 生成器）`。

**为什么**：外层 configure 的生成器不会自动传播给内层 `cmake -S/-B` 调用；Docker/Linux 上默认是 Unix Makefiles/Ninja，问题被掩盖，只有 Windows 原生才暴露为「工具链/编译器对不上」。

**证据（本会话命令 ↔ 结果逐字）**：
- 提交记录（切片）：`exit=0 2321bda 子构建补生成器选项（Windows 原生必须指定，否则会选到 VS 生成器）`；提交正文（切片截断）：「内层 configure 之前没有 -G，Windows 上会落到 Visual Studio 生成器，而它要求 MSVC 那一套，与 ...」。
- 该提交属于本会话 CMake 跨平台构建链（`cmake/Afm761Backend.cmake` 等文件在写/改文件清单内）。

**边界 / 反例**：
- 本条依据提交信息与实现取舍（verified_by: human），本会话未在 Windows 上实跑对照；换机验证时以 Windows 原生 configure 实际选中的生成器为准。
- 如果内层本来就用 Visual Studio 生成器，可以不传 `-G`；关键是显式声明，而不是任由平台默认值决定。

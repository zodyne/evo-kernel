---
id: symbol-gate-filters-third-party-gui-libs
type: lesson
status: candidate
scope: project:libmmw
domain: build-systems
tags: [symbol-gate, no-heap, no-exceptions, no-rtti, third-party-lib, gui]
triggers:
  - "评估把现代 GUI/绘图库（Qt/GLFW/ImGui 等）链进 C++11 嵌入式核心"
  - "仓库里存在 tools/check_symbols.sh 这类 nm 未定义符号门禁，候选库依赖堆分配/异常/RTTI"
  - "选型只看库的特性表/API，没核对它的链接期符号依赖（失败信号：编译过了，链接或门禁才报 operator new / __cxa_throw）"
  - "要给雷达核心加可视化后端，纠结『同进程链库』还是『独立宿主程序读数据黑板』"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:47388cbd-d681-4337-8789-73e3948277ba
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [nm-heap-gate-must-catch-nothrow-new, compile-commands-per-tu-flag-audit]
---

# 选 GUI/绘图库前先读符号门禁：它按未定义符号拒堆分配/异常/RTTI

**主张**：在这类 C++11 雷达库里评估「能否接入现代 UI/绘图库」时，第一道筛子是仓库的符号门禁脚本，而不是库的 API 或语言标准。libmmw 的 `tools/check_symbols.sh` 自述：*「检查目标文件的未定义符号, 拒绝堆分配 / 异常 / RTTI 依赖」*（用法段：`tools/check_symbols.sh ...`）。候选库只要把 `operator new`、`__cxa_throw`、`__dynamic_cast` 之类的未定义符号带进被检目标，特性再合适也会在链接/门禁阶段被否。

**为什么**：这是产物符号层的否决，发生在编译成功之后——所以「C++11 能不能写出现代 UI」和「这个库能不能进这个二进制」是两个独立问题；后者只能靠读门禁脚本 + 看候选库的 `nm -u` 依赖面回答。它也直接决定架构分叉：库过不了门禁，就只能放到不受门禁约束的宿主程序里，通过既有数据边界（`include/mmw/core/containers.h` 的 `FrameData_t` 帧黑板视图）取数。

**边界/反例**：门禁只覆盖被它检查的目标；host/工具类 target 若未接入该脚本则不受限——本切片只看到脚本本身，**没有**看到 CMake 里 target 的接线，用之前须自行确认覆盖范围。另：门禁漏检是已知问题（见 `related` 里 nm 门禁的 nothrow new 教训），脚本全绿不等于真无堆。

**证据**：session `47388cbd-d681-4337-8789-73e3948277ba` 切片中 `cat tools/check_symbols.sh` 的输出（脚本头注释原文如上）；同切片后续 `sed -n '1,120p' include/mmw/core/containers.h` 显示 `FrameData_t` 为帧数据黑板视图与聚合体。

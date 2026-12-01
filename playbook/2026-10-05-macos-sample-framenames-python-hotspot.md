---
id: macos-sample-framenames-python-hotspot
type: playbook
status: validated
scope: global
domain: python
tags: [macos, sample, profiling, python, cpu, numpy, openmp, forensics]
triggers:
  - "一个 python 进程 CPU 接近 100%、想知道它在算什么（是真在算还是死循环/忙等）"
  - "本机没有 py-spy，却要 profile 一个已经在跑的进程（失败信号：which py-spy 为空、exit 1）"
  - "top/ps 只给出 %CPU 与线程数，看不出热点在哪个库"
  - "采样输出里出现 libBLAS.dylib / libomp.dylib 帧，想据此定性这个进程在做什么"
  - "要拿采样证据判断「进程还在推进」而不是卡死"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e17ce4a9-4862-4ecc-ac4a-b67f2682237a
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [faulthandler-dump-traceback-later-hang, harness-slowness-attribute-via-child-cpu-time]
---

# macOS 无 py-spy 时，`sample <pid> N -file` + framenames 直方图给 python 进程定性

**主张**：macOS 自带 `sample`，可对**已经在跑**的进程做 N 秒采样并落成文本文件；对该文件抓 `(in <库/符号>)` 片段做直方图，就能判断这个 python 进程在算什么。本切片实测：`112 (in Python)、73 (in libBLAS.dylib)、34 (in libomp.dylib)、30 (in libsystem_malloc.dylib)` → 时间花在 BLAS + OpenMP 的数值计算上，不是卡死。

**步骤（本会话实际执行）**：
1. 先确认有没有更好的工具：`which py-spy; ls /opt/homebrew/bin/py-spy` → 都没有（`✗ Exit code 1  py-spy not found`，2026-09-22 本机状态）。
2. `cd <该进程所在会话的 scratchpad> && sample <pid> 3 -file <out>.txt >/dev/null`（切片里命令尾部被截断；采样文件落在该 scratchpad，`ablate4_sample.txt`）。
3. 在采样文件上抓调用图与帧名：本会话先 grep 出 `Call graph:` / `2534 Thread_3221208: Main Thread … + 2534 start (in dyld)` 这类行，再抓 `(in X)` 片段并按出现次数排序，得到 `=== python framenames ===` 直方图（切片把该 grep 的正则截断了，重跑用等价写法：抓 `(in [^)]+)` 再 `sort | uniq -c | sort -rn`）。

**为什么**：`sample` 的计数单位是「栈帧落在哪个模块」，所以它直接回答「时间花在哪」，比 `%CPU=100%` 这种单一刻度更能区分数值计算、忙等与死锁；而 `sample` 是系统自带（无需安装/无需 root 采样自己的进程），在 py-spy 缺席时是唯一可用的在线采样器。

**证据（本会话切片，命令 ↔ 结果）**：
- `which py-spy; ls /opt/homebrew/bin/py-spy 2>/dev/null; …` → `✗ Exit code 1  py-spy not found`。
- `sample 80207 3 -file ablate4_sample.txt >/dev/null` → `23:Call graph: 24-    2534 Thread_3221208: Main Thread   DispatchQueue_<multiple> 25-    + 2534 start  (in dyld) …`（采样文件可读、有调用图与线程样本数）。
- `grep -oE "…"` → `=== python framenames === 112 (in Python)   73 (in libBLAS.dylib)   34 (in libomp.dylib)   30 (in libsystem_malloc.dylib) …`。

**边界 / 反例**：
- 切片里抓帧名的那条 `grep -oE` 正则被截断，不能照抄；重跑按「抓 `(in X)` 计数」的等价写法。
- 帧名直方图只说明**时间花在哪个库**，不给 Python 行号 / 函数级归因；要行号仍需 py-spy，或在代码侧 faulthandler / 手工计时（见 related）。
- 「py-spy 未安装」是 2026-09-22 的本机状态，不是永久事实；装了 py-spy 应优先用它拿 Python 栈。
- 本切片没做对照（例如先采样一次再让进程退出后比对结论），「采样 → 定性」的链条只在本会话走通一次。

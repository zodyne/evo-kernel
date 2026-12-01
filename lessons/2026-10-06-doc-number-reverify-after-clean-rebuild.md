---
id: doc-number-reverify-after-clean-rebuild
type: lesson
status: candidate
scope: global
domain: verification
tags: [clean-first, stale-artifacts, mtime, cmake, conformance-audit]
triggers:
  - "复现/审计文档里 CMake 构建 + ctest 的 N/N passed 数字"
  - "build/ 目录 mtime 早于本次审计时间（失败信号：绿可能来自旧产物）"
  - "文档声称某构建闸门通过，要证明绿来自本次源码"
  - "接手别人留下的 build/ 目录，准备直接 ctest --test-dir build"
  - "审计报告要写『re-ran from scratch』之前"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8cb7-7475-af70-3683cc633ae5
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [doc-selfreported-counts-drift, doc-metric-command-artifact-target-mismatch]
---

# 复现构建/测试类文档数字：先 --clean-first 重建并用 mtime 把绿锚到本次产物

## 主张

复现文档自述的「构建成功 + ctest N/N passed」类数字时，不能直接在现成的 `build/` 上跑：现有目录可能是更早构建的产物（本会话 `build/` 停在 12:47，而审计发生在 17:34）。正确顺序是 `cmake --build build --clean-first` → `stat -f '%Sm %N' <产物>` 核对 mtime 落在本次运行窗口 → 再采信测试/闸门结果。这样绿（或红）才可归因到当前源码，而不是不可追溯的旧产物。

## 为什么

测试命令本身不告诉你它跑的是哪份二进制；`ctest --test-dir build` 在旧 build/ 上一样会打 `100% tests passed`。文档数字漂移（related 的 `doc-selfreported-counts-drift`）管的是“数不对”，本条是它的前置：数是从哪份产物读出来的。把重建与 mtime 核对写进流程，审计结论写“re-ran from scratch”才有依据。

## 证据（本会话切片，命令 ↔ 结果逐字）

- 审计开始时 `build/` 是旧产物：`ls -la build/ …` ↳ `total 144 drwxr-xr-x@ 15 zodyne staff 480 Sep 18 12:47 .`。
- 审计时刻：`date …` ↳ `Fri Sep 18 17:34:04 CST 2026`。
- 先 clean-first 重建再验：`time (cmake -S . -B build … && cmake --build build --clean-first -j …)` ↳ `real 0m2.804s … rc=0`。
- 产物 mtime 被显式核对后才跑测试：`stat -f '%Sm %N' build/core/libcore.a build/tools/parity/parity && echo "=== CTEST ===" && time ctest --test-dir …` ↳ `Sep 18 17:34:09 2026 build/core/libcore.a` / `Sep 18 17:34:11 2026 build/tools/parity/parity` / `=== CTEST === 14/24 …`。
- 末条 assistant 总结该口径：`I re-ran the entire P0 acceptance surface from scratch (clean-first rebuild) …`。

## 边界 / 反例

- 针对“构建/测试通过”类数字；性能/基准数字受冷热缓存影响，clean-first 后若要和文档历史值比，需保证两侧同口径。
- 如果仓库文档写明了复现构建命令，应先照文档命令执行，再用 mtime 判产物是否本次生成；本条的硬判据是 mtime，而不是某种构建姿势。
- 只做增量 `cmake --build build` 也可能把产物更新到本次，但它依赖依赖图正确；clean-first 是更省心的下界做法，本会话实测代价约 2.8s。

## 失败信号（未来命中即该想起本条）

- 审计报告写“重跑通过”，但 `build/` 或关键产物的 mtime 早于本次会话开始时间。
- 直接 `ctest --test-dir build` 得到全绿，没确认测试二进制是本次源码构建的。
- 文档数字与实测对不上时，分不清是文档漂移还是自己跑的是旧产物。

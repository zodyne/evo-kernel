---
id: ctest-cost-data-can-predate-lasttest-log
type: lesson
status: validated
scope: global
domain: testing
tags: [ctest, mtime, stale-artifacts, test-timing]
triggers:
  - "引用 ctest 的单测耗时/测试套件总耗时写进报告、影响面或 CI 预估"
  - "CTestCostData.txt 的 mtime 早于 LastTest.log 或本次运行（失败信号：耗时报的是上一轮缓存值）"
  - "接手别人留下的 build/Testing/Temporary 目录，想直接读测试耗时"
  - "要证明某次 ctest 运行的逐测试耗时，手上只有 CTestCostData.txt"
  - "两次读数（CostData / LastTest）的时间窗口对不上"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-de7c-7184-a4b7-4bbf7f5a81f8
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [doc-number-reverify-after-clean-rebuild, concurrent-rerun-invalidates-mid-audit-reads]
---

# CTestCostData.txt 的耗时可能来自更早的一次运行：先和 LastTest.log 对 mtime

**主张**：`build/Testing/Temporary/CTestCostData.txt` 里的逐测试耗时不能默认属于最近一次 ctest——本次审计对它 24 项耗时求和时，同一命令打出两份文件的 mtime：`CTestCostData.txt` 停在 `11:56:58`，而 `LastTest.log` 已更新到 `17:11:17`（相差约 5 小时）。引用测试耗时（写报告、估 CI 时长、算影响面）前，先用 mtime 确认 CostData 与最近一次运行的 LastTest.log 同窗；不同窗就把 CostData 当缓存值，或重跑一次再取。

**为什么**：CostData 与 LastTest.log 是两份独立落盘文件——「测试跑过」的证据在 LastTest.log，耗时的缓存却在 CostData；两者可以不同步（本次已实测不同步），而文件名不含时间戳，肉眼看内容分不出是哪一轮。直接求和会把上一轮的 per-test 耗时当成当前构建的实测值。

**证据（切片命令 ↔ 结果，逐字）**：

- 求和命令同时打两份 mtime：`awk '{s+=$3} END{printf "sum of 24 test times = %.2f s\n", s}' build/Testing/Temporary/CTestCostData.txt && date …` ↳ `sum of 24 test times = 11.79 s CTestCostData mtime: 2026-09-18 11:56:58 LastTest.log mtime: 2026-09-18 17:11:17`。
- 最近一次运行的时间窗口（与 CostData 不同窗）：`cat build/Testing/Temporary/LastTest.log` ↳ `Start testing: Sep 18 17:11 CST … End testing: Sep 18 17:11 CST`。
- 逐测试耗时确实在 CostData 里（本次 24 项）：`cat build/Testing/Temporary/CTestCostData.txt` ↳ `unit_range 1 1.82932 unit_doppler_fft 1 0.411245 …`。

**边界 / 反例**：

- 本切片只观测到一次「CostData 早于 LastTest.log」的不同步，没有定位机制（是那次 ctest 没更新 CostData，还是 LastTest.log 被别的调用刷新）；本条的判据只是「引用前对 mtime」，不是对 CTest 内部行为的断言。
- 若审计自己刚跑完 ctest，CostData 与 LastTest.log 的 mtime 都会落在本次窗口，直接引用无妨；`ctest --test-dir build` 也一样要看产物，而不是看命令本身。
- 与 build/ 整体陈旧（见 related `doc-number-reverify-after-clean-rebuild`）是两回事：这条说的是同一 build 内部两份测试元数据的**相对**新鲜度。

**失败信号（未来命中即该想起本条）**：报告里的测试耗时和最近一次测试运行的 LastTest.log mtime 对不上；被问「这 11.79 s 是哪次跑的」答不出来。

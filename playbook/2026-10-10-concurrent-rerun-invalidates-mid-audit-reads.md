---
id: concurrent-rerun-invalidates-mid-audit-reads
type: lesson
status: validated
scope: global
domain: verification
tags: [parity, concurrency, mtime, audit, provenance]
triggers:
  - "审计/复核生成物（parity JSON、闸门日志）时，同一工作区可能有并行 worker 或另一个会话在重跑同一闸门"
  - "产物 mtime 晚于本次审计开始时间，或 ps 里还有 gate.sh / parity 进程在跑（失败信号）"
  - "报告里的数字取自审计中途读到的生成物，收尾时没有重读过"
  - "要对交付报告声明『这些结果来自哪一次运行』"
  - "并发重跑后产物被改写，但结果是否变化没有复核（失败信号）"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-de7c-7184-a4b7-4bbf7f5a81f8
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [doc-number-reverify-after-clean-rebuild, acceptance-matrix-audit-by-gate-run-lines]
---

# 审计中途的并发重跑会改写 parity 产物：先记 mtime、查 ps，收尾前重读

**主张**：审计生成物（parity JSON、测试日志）期间，若同一工作区还有别的进程在重跑（本次是一条并发的 `ctest && gate.sh`），你中途读到的文件随时可能被换成另一次运行的输出；必须用 `ls -lT` 记 mtime、用 `ps` 确认有没有在跑的闸门进程，并在并发活动结束后**重读一次**再引用数字，否则报告会把两次不同 run 的值混在一起而不自知。

**为什么**：这类生成物文件名固定、内容自报格式也相同（`frames=` / `legacy=` / `native=`），旧值和新值无法从内容上区分来源；只有 mtime + 在跑进程能证明「这份文件是哪一次写的」。本次审计中途的 parity JSON 是 12:15–12:16 的产物，17:14 检测到并发重跑；末条 assistant 报告 `results unchanged` 是在重读比对之后才敢下的结论——没有 mtime / ps / 重读这三步，这个结论无从成立。

**证据（切片命令 ↔ 结果，逐字）**：

- 记 mtime 并查进程：`ls -lT build/parity/*.json build/parity/*.log | awk '{print $6,$7,$8,$9,$NF}' ; echo "== ps for gate/parity ==" …` ↳ `Sep 18 12:15:54 2026 build/parity/afm761_capture.json Sep 18 17:14:17 2026 build/parity/afm761_capture.log …`（JSON 与 log 的 mtime 不同窗）。
- 并发 ctest 的运行窗口落在审计期间：`grep -iE 'total test time|Start testing|End testing' build/Testing/Temporary/LastTest.log` ↳ `Start testing: Sep 18 17:14 CST End testing: Sep 18 17:14 CST`。
- 重读并标注 fresh：`python3 -c "…json.load(open('build/parity/afm761_capture.json'))…"` ↳ `afm761_capture(fresh 17:15): 1000 legacy=24.1106 native=23.9790 [1000, 24748, 991] True …`。
- 末条 assistant 原话：「a concurrent `ctest && gate.sh` rerun rewrote 6 of 7 parity JSONs mid-audit at 17:14–17:15, results unchanged」。

**边界 / 反例**：

- 针对「工作区可能有并发写者」的审计/评审；落盘后确认无人再跑的冻结产物不需要每次重读，但记 mtime 的成本近零。
- `evo slice` 会截断长命令，本条的 `ps` 输出在切片里没有保留；「6/7 个 JSON 被改写」这句来自末条 assistant 自述，不是逐行命令输出。要更强的证据应现场 `stat` 前后对比或留产物副本。
- 先确认产物 mtime 是否落在本次审计窗口，再谈并发：「产物在我开始审计前就是旧的」是另一条（见 related `doc-number-reverify-after-clean-rebuild`）。
- 若审计自己就是唯一写者（跑完立刻读），本条不适用。

**失败信号（未来命中即该想起本条）**：报告引用 parity JSON / 闸门日志时，没查过它 mtime，也没确认有没有别的进程正在写；被问「结果变没变」时说不出比对的是哪两次读。

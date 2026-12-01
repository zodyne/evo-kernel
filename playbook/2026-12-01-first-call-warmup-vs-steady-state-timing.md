---
id: first-call-warmup-vs-steady-state-timing
type: lesson
status: validated
scope: global
domain: benchmarking
tags: [timing, warmup, cold-start, sqlite, benchmark]
triggers:
  - "同一查询/函数连跑三次：第一次 58ms、后面 8ms（失败信号：冷启动混进计时）"
  - "要给性能改造报加速比、写进报告或 README"
  - "改前测得 65ms、改后首跑 58ms，想据此宣布优化生效"
  - "进程内重复查询（SQLite / 预编译语句 / 页缓存）且次数固定，耗时却逐次下降"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309f-303d-7299-8ca5-45775531ab19
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [high-fanout-edge-resolution-prefetch-by-layer, perf-number-must-state-build-config, ctest-cost-data-can-predate-lasttest-log]
---

# 同进程首次调用比稳态慢 7 倍：性能结论必须先预热再取稳态

**主张**：同一个进程、同一参数、同一数据量下连续三次调用同一查询，实测 **58.131 ms → 8.219 ms → 8.183 ms**
（三次的 `selects` 都是 404、`edges` 都是 200、`truncated` 都是 True），即首次调用含进程内冷启动，
与稳态差约 **7 倍**。所以优化对比只能取预热后的稳态值；把「改前 65ms / 改后首跑 58ms」当收益，
或把「改后首跑 58ms」当回归，量到的都是冷启动而不是改动。

## 为什么

单进程内的第一次查询要付：连接建立、语句 prepare、SQLite 页缓存从磁盘填充、Python 侧惰性导入。
这些开销与「你改了哪条 SQL」无关，却全部落在第一次计时里。当冷启动量级（几十 ms）大于真实优化收益（几 ms）时，
前后对比的方向都可能被翻转：本会话里 select 次数从 1004 降到 404（真实收益），但首跑 58ms 看起来只比改前 65ms 好一点；
只有稳态 8ms 才反映真实差距。反过来也一样危险：把小改动后的首跑数字当「变慢了」。

## 边界

- 跨进程 benchmark（新 CLI 每次冷启）不能简单丢弃首跑——那时冷启动是真实用户成本，要分开报「冷/热」两组数。
- 缓存命中态本身也可能掩盖回归：若稳态被页缓存加速，必须在同等预热次数下对比两组实现，或重启进程重新比。
- 次数是比毫秒更稳的指标；能数执行次数（selects / 调用计数）时优先用它证明结构性改善（见 `high-fanout-edge-resolution-prefetch-by-layer`）。

## 证据（本会话切片，命令 ↔ 结果逐字）

```
$ .venv/bin/python - <<'PY'  import sqlite3, time  from code_atlas.retrieval.graph import graph_callers, GraphBudget  p=...
  ↳ run 0 ms 58.131 selects 404 edges 200 truncated True run 1 ms 8.219 selects 404 edges 200 truncated True run 2 ms 8.183
```

同一会话里「改前」的计时探针是**单次**运行：

```
$ .venv/bin/python - <<'PY'  import sqlite3, time, cProfile, pstats, io ...
  ↳ [{'id': 15024, 'symbol_id': 279, 'qualified_name': 'MAW0101_log_get_func'}] single run ms 65.144 selects 1004 edges 200
```

即 `65.144`（改前单次，含冷启动）与 `58.131`（改后首跑，含冷启动）本不可直接对比；可比的是次数 `1004 → 404`。

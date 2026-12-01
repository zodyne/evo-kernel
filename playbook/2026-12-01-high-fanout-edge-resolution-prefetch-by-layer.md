---
id: high-fanout-edge-resolution-prefetch-by-layer
type: lesson
status: validated
scope: global
domain: performance
tags: [n-plus-1, sqlite, graph-query, prefetch, fanout]
triggers:
  - "调用图/引用图查询在高扇出节点（上百上千入边）上显著变慢，要定位瓶颈"
  - "一次图查询里 SQL 执行次数与边数同阶（失败信号：200 条边 → 1004 次 select，N+1）"
  - "要给 callers/trace 这类逐边解析路径做批量预取（prefetch）改造"
  - "cProfile 显示热点在逐条 SQL 解析，而不是图遍历或索引缺失"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309f-303d-7299-8ca5-45775531ab19
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [batched-resolution-equivalence-across-limit, first-call-warmup-vs-steady-state-timing]
---

# 图查询的逐边解析是 N+1：按遍历层预取，把 select 次数从 5×边 降到 2×边

**主张**：当调用边→定义的解析是「每条边发一轮 SQL」（候选定义 + 定义映像 + 调用者映像），
一次 `graph_callers` 的 SQL 次数与边数同阶——实测 200 条边跑出 **1004 次 select**；
改成按遍历层预取（一次取回该层所有边的候选定义/定义映像/调用者映像，`prefetch_edge_rows` +
`resolve_edge_from_prefetch`）后，同一查询（同节点、同 200 条边）降到 **404 次 select**。
判断是否 N+1 要看 **SQL 执行次数**，不要只看单次毫秒——毫秒会被进程内预热和缓存混掉。

## 为什么

高扇出节点（本会话该节点入边 773）会把「一次查询几次 SQL」放大成「一次查询上千次 SQL」：
每次 SQL 都有 prepare/bind/step 的固定开销，而图遍历本身只是内存 deque。
这类瓶颈的可靠指纹是**执行次数**：`1004 / 200 ≈ 5 次/边` 就是逐边解析的签名；
预取后 `404 / 200 ≈ 2 次/边`，说明每层只剩固定几条批量查询。
只改 SQL 写法（加索引、改 JOIN）不会让次数下降，所以「次数不变但变快了」通常意味着你量到的是噪声。

## 边界

- 预算/截断语义必须一起搬过去：批量取回后仍要按 `limit` 截断，且被截掉的边不能进入路径（本会话的等价性校验见 `batched-resolution-equivalence-across-limit`）。
- 预取是按层放大的：单层边数极大时，一次 fetchall 的内存也会放大；要有 `_bounded_fetchall` 这类上限兜底。
- 首次调用包含连接/语句缓存冷启动，次数对比要用同一查询重复跑的稳态值（见 `first-call-warmup-vs-steady-state-timing`）。

## 证据（本会话切片，命令 ↔ 结果逐字）

改造前（cProfile 探针，同一节点）：

```
$ .venv/bin/python - <<'PY'  import sqlite3, time, cProfile, pstats, io ... graph_c...
  ↳ [{'id': 15024, 'symbol_id': 279, 'qualified_name': 'MAW0101_log_get_func'}] single run ms 65.144 selects 1004 edges 200
```

高扇出事实（同一节点的度分布）：

```
$ .venv/bin/python - <<'PY'  import sqlite3,time,statistics,random ... graph_caller...
  ↳ indeg [(15019, 773), (15022, 773), (15023, 773), (15024, 773), (14919, 227)] outdeg [(53786, 1765), ...]
```

改造后（同参数三连跑，`truncated True` 与边数 200 均未变）：

```
$ .venv/bin/python - <<'PY'  import sqlite3, time ... graph_callers, GraphBudget ...
  ↳ run 0 ms 58.131 selects 404 edges 200 truncated True run 1 ms 8.219 selects 404 edges 200 truncated True run 2 ms 8.183
```

落库改动面与提交：

```
$ git --git-dir=.git-meta --work-tree=. diff --stat ...
  ↳  src/code_atlas/retrieval/graph.py   |  83 +++++++++++++-  src/code_atlas/retrieval/resolve.py | 216 +++++++++++++++++++
$ git ... add src/code_atlas/retrieval/resolve.py src/code_atlas/retrieval/graph.py ...
  ↳ [main e38a6e3] perf: batch call-edge resolution by traversal layer  3 files changed, 299 insertions(+), 30 deletions(-)
```

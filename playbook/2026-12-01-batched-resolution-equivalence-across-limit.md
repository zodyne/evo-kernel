---
id: batched-resolution-equivalence-across-limit
type: lesson
status: validated
scope: global
domain: testing
tags: [equivalence-oracle, batch-refactor, limit-boundary, mismatch-count, sqlite]
triggers:
  - "把逐条查询/逐项解析改写成批量预取，准备宣布输出不变"
  - "limit / 上限参数决定截断行为，批量路径可能在边界分支与逐边路径不同（失败信号）"
  - "性能重构后需要一条可执行的等价性判据（mismatch 计数）而不是『看着一样』"
  - "单测全绿但仍担心批量路径与逐边路径对同一批输入的输出不一致"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309f-303d-7299-8ca5-45775531ab19
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [high-fanout-edge-resolution-prefetch-by-layer, cfar-vectorization-exact-equality-gate, timing-claim-needs-pointwise-reconcile]
---

# 批量预取改写要用「多 limit × 全量边」的 mismatch 计数做等价性闸门

**主张**：把逐边解析改写成按层批量预取后，等价性必须用「批量结果 vs 逐边结果」对**同一批 300 条边**、
在 `limit ∈ {1, 2, 5, 25}` 上逐条比对并报 **mismatch 计数**（实测四档全为 `0`）才能放行。
只跑默认/大 limit 会漏掉截断分支：`limit=1` 与 `limit=25` 触发的取行与截断路径不同，
而批量改写最易丢的恰是「截断后哪些边还能进入结果」这一条。

## 为什么

预取把「按需取一条」变成「一次取一批」，语义差异集中在两处：**取多少**（预算/上限）和**谁被算进结果**
（被截断的边不能出现在路径里，否则破坏图协议）。这两处都由 `limit` 参数化，因此 `limit` 就是等价性测试的自变量：
一个值只能证明一条分支。用 300 条边 × 4 档 limit 的交叉覆盖，得到的不是「单测通过了」，而是
「在 1200 个（边, 预算）组合上没有差异」，量级足以支撑「优化不改语义」的说法。
反之，只报 `pytest 25 passed` 是弱证据——测试断言的是作者想到的情形，不是批量与逐边两条实现的差分。

## 边界

- mismatch=0 只对**被测输入分布**成立：300 条边取自单个变体/节点时，不能外推到空结果、全无定义、跨文件重载等边角。
- 两边必须走同一份数据库快照；若一边读了更新后的库，0 mismatch 反而说明探针没生效。
- 该闸门校验「结果等价」，不校验「预算记账等价」（如 `selects` 数、`truncated` 标志）；后者要单独断言。

## 证据（本会话切片，命令 ↔ 结果逐字）

```
$ .venv/bin/python - <<'PY'  import sqlite3, random  from code_atlas.retrieval.resolve import resolve_edge, prefetch_ed...
  ↳ limit 1 edges 300 mismatches 0 limit 2 edges 300 mismatches 0 limit 5 edges 300 mismatches 0 limit 25 edges 300 mismatch...
```

同一改动在提交前还跑过全量测试与设计校验（测试数从 23 增到 25，说明新增了对拍用例）：

```
$ .venv/bin/python - <<'PY'  from pathlib import Path  p=Path('src/code_atlas/retrieval/graph.py') ...
  ↳ .......................                                                  [100%] 23 passed in 1.11s
$ .venv/bin/python - <<'PY'  from pathlib import Path  p=Path('src/code_atlas/retrieval/resolve.py') ...
  ↳ .........................                                                [100%] 25 passed in 1.12s
$ .venv/bin/python -m pytest -q -p no:cacheprovider ... && .venv/bin/python -I scripts/verify_design.py do...
  ↳ ........................................................................ [ 35%] ...
```

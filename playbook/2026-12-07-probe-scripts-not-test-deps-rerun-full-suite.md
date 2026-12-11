---
id: probe-scripts-not-test-deps-rerun-full-suite
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [pytest, fixture, probe, cleanup, matlab-python, 对拍]
triggers:
  - "对拍收敛后要清理一次性探针：tests/ 下堆着 dbf_agent_check.py / *_analysis.py 这类跑数据用的脚本"
  - "准备把 probe/校验脚本留在 tests/ 里，让 pytest 顺手跑它们（失败信号：测试依赖探针而非夹具）"
  - "删掉探针脚本后只跑了改动涉及的那个测试文件，就想证明没有别处依赖"
  - "要判断某条回归用例的真值来自固化 .mat 夹具还是每次现场跑脚本"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23679-86c1-73b6-b1a4-417ff8b7eb19
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, loadmat-simplify-cells-before-declaring-empty]
---

# 对拍收敛后删掉一次性探针脚本，只留 `.mat` 夹具；删完跑**全量** pytest 证明没有别处依赖

## 主张

一轮对拍收敛后，进仓库的应该是「`.mat` 夹具 + 正式 pytest 用例」，而不是生成/校验夹具的那些一次性脚本
（本例删掉了 `tests/dbf_agent_analysis.py`、`tests/dbf_agent_check.py`、`tests/dbf_agent_single_check.py`）。
删完必须跑**全量** pytest：只跑相关的那一个测试文件只能证明该文件不依赖它们，全量绿才说明仓库里没有别处 import/引用。

## 为什么

探针脚本的职责是"产真值/报失配数"，它的输入输出随每轮调试变形（本例脚本本身还崩溃过一次 Traceback 并当场改过），
把它留在 `tests/` 里会让回归套件的真值来源变成"现场再算一遍"，一旦脚本与夹具口径漂移就会出现"测试绿但真值变了"。
夹具（`.mat`）是冻结的字节，才适合当回归输入。

## 证据（切片命令 ↔ 结果）

- `$ rm /Users/zodyne/Dev/maw/maw_adk_python/tests/dbf_agent_analysis.py && cd /Users/zodyne/Dev/maw/maw_adk_python && python3 -m pytest -q tests/test_dbf.py`
  → `....  5 passed in 0.09s`（删掉分析脚本后该文件用例全绿）
- `$ rm .../tests/dbf_agent_check.py .../tests/dbf_agent_single_check.py && cd /Users/zod…`
  → `............ [50%] …………`（两个校验脚本删掉后套件继续全绿，无 ImportError/CollectionError）
- `$ python3 -m pytest -q` → 全绿；`$ python3 -m pytest -q tests/test_dbf.py` → `11 passed in 0.13s`
  ⇒ 11 条 DBF 用例的真值只来自已固化的 `.mat` 夹具（`dbf_agent_cases.mat` / `_edges.mat` / `_jpl.mat` / `_wide.mat` …），
  不依赖任何被删的 `.py`。

## 边界

- 只删「产真值/报差异」的脚本；`dbf_agent_*.m` 探针与 `dbf_agent_*.mat` 夹具都保留——删 `.m` 会让夹具无法再生成，
  删 `.mat` 会让用例失去输入。
- 本例全量套件在当时是全绿；如果删脚本后全量变红，说明确有测试在 import 它们，这时要改的是用例（改成读夹具），
  不是把脚本加回来当隐式依赖。
- 本条不主张"探针脚本一律不能进仓库"：需要长期复跑的口径（如逐级反解移位）可以留，但要有独立入口，
  不能挂在 pytest 收集路径上。

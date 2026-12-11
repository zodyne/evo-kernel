---
id: spec-table-entry-count-parse-block-not-grep
type: lesson
status: validated
scope: global
domain: code-audit
tags: [grep, counting, ui-params, audit, python]
triggers:
  - "统计 Python UI 参数表（_SPEC 类定义块）条目数，用于移植/影响面评估"
  - "用 rg -c 关键词给数据表条目数（失败信号：命中了定义块之外的构造代码）"
  - "审计报告里参数项数/编辑器数与另一口径对不上，要定以哪个为准"
  - "评审『把 N 个参数编辑器移植到新框架』这类工作量数字"
  - "同一文件里既有数据表定义、又有消费该表的代码，准备直接 grep 关键词计数"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-df87-7184-a4b7-4bc770f4e7ca
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [callsite-count-includes-prefix-sibling-function, void-cast-search-matches-void-param-list]
---

# 数 _SPEC 参数条目：按定义块解析（51）而不是全文件 grep 关键词（62）

## 主张

数 Python UI 参数表条目数时，`rg -c '"bool"|"int"|"float"|"list"' ui/params.py` 数的是**全文件含这些字面量的行数**（62），不是表条目数；实际会被循环构建的编辑器数要按 `_SPEC` 定义块（第 64–275 行）解析得到（51：float 17 / int 14 / bool 13 / list 7）。两个口径混用会把移植影响面高估约 20%。

## 为什么

同一文件里除了 `_SPEC` 表本身，消费该表的代码（`_make_editor` 等）也写着 `"list"` / `"int"` 这些字面量；`rg -c` 不做语法角色区分，把它们一并计入。表里的是"条目"，工厂代码里的是"逻辑"，两者不是同类计数对象，混在一起报数会把工作量评估带偏。

## 证据（切片命令 ↔ 结果）

- `rg -c '"bool"|"int"|"float"|"list"' ui/params.py` ↳ `62`（per kind: bool 16 / int 18 / float 17 / list 11）——全文件行级计数。
- `rg -n '^_SPEC = \[|^\]' ui/params.py` ↳ `64:_SPEC = [` 与 `275:]`；按该块解析 ↳ `editor count = 51 Counter({'float': 17, 'int': 14, 'bool': 13, 'list': 7})`。
- 定义块外确有同字面量：`sed -n '581,632p' ui/params.py` ↳ `def _make_editor(self, kind, opts): if kind == "list": combo = QtWidgets.QComboBox()`；会话另跑了 `awk 'NR<64 || NR>370'` 专门查 `_SPEC` 范围之外的命中。
- 循环构建点：`rg -n '_GROUPS|_SPEC' ui/params.py` ↳ `505: for title, tag, rows in _SPEC:`——51 才是会被实际构建的条目数。

## 边界 / 反例

- 若需求就是"文件里出现多少行 kind 字面量"，62 是正确口径；本条针对的是"参数条目数 / 编辑器数"这个语义。
- 切片没有逐条列出多出的 11 处命中的归属，只能证明"定义块外存在同字面量（如 `_make_editor`）"，不得进一步声称那 11 处全部是什么。
- 同理适用于任何"数据表 + 消费该表的代码"混在同一文件的计数：先框定义块，再解析；不要用全文件关键词数替代条目数。

## 失败信号（未来命中即该想起本条）

- 报告写"参数编辑器约 60 个"，按 `_SPEC` 定义块解析实际是 51。
- 移植工作量按 `rg -c` 的数字报，且与按定义块解析的数差约 20%。
- 两个口径的数字同时出现，却没人说明哪个是条目数。

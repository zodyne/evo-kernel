---
id: markdown-table-version-diff-by-awk-range-extract
type: lesson
status: candidate
scope: global
domain: documentation
tags: [markdown, table, diff, awk, doc-version-compare]
triggers:
  - "要对比同一文档两个版本里同一张表的行级差异（计划/规格/清单表）"
  - "整文件 diff 两版 markdown，噪声太多看不出表格哪里变了（失败信号）"
  - "表格首末行有稳定锚点（如 | C1 | 与 | C40 |），想只 diff 这张表"
  - "需要一份『这张表在两版之间只改了 N 行』的机械证据"
  - "两版文档章节增删使行号漂移，按行号找表的办法失效"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-de35-7184-a4b7-4bbc6ed1b1f6
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [doc-revision-coverage-by-anchor-keyword-count, retire-doc-remeasure-hardcoded-metrics]
---

# 对比两版文档里的同一张表：先用 awk 按首末行锚点抽出区间，再 diff 两个临时文件

**主张**：比较同一文档新旧两版中的同一张表时，用 `awk '/^<首行>/,/^<末行>/'` 从两份文件各抽出表格区间到临时文件，再对两个临时文件 diff。整文件 diff 会被章节增删、其它表格、行号漂移淹没；抽出区间后差异只剩这张表本身，行级变化一目了然。

## 证据（切片命令 ↔ 结果）

命令（切片原样，长命令被截断）：

```
cd /Users/zodyne/Dev/algommw-plus && awk '/^\| C1 \|/,/^\| C40 \|/' PLAN.v1.md > /tmp/c_v1.txt && awk '/^\| C1 \|/,/^\| C40 \|/' PLAN.md > /tmp/c_v2.t
```

结果（切片原样，长行被截断）：

```
✗ 9c9
< | C9 | `eStatus`→用户可见报错，且线程异常持久到 UI | ✅ |
---
> | C9 | `Status`→用户可见报错，且线程异常持久到 UI | ✅ |
```

C1–C40 共 40 行的表，抽出区间后 diff 只报 1 行差异（C9 行 `eStatus`→`Status`）——这条差异若在整文件 diff 里，会与 PLAN.v1/PLAN.md 之间 400+ 行的章节调整混在一起。

## 为什么

两版文档之间行号会随章节增删漂移，`diff` 的上下文必然错位；而表格首末行（如 `| C1 |` / `| C40 |`）是区间内稳定的锚点，与行号无关。按锚点抽出后，`9c9` 这类行号是**表内**相对行号，判读「表内第 9 行变了」不需要再换算到文档行号。本会话正是用这 1 行 diff 确认 v1→v2 在 C1–C40 表里只发生了 `eStatus`→`Status` 改名。

## 边界 / 反例

- 依赖表格首末行唯一且稳定；锚点串不唯一时 awk 区间会抽错，需换成更独特的首末行。
- 抽出区间只含表体，表头行/表前标题等上下文被排除在外；要判列结构变化需把表头行一并纳入区间。
- diff 有差异时退出码为 1，被工具标 `✗` 属正常，脚本/流水线里不能把它当命令失败处理（切片里该命令即标 `✗`）。

## 失败信号（未来命中即该想起本条）

- 对比两版文档的表格时，报告里给出的差异行号是整份文档的绝对行号，读者对不上表内条目。
- 两版全文 diff 有几百行，说「表里应该没怎么变」但拿不出表内差异清单。
- 表格首末行明明有稳定锚点，却仍按行号或章节标题去定位。

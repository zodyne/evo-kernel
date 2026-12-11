---
id: subdir-log-head-differs-from-repo-head
type: lesson
status: validated
scope: global
domain: version-control
tags: [git-log, baseline, subdir-scope, monorepo, provenance]
triggers:
  - "在 monorepo 的子目录（如 awr2e44p-main/）里做只读定位或评审，报告要写『基于哪个版本』"
  - "`git log -1 -- <子目录>` 的首行 sha 与仓库 HEAD 不是同一笔，犹豫哪个才算基线（失败信号）"
  - "要把『这个子目录最近改了什么』的提交 sha 写进交付报告或派发词"
  - "子目录最后改动的那笔提交早于 HEAD，却把它当成整个仓库的版本对外引用"
  - "下游按报告里的 sha 读出代码，与报告描述的源码入口/改动对不上（失败信号：基线只写了一个 sha）"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23794-dcb7-7040-bfb4-b823ff130c06
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [stamp-baseline-before-review, nav-doc-pinned-head-goes-stale, diff-scope-subdir-filter-hides-sibling-changes]
---
# 子目录日志的首行不是仓库 HEAD：基线必须两个 sha 一起写

## 主张

在仓库**子目录范围**内做定位/评审时，`git log -1 -- <子目录>` 给出的"最近提交"与 `git log -1`（仓库 HEAD）**通常不是同一笔**；报告里的基线要同时写这两个 sha（HEAD + 该子目录最近改动），只写其中一个都会让下游读错版本。

## 为什么

子目录日志只统计碰到该目录的提交，仓库 HEAD 则可能是别的目录（本例是 docs/）的提交。于是：

- 只写 HEAD sha：读者无法知道"这个子目录的代码最后被哪笔提交改过"，尤其当 HEAD 是纯文档提交时。
- 只写子目录最近的提交 sha：会被当成整个 checkout 的版本号，按它去 checkout 得到的树比实际基线旧/新。

## 证据（切片命令 ↔ 结果）

1. `git log -1 --format='%h %ad %s' --date=iso-strict`（仓库 HEAD）
   → `d354fa4 2026-12-01T22:28:52+08:00 docs: T1–T1d 耗时复测、离线在线对齐与点数下降分析、r13 验收标准`
2. `git --no-pager diff-tree --no-commit-id --name-only -r 3a2ce1f -- awr2e44p-main/`
   → 列出 `awr2e44p-main/dss/afm761_doa.c`、`awr2e44p-main/…` 等文件
   ⇒ `3a2ce1f` 是**碰到 awr2e44p-main/ 的**一笔提交，但它不是 HEAD（HEAD = `d354fa4`）。
3. 本次交付原文：「只读定位基于 **HEAD d354fa4** 和当前工作树；最近一笔固件提交 **3a2ce1f** 涉及 C66 耗时优化、L3 缓存和运行状态 TLV22。」——两个 sha 各司其职：前者是 checkout 基线，后者是子目录代码的最后改动。

## 边界

- 单目录仓库（所有提交都在同一目录）HEAD 与子目录首行必然相同，写一个不影响。
- 本条只讲"版本基线"，不讲"路径作用域是否覆盖完整"——后者见 `diff-scope-subdir-filter-hides-sibling-changes`。
- 子目录日志的 sha 也要带日期（本例 `--date=iso-strict`），否则跨天/跨版本对账时无法判断先后。

## 证据链接

- 会话切片：`session:01a23794-dcb7-7040-bfb4-b823ff130c06`，命令块 1 / 4 与末条 assistant 原文。

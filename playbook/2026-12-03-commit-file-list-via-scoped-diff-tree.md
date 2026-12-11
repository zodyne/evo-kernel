---
id: commit-file-list-via-scoped-diff-tree
type: lesson
status: validated
scope: global
domain: version-control
tags: [git-diff-tree, name-only, commit-to-file, code-location, subdir-scope]
triggers:
  - "只读定位/影响面评估里要把某笔提交映射到它在该子目录改了哪些文件"
  - "交付报告写了提交标题和摘要，却说不出它动过哪几个源文件（失败信号）"
  - "为了拿到改动文件清单去展开整笔 `git show <sha>` 的 diff 正文，只想看路径"
  - "跨模块仓库里要只报本任务子目录内的改动文件，不要混进别的模块路径"
  - "需要把『提交 → 文件清单 → 源码入口』这条链写进定位报告，手上没有现成清单"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23794-dcb7-7040-bfb4-b823ff130c06
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [subdir-log-head-differs-from-repo-head, diff-scope-subdir-filter-hides-sibling-changes]
---
# 提交→文件清单：`git diff-tree --no-commit-id --name-only -r <sha> -- <子目录>`

## 主张

要把一笔提交映射成"它在这个子目录里改了哪些文件"，用

```
git --no-pager diff-tree --no-commit-id --name-only -r <sha> -- <子目录>
```

一条命令拿到路径清单即可，**不要**为了知道文件范围去展开整笔 `git show <sha>` 的 diff 正文。

## 为什么

只读定位任务需要的是「提交 → 文件 → 源码入口」的映射，不是 hunk 内容；`--name-only` 只出路径，`-- <子目录>` 把范围钉死在任务划定的子目录上，跨模块仓库里同一笔提交的其他目录路径不会混进报告。省下的 diff 正文对定位没有增量信息，却会把上下文挤满。

## 证据（切片命令 ↔ 结果）

`git log -1 --format='%h %ad %s' --date=iso-strict; git --no-pager diff-tree --no-commit-id --name-only -r 3a2ce1f -- awr2e44p-main/`
→ 输出 `awr2e44p-main/dss/afm761_doa.c`、`awr2e44p-main/…` 一串路径（纯文件名，无 hunk）

该清单随后被直接用于末条交付：「最近一笔固件提交 `3a2ce1f` 涉及 C66 耗时优化、L3 缓存和运行状态 TLV22」，并在模块表里标出对应文件的当前改动状态。

## 边界

- `-- <子目录>` 是硬作用域：写了它，**子目录外**的改动不会出现在清单里。用它可以做范围隔离，但不能拿它证明"这笔提交只改了这些文件"（见 `diff-scope-subdir-filter-hides-sibling-changes`）。
- 需要看具体改了哪几行时才回到 `git diff`/`git show`，两者是不同层次的问题。
- 本条只解决"拿清单"；清单该配哪个基线 sha 见 `subdir-log-head-differs-from-repo-head`。

## 证据链接

- 会话切片：`session:01a23794-dcb7-7040-bfb4-b823ff130c06`，命令块 4 与其结果；末条 assistant 原文。

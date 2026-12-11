---
id: log-format-drift-optional-field-undercount
type: lesson
status: validated
scope: global
domain: log-forensics
tags: [log-forensics, grep, regex, 格式漂移, undercount]
triggers:
  - "统计一份横跨多天/多次服务升级的 append-only 日志里的错误数"
  - "第一版正则统计出的错误数比日志体积/直觉少几倍（失败信号）"
  - "日志行有的带 auth= 有的不带，统计正则只写了其中一种（失败信号）"
  - "要用单份日志的聚合数字支撑『多数失败是 X』的结论"
  - "服务升级后日志新增/删除了字段，历史行与新行混存"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ed92-a988-7008-b4b7-89b92e8982f6
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [timestamp-anchored-log-filter-drops-raw-stderr, log-status-code-regex-matches-latency-digits]
---

# append 日志跨版本混格式：单格式正则会把同一现象的计数低估数倍

## 主张

同一份长寿命 append-only 服务日志里同时存在两种行格式（旧格式 `→ anthropic 502 ECONNRESET`；新格式在中间插入了 `auth=...` 字段）时，只按其中一种格式写的正则会把同一现象的计数低估数倍。统计前应先用两种口径分别计数，或把可变字段写成可选组（如 `(auth=\S+ )?`）兼容两种格式。

## 证据（同一文件 ~/Library/Logs/claude-router.log，同一现象 ECONNRESET）

- 第一版正则 `rg -o "→ \w+ 502 ([A-Za-z_]+)" -r '$1'` → `176 ECONNRESET`、`73 UND_ERR_SOCKET`、`66 UND_ERR_CONNECT_TIMEOUT`。
- 把 `auth=` 写成可选组 `rg -o "→ \S+ (auth=\S+ )?502 (\S+)" -r '$2'` → `828 ECONNRESET:`、`288 UND_ERR_SOCKET:`、`236 UND_ERR_CONNECT_TIMEOUT:`、`27 ENOTFOUND:`。
- 单看带 `auth=` 的一种格式就有 832 条 anthropic 502 行（`rg -o "→ (\S+) auth=\S+ (\d{3}) "`），说明第一版正则要求 `→ <上游> 502` 紧邻，把带 `auth=` 的行整批漏掉；ECONNRESET 一项即低估 4.7×。

## 为什么

日志是多次写入累积的，服务升级会增删字段但历史行不会重写；后续用新格式（或旧格式）写死的正则，匹配不上另一种形状的行，且这类漏行不报错。与「按行首时间戳过滤丢掉无时间戳行」是同一类假阴性，只是漂移点从行首格式换成了行内字段。

## 边界

- 只在日志确实混存多版本格式时成立；统计前先对每种格式分别 `rg -c` 看占比，再决定合并口径。
- 对已知单一格式的日志不必上可选组，但要在结论里写明口径覆盖了哪些形状。

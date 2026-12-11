---
id: top-mem-ranking-empty-stderr-suppressed
type: lesson
status: validated
scope: global
domain: macos
tags: [macos, top, stderr, silent-failure, diagnostics, shell]
triggers:
  - "在 macOS 上按内存排序取进程列表（`top -l 1 -o mem … -stats …` 这类组合），结果一行都没有"
  - "诊断命令写成 `… 2>/dev/null | tail -n`，输出为空时准备据此下『没有大内存进程 / 没有匹配』的结论"
  - "同一次磁盘/内存体检里有的命令正常出数、有的静默返回空，想判断哪条路可信"
  - "给 Mac 做内存/CPU 排查，想一次把排名数据都拿到手（失败信号：漏掉的正是排序那一列）"
  - "命令返回空且 rc 为 0，无法区分『参数不被接受』与『真的没有数据』"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a259e9-d0bd-7204-a053-fdb0f986d919
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [curl-max-time-timeout-empty-looks-like-no-match, process-gone-negative-evidence-pgrep]
---

# `top -l 1 -o mem … 2>/dev/null | tail` 静默返回 0 行：空输出不是"没有大内存进程"

## 主张

采集进程内存排名时不要把 stderr 丢进 `/dev/null` 再套 `| tail`——参数不被接受时它不报错、也不出数，只留一段空白，事后无法区分"参数错"和"真的没有行"。本机 macOS 15.7.8 上 `top -l 1 -o mem -n 20 -stats pid,command,mem,cmem,cpu,th 2>/dev/null | tail -22` 输出为空，而同一次诊断里 `ps -Axo … -r` 与 `top -pid 42161 -l 1 -stats pid,command,mem` 都正常出数。做法：保留 stderr（或先单跑一次验参数），并让排名数据至少有一条独立命令兜底。

## 为什么

这类"取数命令"的空输出在体检脚本里天然会被读成结论（"没有吃内存的进程"），而这次实际后果是整块 per-process footprint 排名缺失——最终表里只剩 `ps` 的 RSS 口径。`2>/dev/null` 抹掉了唯一能区分这两种情况的证据，`tail -22` 进一步掩盖了空输出：管道里所有段都 rc=0，脚本看不出异常。

## 边界 / 反例

- 本条**不**断言根因是"macOS 的 top 不支持 `-o`/`-stats`"：stderr 已丢弃，无从验证；同一台机上 `top -pid … -stats pid,command,mem` 是成功的，说明失败点更可能落在 `-o mem -n 20` 这一排序组合而非 `-stats` 本身。
- `top -l 2` 取第二帧会得到非零 CPU/内存增量，与 `-l 1` 的快照口径不同；本条只覆盖 `-l 1`。
- 同机 `ps -Axo pid,ppid,user,rss,%cpu,etime,comm` 类的排序命令可用，但那是 RSS 口径，不能替代 footprint（见 `macos-rss-sum-not-physical-usage`）。

## 证据（session 01a259e9 切片，命令 ↔ 结果，逐字）

- 空输出：`top -l 1 -o mem -n 20 -stats pid,command,mem,cmem,cpu,th 2>/dev/null | tail -22` ↳ 该段 header `=== top by MEM (top -l 1 -o mem) ===` 与下一段 header `=== swap files / dynamic ===` 之间没有任何行。
- 同批次能出数的排名：`ps -Ao pid,ppid,user,rss,vsz,%cpu,etime,comm -r | head -1; ps -Axo … | sort …` ↳ `PID  PPID USER  RSS  VSZ  %CPU  ELAPSED COMM 42161   1      zodyne`。
- 单进程 footprint 路径可用：`top -pid 42161 -l 1 -stats pid,command,mem` ↳ `42161  com.apple.Virtua   8220M`。
- 环境：`sw_vers` ↳ `ProductVersion: 15.7.8`（`uname`/`hw.memsize` 同一批命令中采集）。

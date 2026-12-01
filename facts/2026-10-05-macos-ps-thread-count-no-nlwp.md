---
id: macos-ps-thread-count-no-nlwp
type: fact
status: validated
scope: global
domain: shell
tags: [macos, bsd, ps, threads, forensics, process]
triggers:
  - "macOS 上要统计某个进程的线程数（诊断 CPU 100% 的 python / 多线程程序）"
  - "ps 报 ps: nlwp: keyword not found（失败信号）"
  - "照 Linux 习惯写 ps -o nlwp / -o pid,nlwp,command 取线程数"
  - "要在脚本里数线程数，而不是靠 top 的 threads 列肉眼看"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e17ce4a9-4862-4ecc-ac4a-b67f2682237a
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [harness-slowness-attribute-via-child-cpu-time]
---

# macOS（BSD ps）没有 nlwp 关键字，数线程数用 `ps -M -p <pid>`

**主张**：在 macOS 上统计某进程的线程数，`ps ... nlwp ...` 会直接报 `ps: nlwp: keyword not found`；改用 `ps -M -p <pid> | tail -n +2 | wc -l`（一行一线程，去掉表头后计数）得到线程数。本切片实测该法给出 `threads: 9`。

**为什么**：`nlwp`（number of light-weight processes）是 Linux procps 的扩展关键字，macOS 自带 BSD `ps` 的关键字集不含它，因此不是「参数值写错」而是关键字本身不存在——报错后 `ps` 仍可能打印残缺表头与部分行，容易误以为命令成功了。

**证据**（本会话切片，命令 ↔ 结果）：
- `ps -Ao pid,ppid,%cpu,%mem,nlwp,etime,command -r | head -20` → `ps: nlwp: keyword not found`，紧接着仍输出表头与一行 `80207 80205 99.6 1.8 06:01 /opt/homebrew/…`（残缺输出）。
- `P=80207; echo "threads: $(ps -M -p $P | tail -n +2 | wc -l)"` → `threads: 9`。
- 同一条命令里还跑了 `top -l 1 -pid $P -stats pid,command,cpu,threads,state`，但切片只留下系统 header（Networks/Disks…）被截断的片段，未做两法对照。

**边界 / 反例**：
- 报错后 `ps` 仍吐出表头和个别行，这种残缺列表不能当完整进程清单用（本切片第 1 条命令就是这种半成品）。
- 跨平台脚本不要把 `nlwp` 写死：本切片只验证了 macOS 侧不可用，未在 Linux 上复核；要通用就分支或回退到别的计数方式。
- `ps -M` 的 `-M` 是 BSD 的「按线程列出」开关；本切片只观测到 1 个进程（9 线程）的计数，未覆盖大线程数进程，也未与 `top -stats threads` 逐一对账。

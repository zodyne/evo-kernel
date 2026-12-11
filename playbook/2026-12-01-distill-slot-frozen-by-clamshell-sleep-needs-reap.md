---
id: distill-slot-frozen-by-clamshell-sleep-needs-reap
type: lesson
status: validated
scope: project:evo-kernel
domain: evo-kernel
tags: [evo-distill, worker, sleep, hang, ps, reaping]
triggers:
  - "evo-distill 某个会话启动后一小时仍没有 done 行，distill.log 停在同一条 start"
  - "ps 看到 pi worker 的 etime 一小时以上但 TIME 只有几秒、%CPU 0.0、STAT S（失败信号：时间没花在计算上）"
  - "笔记本合盖/睡眠之后后台 worker 不恢复，队列与锁一起卡住"
  - "要区分蒸馏槽位是模型/网络慢，还是进程被机器睡眠冻住"
  - "想手工回收一个卡死的 distill worker，但分不清槽位 shell 与 pi 子进程"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230ee-9afd-7124-86a1-b907184e96b6
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [pmset-log-sleep-keyword-noise-anchored-filter, harness-slowness-attribute-via-child-cpu-time, log-gap-is-not-process-hang-check-load]
---

# 合盖睡眠会冻死 distill worker：槽位与锁不会自愈，要连 pi 子进程和槽位 shell 一起回收

**主张**：`ops/bin/evo-distill.sh` 的槽位只在它的 `pi` 子进程退出时才收尾。一次 macOS Clamshell Sleep 就足以让该 `pi` 从此既不再消耗 CPU、也不退出，于是该会话永远没有 `done` 行，槽位与 `.distill.lock` 一起被占死。判据是 `etime` 与 `TIME` 差两个数量级（同时 `%CPU 0.0`、`STAT S`），交叉证据是 `pmset` 里落在 worker 存活窗口内的 `Entering Sleep state due to 'Clamshell Sleep'`；本会话的恢复动作是 `kill -9` 该槽位的 `pi` 子进程**和**槽位 shell 本身，之后 `done … DISTILL_OK <n>` 与锁释放才落地。

**为什么**：`etime` 含睡眠时间，`TIME` 只含真正执行过的 CPU 时间。66 分钟墙钟只烧掉 2.18 秒 CPU，说明这个进程不是"算得慢"，而是根本没在跑；而驱动器按子进程退出判完成、没有 wall-clock 超时，被冻住的 worker 就不会被任何人回收。把它归因成"模型/网关慢"会去改配置，真正需要的是回收进程。

**证据（本会话命令 ↔ 结果）**：
- 台账：`2026-12-01T10:06:20Z start 01a230c4-69ed-71a5-b3b8-8ce44fc93286 (pi, 399467 bytes)`；到 `11:11:20Z` 再 tail，最新仍只有这条 `start`，没有对应 `done`（队列里其它会话的 `done` 停在 10:28:22Z）。
- 进程树：`ps -o pid,ppid,etime,command -p $(pgrep -P 53979)` → `63020 53979 01:05:31 pi`，同一槽位另有 `sleep` 子进程——53979 是槽位 shell，63020 才是真正的 Reflector 进程。
- 资源：`ps -o pid,etime,time,%cpu,rss,stat -p 63020` → `63020 01:06:16 0:02.18 0.0 133184 S`。
- 交叉证据：`pmset -g log | grep -E "Entering Sleep state|Wake from|DarkWake from" | awk '$1=="2026-12-01" && $2>="17:55" && $2<="19:20"'` → 唯一命中 `2026-12-01 18:09:27 +0800 Sleep  Entering Sleep state due to 'Clamshell Sleep'`；换算成 UTC 是 10:09:27Z，即 pi 启动后约 1 分钟。
- 回收与结果：`kill -9 63020; sleep 2; kill -9 53979; sleep 3` 之后，同一窗口内出现 `2026-12-01T11:19:30Z done 01a230c4-69ed-71a5-b3b8-8ce44fc93286 — DISTILL_OK 4`，并打印 `lock released`。

**边界 / 反例**：
- `%CPU` 低不等于被冻住：若两次采样间 `TIME` 在涨，那是真在推进或在等 I/O（见 `harness-slowness-attribute-via-child-cpu-time`），必须两次采样再判。
- 睡眠事件要用锚定行首时间戳的过滤，关键词 grep 会把 `Wake Requests`/`Assertions` 当成睡眠事件（见 `pmset-log-sleep-keyword-noise-anchored-filter`）。
- 只杀 `pi` 不杀槽位 shell，槽位仍挂着；只杀槽位 shell 会留下孤儿 `pi`。本会话两个都杀才推进。
- 机器醒着而 `TIME` 仍不涨时，另一个解释是卡在不返回的系统调用（网络 socket / 文件锁），那时要用 `sample`/faulthandler 区分，不能套用本条。

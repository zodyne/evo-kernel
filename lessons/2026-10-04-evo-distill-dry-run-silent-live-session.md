---
id: evo-distill-dry-run-silent-live-session
type: lesson
status: candidate
scope: project:evo-kernel
domain: evo-kernel
tags: [evo-distill, distillation, session-refs, live-session, dry-run, queue]
triggers:
  - "会话已经跑完/即将跑完，inbox/session-refs.jsonl 里 distilled 还是 false，想弄清为什么没蒸"
  - "对某个会话跑 ops/bin/evo-distill.sh --session <id> --dry-run，却零输出（失败信号：怀疑脚本坏了）"
  - "巡检蒸馏积压时，把还没结束（session-refs 状态 LIVE）的会话算进『该蒸没蒸』"
  - "想手动触发蒸馏前，先确认 SessionEnd 是否已把该会话标成 ended:true"
  - "dry-run 没有输出，准备据此断定该会话已经蒸过了（失败信号）"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:28ab3abb-0136-4ed8-9e4f-9e3cf6987180
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [distill-log-done-line-is-the-completion-ledger]
---

# 对未结束（LIVE）会话跑 evo-distill --dry-run 零输出是正常态，不是故障，也不等于「已蒸过」

**主张**：会话要由 SessionEnd 标成 `ended:true` 之后才进后台蒸馏链路；对一个仍在跑的会话
（`inbox/session-refs.jsonl` 里状态为 LIVE），即使显式指定 `--session <id>` 跑
`ops/bin/evo-distill.sh --session <id> --dry-run`，拿到零输出是**预期表现**。不能据此断定脚本坏了，
也不能把它当成该会话已经蒸过的证据。排查「为什么没蒸」的第一步是核对 session-refs 里该会话的
LIVE/ended/distilled 状态，而不是改脚本或重跑命令。

**为什么**：evo-distill 的待处理清单来自队列，而队列由 harness 前台会话的生命周期驱动
（脚本头部自述的链路：harness 在前台干活 → session-refs.jsonl 登记 → 本脚本）。会话没退出，
`ended:true` 尚未落账，就没有可蒸项，dry-run 自然无事可打。把「零输出」误读为故障会导致无谓返工；
误读为「已完成」会导致该会话永远漏蒸。

**证据（本会话命令 ↔ 结果）**：

- 对另一个尚未退出的会话跑 dry-run：
  `ops/bin/evo-distill.sh --session c8e572fd-09e9-47a8-8253-ebadf4fab8db --dry-run 2>&1 | tail -5` → 无任何输出。
  该会话 transcript 已 30MB 且仍在原项目目录：
  `-rw-------@ 1 zodyne staff 30679581 Sep 29 15:51 /Users/zodyne/.claude/projects/-Users-zodyne-Dev-pcf-bundle-v2/c8e572…`。
- 同一时刻 session-refs 状态：解析输出里有
  `2026-09-29T07:48 28ab3abb claude LIVE 290438 -Users-zodyne-Dev-evo-kernel`（当前会话本身即 LIVE），
  `evo queue | wc -l` = 57，`tail -5 ops/log/distill.log` 仍有
  `2026-09-29T06:31:52Z 本轮完成 4 个；剩余队列 58` —— 飞轮在正常工作，dry-run 静默不是它坏了。
- 末条 assistant 的对账结论：`inbox/session-refs.jsonl` 里 c8e572fd 还是 `distilled:false`；
  等它在 pcf-bundle-v2 那边退出、SessionEnd 把它标成 `ended:true` 后才有两种蒸法（自己跑 / drain 自动）。
- 脚本链路与 `--session` 语义：
  `sed -n 1,60p ops/bin/evo-distill.sh` 头部定位「harness 在前台干活 → session-refs.jsonl 登记 → 本脚本」；
  `rg -n "ONLY|ended" ops/bin/evo-distill.sh` 显示 `--session) ONLY="$2"`、
  `if [ -n "$ONLY" ]; then QUEUE=$("$EVO" queue --min-bytes 0 …` —— `--session` 只是对队列做过滤，
  会话不在队列里时本来就没有任何东西可处理。

**边界 / 反例**：

- 本条的「零输出正常」只适用于**尚未 ended** 的会话；若会话已经是 `ended:true` 却仍无输出，
  本条不适用，应改去 `ops/log/distill.log` 查该会话的 done / skip / fail 记录。
- 本条不主张「evo-distill 在任何情况下都该静默」：队列取列表失败不能静默成「队列为空」，
  只有当队列确实读取成功、且该会话不在其中时，零输出才是正常态。
- 对 LIVE 会话的 transcript 做任何统计/蒸馏产出都是飞行中快照，不能当终态结论。

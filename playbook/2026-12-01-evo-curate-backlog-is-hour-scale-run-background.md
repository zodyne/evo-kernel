---
id: evo-curate-backlog-is-hour-scale-run-background
type: lesson
status: validated
scope: project:evo-kernel
domain: evo-kernel
tags: [evo-curate, batch, throughput, background, timeout]
triggers:
  - "准备把几百条 ops/proposals 一次性 evo curate 入库"
  - "evo curate 每条实测 5–7 秒，想知道 500 条要跑多久（失败信号：按秒级估算作业时长）"
  - "前台循环 curate 被工具超时掐断（Command timed out after 600–700 seconds）"
  - "批量入库跑到一半，想确认到底完成了多少条"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230ee-9afd-7124-86a1-b907184e96b6
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [resumable-batch-loop-checkpoint-by-artifact, proposal-independent-review-before-curate]
---

# 批量 `evo curate` 是 40 分钟级作业：单条 5–7 秒，只能后台跑并逐条落日志

**主张**：`evo curate` 是逐条调用的 Node CLI，单条实测 **5–7 秒**；502 条积压就是 **40 分钟级**作业。前台用 `sleep` 轮询会被工具层超时（本会话实测 700 s、620 s 两次被掐）打断；能跑完的形态是 `nohup` 后台执行、每条的 `OK <秒数> <zone> <file>` 落日志，进度用 `grep -c '^OK' <log>` 从日志重算。

**为什么**：每条 curate 都要解析 frontmatter、跑入库前检查（敏感信息、指令样内容）、落位并回写索引，成本随条数线性增长；而前台命令有工具级时限，线性作业一旦超过时限就必然被杀，进度只能靠外部可见的日志与产物。

**证据（本会话命令 ↔ 结果）**：
- 批处理循环逐条打印耗时与落位区：`OK  5 s  lessons  2026-09-22-…md`、`OK  6 s  playbook  2026-10-05-…md`、`OK  7 s  lessons  2026-10-20-…md`。
- 累计落账：`ok=370 err=3`（502 条提案的批次，约半小时后 370 条成功、3 条失败）。
- 前台等待：`for i in $(seq 1 10); do sleep 60; …; done` → `✗ Command timed out after 700 seconds`；同类等待再跑一次 → `✗ Command timed out after 620 seconds`。
- 进度重算：`grep -c "^OK" /tmp/curate-backlog.log` 得 370，与日志尾部行一致。

**边界 / 反例**：
- 5–7 秒是"整条 CLI 调用"的观测值；条目更大或触发索引重建会更慢，别把 40 分钟当常数，用 `grep -c '^OK'` 的实测量重估。
- `err` 行不是"跳过"：本批次 3 条失败要单独看原因，不能折进成功率。
- 被掐断后不要整批重跑：curate 成功会把提案文件移出 `ops/proposals/`，用"输入文件还在"当断点续跑（见 `resumable-batch-loop-checkpoint-by-artifact`）。
- 2026-12-11 实测：**按批入库时不必逐条 curate** —— 三项检查（schema / 敏感信息 / 指令样）可整批预跑，落位 + status 改写 + `index rebuild` 后**一次 commit**；232 条提案分 4 批（14/18/34/26 条）合计分钟级。5–7 秒/条是「必须逐条提交 + push」时的成本，不是硬性下限。

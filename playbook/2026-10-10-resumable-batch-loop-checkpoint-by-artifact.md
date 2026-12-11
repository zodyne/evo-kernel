---
id: resumable-batch-loop-checkpoint-by-artifact
type: lesson
status: validated
scope: global
domain: batch-processing
tags: [batch-loop, timeout, resume, idempotent, checkpoint, artifact]
triggers:
  - "用 while read/for 逐条跑批处理命令，被外部超时（如命令级 2400s）掐断"
  - "批处理中断后想知道已完成多少、能不能安全续跑"
  - "为批量循环选断点：进程内计数器 vs 产物事实（输入文件已被移走）"
  - "续跑时担心重复处理已完成的项"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b1aa-8483-73b1-bdd8-c2cc6d20a4c5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [python-log-buffered-lost-on-timeout-kill]
---

# 被外部超时掐断的批量循环：断点用产物事实，不用循环内计数器

**主张**：本地批量循环被命令级超时杀掉时，循环内的进度计数器随进程一起消失，不能当断点；如果「处理成功」有可外部观察的产物副作用，就用它来续跑。本次实例的副作用是 `evo curate` 成功会把输入提案文件移出 `ops/proposals/`，于是续跑只需用 `[ -f "$f" ]` 过滤仍存在的输入，即可幂等补齐剩余项，不重放已完成的 145 条。

**为什么**：外部超时发生在循环之外（工具层杀进程），脚本没有机会写下自己的进度；而产物事实由每条命令自己留下，天然是持久化的完成标记。前提是操作幂等——「输入还在 = 还没成功处理过」。循环内计数器仍可打报表，但不能当断点。

**证据（命令 ↔ 结果）**：
- 中断：逐条 `evo curate` 的 while 循环 `✗ Command timed out after 2400 seconds`。
- 中断后用文件系统重算进度：`lessons 已完成: 145 / 166　剩余: 21　待审提案目录现在: 41 条（应 = 剩余 lessons + 16 merge + 4 discard = 41）`。
- 续跑只对仍存在的 21 个文件重跑：`=== 续跑 lessons: 成功 21 / 失败 0 （耗时 105s）=== 目录剩余: 20 条（应 = 16 merge + 4 discard = 20）`。

**反例 / 边界**：
- 只适用于「完成判据可被外部观察到（文件移走 / 产物落盘 / 台账回写）」且**幂等**的批处理；非幂等操作（追加写、发请求、不可回滚的提交）不能用「输入还在」推翻「没做过」。
- 「产物存在」也可能是上一次失败留下的半成品：续跑前要确认判据与成功条件一致（本次是「文件被移走」，不是「目标区出现了新文件」）。
- 超时被杀时中间输出可能因缓冲丢失（见 `python-log-buffered-lost-on-timeout-kill`），所以断点必须落在磁盘上，不能依赖被杀进程的内存状态。

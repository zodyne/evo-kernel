---
id: live-session-transcript-snapshot-not-final
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, transcript, snapshot, in-flight, mtime, audit]
triggers:
  - "分析另一个 Claude Code 会话的 transcript，统计它的工具调用 / 消息数 / 是否走了订阅"
  - "被分析的会话可能还在跑：同一统计命令隔几分钟两次读数不一致（失败信号）"
  - "拿单次读到的 transcript 快照就下结论，而文件最后写入时间就在刚才（失败信号：结论随后被实时数据推翻）"
  - "要判断某个会话文件是否已经结束落定，手上只有一次 ls / wc 读数"
  - "复核『上次的结论前提错了：读的是飞行中快照』这类返工"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a148e0de-fb79-413b-bad5-90343cdc9b35
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [claude-live-session-detection, snapshot-claims-about-other-repos-must-be-rechecked-against-current-head]
---

# 对仍可能在写 transcript 的会话做统计：单次读取只是飞行中快照，先证实它已停止增长

**主张**：对另一个可能仍在运行的会话做 transcript 取证（统计工具调用数、消息数、判断工具/后端使用情况）时，
**单次读取得到的只是飞行中快照**；下结论前先确认该 jsonl 已停止增长——隔一段时间再 `ls -la` / `wc -l` 一次，
比较 mtime 与体积是否仍在推进；若仍在写，就用最新读数复核，并在结论里标明统计时点。

**为什么**：会话 jsonl 是随每轮对话追加的 append-only 文件；被分析对象还在跑时，
工具数、assistant 条数、体积在分析窗口内持续变化，基于中途快照的统计会立刻过时甚至得出错误前提。
快照类刻度的失效是静默的——读数本身没有任何「未完成」标记。

**证据**（2026-09-24 本会话切片，命令 ↔ 结果）：
- 末条 assistant 的返工记录（原话）："**上次的一个前提错了**：我 10:29 读的是一份**飞行中的快照**——那个会话现在还在跑
  （最后写入 10:45:43，现在 10:46）。同一个文件已从 **684 KB / 35 条 assistant 长到 2.17 MB / 181 条**。"
- 切片里的文件读数印证它在分析期间仍在写：`ls -la "$f"; date` →
  `-rw-------@ 1 zodyne staff 2173893 Sep 24 10:45 …/65149f3f-70e5-4a69-9be8-b0cfb5892785.jsonl`；
  同一文件早期读数（`wc -l`）只有 `145` 行，而分析已推进到用「现在的实时数据」重新核对结论。
- 因此该方法在本次会话中实际发生过一次「快照结论 → 实时数据推翻前提」的返工；最终结论是以实时读数收口的。

**边界 / 反例**：
- 目标会话确实已结束后（重复两次 `ls` 的 mtime/体积不变），单次读取即可，无须过度复核。
- 累计量（工具调用数 / 请求数 / 体积）的结论必须带统计时点，否则读者分不清是终值还是中途值。
- 这与「判断是否有别的会话在写文件」是不同的动作：那条解决 *谁在写*（见 `claude-live-session-detection`），
  本条解决 *我读到的数据是不是终态*。

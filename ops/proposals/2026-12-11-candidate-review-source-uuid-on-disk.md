---
id: candidate-review-source-uuid-on-disk
type: lesson
status: candidate
scope: global
domain: verification
tags: [evo-kernel, candidate, 复核, corpus, provenance, rg]
triggers:
  - "复核一批 candidate 条目，要判『全语料里有没有支撑该主张的原始证据段』"
  - "一批候选里只有少数几条能用 rg -F 复现，其余只搜到条目标题被别处转述（失败信号）"
  - "要按条目的 source session UUID 在 ~/.pi/agent/sessions / ~/.claude/projects 里找回一手证据"
  - "语料按月断档（某月只剩个位数会话），却想拿『搜不到』或『搜到过』直接下结论"
  - "后台 Reflector 要批量判 candidate→validated，手上只有条目文件和会话 transcript"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2f9c-7257-880b-a853c82e74f0
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [forensic-grep-self-hit-current-session, audit-ingested-entries-zone-follows-claim-truth-not-citation-runnability, evidence-grade-is-command-record-not-observed-wording]
---

# 判 candidate「语料里有原始证据」前，先用 source session UUID 在盘上命中一次；命不中的，正文里的命中只是转述

**主张**：拿全语料复核 candidate 条目时，第一步不是搜主张的关键词，而是 `rg -l -F <source session UUID>` 确认**源会话文件还在盘上**。源会话不在盘上的条目，语料里即便能搜到它的主张原文，命中也只可能来自「经验库索引/审阅/复核」类会话对该条目的**转述**，不能当原始证据段；反过来，搜不到也不能据此判主张为假——只能判「证据不可追溯」。

**为什么**：条目正文、索引、`evo catalog` 输出、历次复核会话都会反复复制条目标题与主张句，所以关键词在语料里出现 ≠ 当时真有那么一次工作会话产生过这个观察。可追溯性的唯一锚点是 `source: session:<uuid>`：UUID 在盘上，才谈得上"翻原始证据段"；UUID 不在，剩下的命中全是二手文本。语料留存又按月断档（10 月只剩个位数会话），所以"源会话缺失"是**常态而非异常**——不先把这一步做掉，就会把索引会话的自引用计成证据，或者把证据缺失误读成主张造假。

**证据（本会话命令 ↔ 结果）**：

1. 批量找 source UUID：`for id in 4d95abb5-… 2cf6ad77-… 5178270e-… ff614c5a-… ef7907c6-… 4659f9da-… 3354e129-… 09215dd4-… 9edc5135-…; do echo "$id:"; …; done` → **9 个 UUID 后面全是空**，一个源会话都不在磁盘上。
2. 语料留存按月断档：`ls ~/.pi/agent/sessions/*/*.jsonl | sed 's|.*/||' | cut -c1-7 | sort | uniq -c` → `586 2026-09 / 8 2026-10 / 132 2026-12`（claude 侧 `~/.claude/projects` 同样只剩个位数目录）。即 7–10 月提交的条目，其源会话基本已不可回溯。
3. 能落地的判据是「原文命中 + 命中文件是工作会话」：`rg -F -c -- "50dd98c viewer_stream：修复浅色画布上点云被 additive 混合洗白" <两个 jsonl>` → `2 1`；`printf '%s\n' "顺序相反:①doppler 域 CFAR 先行…" > /tmp/q3.txt && rg -F -c -f /tmp/q3.txt <三个 jsonl>` → `2 1 2`——这三条主张能在工作会话里逐字复现（命中 2/1/2），所以是真证据段。
4. 反面对照：一批 pattern 的唯一命中就是当天的复核会话本身（`"Pipeline filtered out by workflow rules"`、`"560f840"` 剔除该会话后为空），这类命中在剔除观察者后归零，**不能**计成语料支持（剔除手法见 related 的 self-hit 条）。

**边界 / 反例**：

- UUID 不在盘上 ≠ 主张是假的：只说明**证据不可追溯**，结论应是"留 candidate / `verified_by` 降为 human 或 none / 标注源不可复查"，不是判错。
- 本会话只对 19 条候选中的 9 条拿到了 UUID 做过查找，**9/9 不可外推**成全库比例；其余条目连 UUID 都没得到，不能混入同一分母。
- 「命中文件是索引/审阅会话」靠读命中段（本会话用 120–250 字窗口）判断，`rg -F -c` 只给计数，不给性质；窗口太窄会看不清这句话是在引用条目还是在陈述事实。
- 条目 `source` 为「人工」或不带 `session:` 前缀时本条不适用，要走人工复核路径。
- 语料同时含 pi 与 Claude 两套目录（`~/.pi/agent/sessions`、`~/.claude/projects`），只搜一边会得到假阴性。

**失败信号（未来命中即该想起本条）**：

- 报告写「该主张在语料中有原始证据」，但没跑过 `rg -l -F <source uuid>`。
- 复核结论里出现"命中 N 处"，而 N 处里混着索引/复核会话对条目标题的转述。
- 因为「语料里搜不到」就给条目判 superseded / 判主张错误，而不是标注源不可追溯。

---
id: review-batch-transcripts-echo-lesson-text-across-dates
type: lesson
status: validated
scope: global
domain: forensics
tags: [evo-kernel, candidate, 复核, corpus, contamination, rg, session-jsonl]
triggers:
  - "做 candidate→validated 复核 / 蒸馏取证，要在全语料里判『有没有支撑这条主张的原始证据』"
  - "用 `| grep -v '<今天的日期>'` 或『只排除当前会话文件』去掉观察者，就准备把剩下的命中当证据（失败信号）"
  - "某条主张在语料里的命中全落在『复核 / 审阅 / 蒸馏』类会话里，正文读起来像条目原文"
  - "命中段回 cat 到 lesson 的 markdown 段落（含 id: / created: / 条目正文），却出现在另一个批处理日期的会话里"
  - "要判定一批 pattern 里哪几个能算『语料支持』，且语料里同时存在工作会话与复核会话"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2d61-7257-880b-a849e67b0b27
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [candidate-review-source-uuid-on-disk, forensic-grep-self-hit-current-session, locate-file-by-literal-before-window-extract]
---

# 排观察者不能按日期：同一复核任务的历史批次横跨多日，正文里抄着 lesson 原文

## 主张

复核 / 蒸馏类会话是**任务维度**的，横跨多日：同一批复核任务会留下 12-11、09-17 等多个日期的会话群，而这些会话的正文里**逐字抄着 lesson 原文**。所以只用 `rg ... | grep -v '<今天的日期>'`（或只排除当前会话文件）来去观察者是不够的——更早日期的同类批次会原样留下，被当成"语料支持"。判污染的依据只能是命中的**内容**：命中窗口回 `cat` 到 lesson 的 markdown 正文（`id:` / `created:` / 条目主张句）即污染，与路径、日期、harness 无关。

## 为什么

复核任务的 prompt 里就带着"你负责的批次：/tmp/batch3.txt"和条目相对路径，执行时会 `cat` 整批 lesson 文件，于是条目正文以**原文**形式落进那次会话的 transcript。下一批复核再搜同一批关键词时，这些转述会以"命中"的身份出现，且因为日期新、体量大、措辞完全一致，看起来比真实工作会话更"像证据"。日期过滤只对"此刻正在写的那份"有效（那是观察者效应），对**历史批次的转述**无效。

## 证据（本会话切片，命令 ↔ 结果）

1. 14 条检索命令都以日期过滤作为唯一的观察者排除手段，例如：
   - `rg -c -F -- 'Output too large' .pi/agent/sessions .claude/projects 2>/dev/null | grep -v '2026-12-11' | head -20`
   - `rg -F -l -- '重位阵元' .pi/agent/sessions .claude/projects 2>/dev/null | grep -v '2026-12-11' | head`
2. 该过滤之外仍有污染样本：`rg -o '.{100}401 Inv…' .pi/agent/sessions/--Users-zodyne-Dev-spc865-adc--/2026-09-17T07-44-52-872Z_01a0ae53-5888-764c-a77e-517e2c4c9b6b.jsonl` → ``  `baseUrl: https://api.kimi.com/coding` + `api: anthropic-messages`；curl 裸打旧配置端点（api.moonshot...）→ `401 Invalid Authenti ``（切片截断）——这是**条目正文**，不是工作现场，且日期是 09-17，`grep -v '2026-12-11'` 拦不到。
3. 同一批任务在 12-11 当天有多份并行会话：`rg -Fl -F -- '/tmp/batch' .pi/agent/sessions .claude/projects` → `.pi/agent/sessions/--Users-zodyne-Dev--/2026-12-11T06-13-26-385Z_01a263bc-2cf1-7257-880b-a847a9bc5fe2.jsonl …`（切片截断）；`rg -Fl -F -- '宁可 KEEP' …` 首个命中同样是这份 385Z。
4. 复核 prompt 与条目路径确实写进了自己的 transcript：`rg -n -o '.{80}batch3.{120}' <本会话 jsonl>` → `6:话 transcript 已删，所以要看**全语料**…你负责的批次：/tmp/batch3.txt`（切片截断）。
5. 结论句（判断，非命令）：本会话末条 assistant —— "12-11 会话群（06-13-26-*/01-39-07）+ 09-17 spc865-adc 07-44-52-* 是同一复核任务的历史批次，正文里在抄 lesson 原文，这些命中一律不计为证据（凡命中即回 `cat` 到 lesson 文本的，判为污染）"。

## 边界 / 反例

- 与 `forensic-grep-self-hit-current-session` 不同：那条讲**当前**会话自命中（观察者效应）；本条讲**历史批次**的二手转述，日期过滤对它无效。
- 与 `candidate-review-source-uuid-on-disk` 不同：那条给的是"先用 source UUID 锚可追溯性"；本条给的是"排除规则本身按日期不可靠，要看命中内容"。两条可并用（UUID 不在盘 + 命中来自复核会话 → 直接判不可追溯）。
- 09-17 spc865-adc 只取了 1 处窗口样本（`401 Invalid Authentication` 段），不能外推"所有 09-17 会话都是复核批次"；判定仍要逐窗口读。
- 剔除污染后归零 ≠ 主张为假：只说明证据不可追溯（留 candidate / `verified_by` 降级）。
- `-l` 阶段只给文件清单、不给性质；污染判定必须落到 `rg -o` 窗口并读内容。

## 失败信号（未来命中即该想起本条）

- 报告里写"语料里有 N 处命中支持该主张"，而命中文件清单里含 `06-13-26-*` / `01-39-07` / `spc865-adc … 07-44-52-*` 这类批处理时刻的会话。
- 用一行 `grep -v '<今天>'` 就当观察者已剔除，之后再没读过命中窗口。
- 搜到的"证据段"通篇是条目 markdown 体（frontmatter、`主张`、`怎么修`），没有任何当时的命令/结果。

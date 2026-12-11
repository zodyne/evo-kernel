---
id: distillation-count-is-not-independent-evidence-count
type: lesson
status: validated
scope: global
domain: agent-ops
tags: [distillation, n-accounting, parallel-sessions, provenance, evidence-count]
triggers:
  - "一批条目/提案号称 N 条，想据此判断证据强度"
  - "同一批产物来自少数几个会话，但条数看起来很多"
  - "几条并行会话几乎同时启动（秒级），各自产出了条目"
  - "要写'多份独立佐证'，先确认它们是否真的独立"
created: 2026-09-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [proposal-fold-ledger-not-delete-count, seed-failure-lessons-as-templates, forensic-grep-self-hit-current-session, benchmark-traffic-isolated-from-telemetry]
---

# 蒸馏产物的「条数」不是「独立证据数」：先按会话归并，再看并行族

**主张**：后台蒸馏器把一次会话拆成多条条目是**常态**，而**并行作业**会让多个会话在同几秒内启动、
跑同一份材料。所以「这一批有 N 条」几乎从不等于「N 次独立观测」。要谈证据强度，得先做两步归并：
①**按 source session 归并**（同一会话拆出的多条是同一次观测）；②**识别并行族**
（秒级内启动 + 首条 user 提示逐字相同的会话是同一批作业），归并后的数才是有效独立来源数。

## 证据（2026-09-22 本会话，命令 ↔ 结果）

- **按会话归并**：一批 56 条条目来自 **22 个唯一 source session** —— 最大的一个会话贡献 **10 条**，
  另有一个贡献 4 条、若干贡献 2–3 条。另一批 19 条来自 10 个会话。
- **并行族**（本次实测的强信号）：同一批里 **3 个会话在 33 秒内先后启动**
  （`09:45:03` / `09:45:12` / `09:45:36`），且切片里「首条 user」**逐字相同**
  （「你在对一份方案文档做**符合性研究**（conformance audit）。」）——
  ⇒ 这一簇 12 条的**有效独立来源 ≈ 2 次**（9-18 那批并行审计 + 次日一个会话），不是 12 次。
- 归并所需的信息**本来就在数据里**：每条条目的 frontmatter 都有 `source: session:<id>`，
  切片的 `session:` 行也带同样的 id。**不需要额外采集。**

## 判据

1. 报证据强度时，先按 `source session` 去重；同一会话拆出的多条要**在条目里互相写明同源**
   （`related` + 一句「本条与 X、Y 同源于会话 S，一次观测被拆成多条」），否则会被当独立经验计权。
2. 秒级内启动 + 首条提示逐字相同 ⇒ 判同一并行作业。**这一步能一次砍掉一半以上的"独立佐证"。**
3. 「N 条」只用于描述**库的规模**，不用于描述**证据的强度**。两者混用是本库反复出现的形态混淆
   （`benchmark-traffic-isolated-from-telemetry` 是同一族）。

## 边界 / 反例

- 同源**不削弱条目本身的价值**：一次观测也可能是硬观测。本条只反对把它**当成多次**。
- 归并粒度是**一次可独立复现的观测**，不是「一个用户」：同一用户在不同日子做的两次独立实验算 2 次。
- 本条 `verified_by: command`：会话数与时间戳由 `git log`/切片/`session-refs.jsonl` 直接量得。

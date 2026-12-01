---
id: doc-revision-keep-provenance-column
type: lesson
status: candidate
scope: global
domain: documentation
tags: [doc-revision, provenance, traceability, plan-v2, table-columns]
triggers:
  - "修订/重写计划、方案、规格文档时，想用『本版变化』列替换旧版的『来源/出处』列"
  - "审计改版文档时条目对不上旧版，却查不到每条内容出自哪里（失败信号）"
  - "要给新旧两版文档做逐条对账，发现缺一张『条目 → 来源』的映射"
  - "设计改版表格保留哪些列（来源 / 变化 / 负责人），改版动手前要定"
  - "归档旧版文档前，要判断新版是否还能追溯到每条目的出处"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a0b3c9-de35-7184-a4b7-4bbc6ed1b1f6
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [doc-revision-coverage-by-anchor-keyword-count, retire-doc-remeasure-hardcoded-metrics, revised-doc-carries-unverified-claims]
---

# 改版计划文档别用「本版变化」列顶掉「来源」列：溯源一断，审计只能回旧版重扫

**主张**：修订计划/方案文档时，「来源」列（每条内容出自哪个文件/会话/测量）与「本版变化」列语义正交，不能互相替换。把来源列换成变化列，只保留了「相对上一版改了什么」，却丢掉了「每条从哪来」；后续审计（判断旧版哪些条目仍载荷、哪些结论有落地证据）就失去逐条索引，只能回旧版按锚点重扫。

## 证据（切片）

末条 assistant 的审计结论（切片原样，长行被截断）：

> Audit recorded. Headline results:
>
> **Still load-bearing in v1, lost by v2 (fold into v3):**
> - **Provenance wiped**: v2 §10 replaced v1's 「来源」column with 「v2 变化」 — `view_tracks_3d.py:74-77`, `pipeline.

同一切片的锚点计数佐证「丢失」确实发生：`session.py v2=0`、`program 缓存 v2=0`、`17061 v2=0`、`BeamCtx v2=0`（见 related `doc-revision-coverage-by-anchor-keyword-count`）。

## 为什么

来源列是逐条溯源的外置索引：审计时按它把「条目 → 出处文件/代码位置」一次对上；变化列记录的是文档自身动作，不含出处。用变化列顶替来源列后，新版条目既不知道出处、也无法与旧版同项对齐，于是本会话这类「v1 仍载荷项是否被 v2 带过去」的审计只能改用逐锚点计数回扫。

## 边界 / 反例

- 本条不主张变化列无用：评审确实需要快速看改了什么。正确做法是两列并存（来源保留、变化另加），不是二选一。
- 只有当来源原本就以表格列的形式存在时才适用；若出处本来就逐条写在正文脚注/行内引用里，表格列可省——被判的问题是「原本有的溯源列被改版拿掉」。
- 证据等级如实标注为 human：来源列被替换这一条是审计会话自己的阅读判断（末条 assistant 汇总），切片未保留直接打印 v2 §10 表头的命令输出。

## 失败信号（未来命中即该想起本条）

- 改版 diff 里只有「变化」列的增删，来源列整列消失。
- 审计时能列出「新版改了哪几处」，却答不出「这条内容出自哪个文件/测量」。
- 对账新旧两版时只能按正文关键词碰运气匹配，没有条目级的出处映射。

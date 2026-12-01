---
id: translated-term-grep-miss-not-absence
type: lesson
status: candidate
scope: global
domain: review
tags: [verification, citation, grep, cross-language, false-negative]
triggers:
  - "核验『中文文档/ADR 里写了 X』类引文断言，而检索式用的是英文措辞或意译"
  - "英文关键词 grep 中文源文档 0 命中，准备判这条引用不存在（失败信号）"
  - "中英混排文档（中文正文 + 英文术语）里检索式语言与正文语言不一致"
  - "复核报告时用英译术语搜中文 ADR/PLAN，搜不到就想下 refuted"
  - "换成源文语言的近义关键词后立刻命中（成功信号）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3ce-4270-7184-a4b7-4bd015dfc248
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [source-term-mismatch-downgrades-citation-support, located-quote-claims-must-be-grepped-in-source, english-tech-doc-may-be-translated-from-chinese, verify-external-references]
---

# 英文措辞搜中文源文档 0 命中：换源文语言的关键词再判，别把译词落空当「引用不存在」

**主张**：核验「某份中文文档（ADR/PLAN/说明）里写了 X」这类引文断言时，若检索式用的是英文措辞（含对中文原句的意译），0 命中只说明**检索式的语言/用词与源文不一致**，不构成「源文没有这个说法」的否定证据。先按源文的语言换近义关键词二次检索，再下 confirmed/refuted。

**为什么**：本会话的核验对象是中文文档，而 claim 里的措辞是英文。直接 grep 英文短语会静默返回 exit 1；如果不二次换词，就会把「逐字译词没命中」误判成「引用是编造的」。换中文近义词后立刻命中，说明主张其实成立——这是与「近义术语 0 命中 ⇒ 不能当逐字佐证」互补的另一面：0 命中既可能意味着源文没写，也可能只是检索语言选错。

**证据（切片命令 ↔ 结果，逐字摘）**

```
$ cd /Users/zodyne/Dev/algommw && echo "=== rg -in 'caught a real bug' ==="; rg -in 'caught a real bug' docs/ ; echo "exit=$?"; echo "=== rg '真 bug' with line nums ==="; rg ...
  ↳ === rg -in 'caught a real bug' === exit=1 === rg '真 bug' with line nums === docs/adr/0004-pc-canonical-platform.md:17:-
```

即：英文短语 `caught a real bug` 在 `docs/` 下 0 命中（exit=1）；换中文关键词 `真 bug` 后在 `docs/adr/0004-pc-canonical-platform.md:17` 命中。同一命令里两次检索的结果对比，就是「译词落空 ≠ 源文没写」的硬证据。

**边界 / 反例**

- 本条只否定「0 命中 ⇒ 不存在」这一步推理，不否定「需要回源核对」：二次检索仍需确认命中处的语义确实支撑该主张，而不是关键词恰好同形。
- 若源文本来就是英文文档，则应反向排查「是否该用英文原词而不是中文译词」；语言方向由源文决定，不是固定的。
- 与 `source-term-mismatch-downgrades-citation-support` 区分：那条判「源文用了另一术语 ⇒ 支撑等级要下调」；本条判「检索语言选错 ⇒ 不能据此下调/否定」。

**失败信号（未来命中即该想起本条）**

- 复核报告里写着「某引用在源文档 grep 不到 / has no matching」，但检索式与源文语言不同。
- 英文关键词 0 命中后直接给 claim 判 refuted，没有换源文语言再搜一次。
- 中文 ADR 里的结论被英文译词检索落空判成「出处不存在」。

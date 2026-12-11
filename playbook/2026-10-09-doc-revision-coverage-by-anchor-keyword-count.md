---
id: doc-revision-coverage-by-anchor-keyword-count
type: lesson
status: validated
scope: global
domain: doc-audit
tags: [doc-audit, revision, coverage, grep-count, lost-items, plan-v2]
triggers:
  - "审计一份修订过的方案/计划文档，要判断旧版里仍载荷的条目有没有被新版带过去"
  - "新版文档看起来更完整，但怀疑它静默删掉了旧版独有的条目（失败信号）"
  - "要机械地列出『新版丢了哪些旧版条目』，而不是通读两版凭印象对比"
  - "旧版条目的锚点词在新版里计数为 0，要区分是丢失还是改名/换措辞"
  - "归档旧版文档前，要核对它独有的内容是否仍能在新版里查到"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c9-de35-7184-a4b7-4bbc6ed1b1f6
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [revised-doc-carries-unverified-claims, retire-doc-remeasure-hardcoded-metrics, markdown-table-version-diff-by-awk-range-extract]
---

# 文档改版的覆盖审计：把旧版锚点词逐个在新版里计数，0 命中即丢失候选

**主张**：审计「新版（v2）是否丢掉了旧版（v1）仍载荷的条目」时，给 v1 的每条载荷项取一个锚点词（文件名 / 标识符 / 数字 / 专名），逐个在新版里 grep 计数；计数为 0 表示该锚点在新版字面上不存在，列为**丢失候选**，再回看上下文定性（改名、换措辞会造成假阳性）。这样一次拿到的是机械清单，不是通读两版后的印象。

## 证据（切片命令 ↔ 结果）

命令（切片原样，长命令被截断）：

```
cd /Users/zodyne/Dev/algommw-plus && for k in 'session.py' 'pyqtgraph' 'program 缓存' '17061' 'BeamCtx' '28 ms' '2.8 s' '25.7' 'afm761_report.json' 'pip
```

结果（切片原样，长行被截断）：

```
session.py             v2=0 pyqtgraph              v2=1 program 缓存         v2=0 17061                  v2=0 BeamCtx
```

即对 PLAN.md 逐锚点计数：`session.py` / `program 缓存` / `17061` / `BeamCtx` 计数为 0，`pyqtgraph` 仍有 1 处——同名方法在正反两侧都有读数，不是「全 0」的退化输出。

末条 assistant 把结果汇总为：

> Still load-bearing in v1, lost by v2 (fold into v3)

## 为什么

改版文档的 diff 只告诉你「哪些行改了」，不告诉你「旧版里哪些仍载荷的条目没被带过来」。按锚点计数把覆盖检查反向做一遍：以旧版清单为分母，逐项在新版求存在性，0 命中即候选丢失项。它能在不精读全文的情况下给出可复核清单（本会话据此列出 v2 丢失的 v1 载荷项）。

## 边界 / 反例

- 锚点是精确子串，**改名/换措辞会误报为丢失**：本会话同一审计的表格 diff 里 C9 行就是 `eStatus`→`Status` 的改名（见 related `markdown-table-version-diff-by-awk-range-extract`）。0 只说明字面不在，丢失与否必须回看新旧上下文，不能直接结案。
- 计数依赖锚点词选得够独特：文件级锚点（`session.py`）与专名（`BeamCtx`）判别力高，通用词会满命中。
- 反向不成立：新版某锚点计数 > 0 也不自动等于「该项仍在载荷」——只说明字符串出现过。

## 失败信号（未来命中即该想起本条）

- 审计报告写「v2 比 v1 更全」，但没有任何一张「v1 条目 × v2 是否存在」的对账清单。
- 发现旧版独有条目在新版找不到，却说不清它是被删了、改名了还是换了章节。
- 归档旧版文档前，只对了两版都有的条目，没有以旧版为分母扫一遍。

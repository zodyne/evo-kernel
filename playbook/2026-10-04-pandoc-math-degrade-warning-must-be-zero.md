---
id: pandoc-math-degrade-warning-must-be-zero
type: lesson
status: validated
scope: global
domain: doc-toolchain
tags: [pandoc, tex, mathml, 公式, 告警, 静默降级, epub]
triggers:
  - "把含大量 LaTeX 公式的 Markdown 转 EPUB/HTML，准备交付『公式已渲染』的结论"
  - "pandoc 构建 rc=0、产物已生成，但没有单独核对过公式有没有退化/降级"
  - "stderr 出现 Could not convert TeX math ... rendering as TeX（失败信号）"
  - "要机械判定『书里所有公式都成了 MathML 节点』而不是靠肉眼翻几页"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0f181-5636-72c4-96c3-65b9feb865c1
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pandoc-structure-loss-needs-src-ast-diff]
---

# pandoc 遇到转不了的 TeX 只打告警不报错：交付前必须把数学类降级告警扫到零

## 主张

pandoc 碰到它解析不了的公式时**不会失败**，只在 stderr 打一条 `[WARNING] Could not convert TeX math <原文>, rendering as TeX` 就继续把 EPUB 写出来——产物里那条公式是一坨未渲染的原始 TeX 文本。所以「构建成功」不能证明公式渲染正确。正确做法是：交付前专门扫这批告警（逐文件跑 `pandoc <f> -t html --mathml 2>&1 >/dev/null` 收集 stderr，按消息去重归类），修到数学类告警为零；再用 `-t json` 统计 Math 节点数作为「有没有公式退化成纯文本」的机械判据。

## 为什么

肉眼只翻几页抽查会漏掉个别坏公式，而公式坏掉的表现非常低调：那一行照样有字、只是显示成反斜杠命令原文。批量扫描能同时给出**失败模式**（如 `unexpected "S"`）和**重复次数**，直接指明该去源文件里 grep 什么；比反复重建整本 EPUB 快得多。

## 证据（切片命令 ↔ 结果）

- 降级确认（构建没有中断，警告与产物并存）：`pandoc 09_附录_公式与参数速查.md -o /tmp/epubtest/test.epub --toc --standalone --metadata lang=zh-CN` → `[WARNING] Could not convert TeX math \delta = \dfrac{y_{-1}-y_{+1}}{2(y_{-1}-2y_0+y_{+1})}, rendering as TeX`（该行之后还有被截断的更多告警）。
- 批量定位（每文件单独跑，收集 stderr）：`for f in *.md; do pandoc "$f" -t html --mathml 2>&1 >/dev/null; done > /tmp/mathfail.txt; wc -l` → `10`，随后归类输出 `=== failing math unique (sorted by count) ===  2 unexpected "S"  2 expecting " ", "!"`。
- 修复与告警量变化：预处理日志打印 `修 \S 公式 3 处`（即把源里 3 处 `\S` 换成 `§`，`grep -n '§' epub_build/book.md` 可见 `见第 9 章 §12`）；首轮 `pandoc 告警 5 条` → 该轮之后 `pandoc 告警 4 条`。扫描里反复出现的 `unexpected "S"` 与 `\S` 形态吻合（**相关**，切片未给出单条公式的前后对照，故不作为定论）。
- 剩余告警的性质：终轮 `[WARNING] Could not load translations for zh-CN`、`[WARNING] The term Abstract has no translation defined.` —— 属 EPUB 元数据/翻译类噪声，非数学，所以判据要写成「数学类告警清零」而非「告警为零」。
- 机械判据（确认公式仍在 Math 节点里）：`pandoc epub_build/book.md -t json` 后统计 → `AST 数学节点: inline 2680 display 338 合计 3018`。
- 交付侧佐证：末条汇报写明产物「公式全为 MathML」。

## 边界

- 切片没有给出「修改前 vs 修改后」对同一条公式的逐一对照，`\S` 与 `unexpected "S"` 的因果只到「形态吻合 + 修完告警数 5→4」这一级，不是逐条验证。
- 数学节点计数只能证明「节点类型还在」，不证明公式**排版/语义**正确（`\dfrac` 那条警告是否也已被消除，切片未显示）。

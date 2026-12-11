---
id: holdout-acceptance-quantify-sample-overlap
type: lesson
status: validated
scope: global
domain: verification
tags: [holdout, acceptance, sample-overlap, annotation-diff, machine-pass, independence]
triggers:
  - "审计/复核『保留集验收 PASS』『独立测试集通过』这类结论，准备直接采信"
  - "把机器 PASS 或报告里的 status 字段当作保留集独立性的证据（失败信号）"
  - "要判断验收样本在预测量/调优之后是否被重新抽样或替换"
  - "同一 split 有新旧两版标注/样本 JSON，但只对比了总数或只看了最终版"
  - "样本总数几乎没变（如 50→50）就认为样本没动（失败信号：逐项 diff 只有 20/50 相同）"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2354e-2dfa-70a5-aa8a-8e4a7af6a777
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [selfcal-holdout-crossframe-is-fake-independence, acceptance-matrix-audit-by-gate-run-lines]
---

# 保留集验收可信度：先按 split 对新旧样本逐项 diff 算重合率，机器 PASS 不是独立性证据

## 主张

判断一次"保留集（holdout）验收 PASS"是否可信时，**先按 split 把新旧两版样本清单逐项 diff，算出 same/removed/added 三个计数**；不要用机器 PASS、`status` 字段或样本总数当独立性证据。本切片实测：dev 字段总数 52→50 看似只差 2，但逐项 diff 是 `removed 41 / added 39 / same 11`——即 79% 的字段被替换；dev 调用 50→50 完全相同，逐项 diff 却是 `removed 30 / added 30 / same 20`（60% 被换）。总数持平会掩盖整批重抽，只有逐项 diff 能暴露它。

## 为什么

机器 PASS 的语义只是"在**当前这份**样本上零差异"，它对样本是怎么来的不作任何断言。若样本在预测量/调优之后被大幅重抽，这个 PASS 就不能替"旧报告里那个保留集"的独立性背书：旧报告的结论对应的是另一批条目。用总数（52→50）判断"样本基本没动"是最容易犯的错——本切片里总数只差 2，实际 41 条已被移除。

## 证据（本会话命令 ↔ 结果）

- 旧样本报告确实在预测量提交里就存在：`git show 19afa50:docs/g1-4-v3-sample-report.md` → 标题 `# G1-4 v3 样本与预测量报告（待用户确认）`，正文含样本表 `| 集合 | 源码文件 | 字段 | 调用 |`；同次提交信息为 `test: add G1-4 v3 development and holdout annotations`（`git log --reverse --format='%h %ai %s' 11289c6..b1e1382` 中为 `19afa50 2026-12-01 22:06:55 +0800`）。
- 最终门禁报告：`.atlas-gates/M1-precheck/20261201-140746-389921/g1-4-measurement-m1-v3-20261201.json` → `status UNCERTAIN`，`sections [('dev', [('fields', 52, ...`。
- 新旧样本逐项 diff：`python3 -c '... old=json.loads(subprocess.check_output([... "show","19afa50:docs/g..."])) ...'` →
  `dev fields old 52 new 50 removed 41 added 39 same 11`；
  `dev calls old 50 new 50 removed 30 added 30 same 20`；
  `holdout fields ...`（同一条命令按 dev/holdout 分 split 输出）。

## 边界 / 反例

- 重合率高**不等于**独立：同一批样本仍可能在训练/调参中被逐条看过；逐项 diff 只能证伪"样本没动"，不能证明隔离流程成立。
- 重合率低也**不自动**证明违规：重抽样本可能出于合法原因（去重、修标注错误）。它只说明一件事——当前 PASS 只对当前样本有效，旧报告/旧样本上的"独立保留集"结论不能沿用。
- diff 要按 split 分别做（dev 与 holdout 不可合并计数），否则 holdout 的替换会被 dev 的大基数稀释。
- 该判据依赖两版样本清单都可读（旧版可从 `git show <commit>:<path>` 取），若旧清单未入库则不适用，此时应把"无旧清单"如实标为证据缺口。

## 失败信号（未来命中即该想起本条）

- 看到 `old N new N`（总数不变）就下结论"样本没动" → 去做逐项 diff，常见结果是 same 只占一半。
- 汇报"保留集验收通过"时手头只有 PASS/`status` 字，没有 same/removed/added 计数 → 该结论还缺独立性证据。
- 报告标题带"样本与预测量"却用它给后续验收背书 → 先确认预测量之后样本是否被重抽。

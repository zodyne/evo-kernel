---
id: doc-impl-same-commit-rules-out-doc-staleness
type: lesson
status: candidate
scope: global
domain: git
tags: [git-log, provenance, doc-drift, conformance-audit, algommw-plus]
triggers:
  - "文档宣称的数字/覆盖与实现对不上，准备按『文档过时』结案"
  - "要排除『代码后来改了、文档没跟上』这条解释"
  - "符合性审计核对 ADR/PLAN 断言与实现是否同批落地"
  - "文档与实现由同一个 commit 引入，数字却对不上（失败信号：不是漂移，是出生即不符）"
  - "想知道某文档行与对应实现是不是同一次提交写的"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e5-63d0-7475-af70-368ee78476fd
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [git-pickaxe-verify-doc-date-claim, parity-spectra-skipped-not-compared, doc-self-hit-fakes-implementation-evidence, doc-number-reverify-after-clean-rebuild]
---

# 文档与实现同 commit 引入 ⇒ 数字对不上不能用『文档过时』解释

## 主张

符合性审计发现文档宣称与实现对不上时，先堵掉最省事的结案方式（「文档过时，改文档就行」）：用 `git log --oneline -- <文档路径>` 与 `git log --oneline -- <实现路径>` 核对两者的引入历史——若都指向同一个（且唯一的）commit，说明文档与实现**同批诞生**，不符是出生即存在（要么实现缺项、要么文档超额宣称），后续代码演进不能背这个锅，发现不能被降级成文档维护问题。

## 为什么

「文档过时」是文档-实现不符的默认脱罪解释；一旦成立，问题就只是同步文字。同 commit provenance 把这条路径堵死：两者写进仓库的那一刻就对不上，说明当时就没有实现/校验对齐。本会话对文档的中途 re-init 覆盖宣称与闸门实际执行项不符给出 `Verdict: **confirmed** (I could not refute it — severity `major` stands).`（切片末条 assistant 逐字），而同一轮审计里正是先做了上述 provenance 核对（两条历史都只有 `1a0ae80`）。

## 证据（切片命令 ↔ 结果，逐字）

- 实现侧历史：`$ git log --oneline -- tools/parity/gate.sh 2>&1 | head -20` → `1a0ae80 P0: 逐字搬入 core/tests/profiles,按 C++17 编译,建对拍闸门`；同轮 `git log -p gate.sh (reinit lines)` 输出同样只有这一个 commit。
- 文档侧历史：`$ git log --oneline -- docs/adr/0001-freeze-layout-not-api.md; git log -p …` → 同一条 `1a0ae80 P0: 逐字搬入 core/tests/profiles,按 C++17 编译,建对拍闸门`，`-p` 差异首行 `10: 首个差异解码到字段;fra…`。
- 被对账的两侧：PLAN 验收表写 `| G3 | 6/6 项 **0 差异字节、0 状态码不一致**…`；gate.sh 执行行可见 `35:run sr61_capture …`、`36:run sr61_synth …`、`37:run sr61_reinit …`，而 ADR 行里的组合数 `12/24` 全仓唯一命中就在 `docs/adr/0001-freeze-layout-not-api.md:43`。

## 反例 / 边界

- 判断前提是仓库历史完整；被 squash / re-init 过的仓库会让「只有一条 commit」变成假象，先看根提交或提交总数再下结论。
- 同 commit 只排除「后来漂移」，不判定谁错：文档超额宣称还是实现缺项，仍要逐项对账（矩阵项数/点位判据见 `parity-spectra-skipped-not-compared` 与同批提案 `acceptance-matrix-audit-by-gate-run-lines`）。
- `git log -- <path>` 给的是「触及该路径的提交」；若文件后来被整体重写会看到多条——要定位**引入某断言那行**的提交，用 `git log -S '<断言串>' -- <文件>`（见 related 的 `git-pickaxe-verify-doc-date-claim`）。
- 文档未纳入版本控制（不在 git / 被 gitignore）时无历史可查，本方法不适用。

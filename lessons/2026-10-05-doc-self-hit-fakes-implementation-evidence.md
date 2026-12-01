---
id: doc-self-hit-fakes-implementation-evidence
type: lesson
status: candidate
scope: global
domain: doc-audit
tags: [conformance, doc-audit, grep, self-hit, negative-evidence, algommw-plus]
triggers:
  - "审方案/规格文档里『某实现已具备 X』这类落地断言（符合性走查、验收）"
  - "全仓 grep 命中了文档宣称的特性，但命中文件全是 PLAN/规格/旧审计文档（失败信号：把文档提及当实现证据）"
  - "要在实现目录里给一条『文档说有、代码没有』的否定发现取证"
  - "grep 输出里 docs/ 与实现树混在一起，命中没有按目录角色分类"
  - "打算只凭全仓命中数 > 0 判定某特性已落地（失败信号）"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-e115-7475-af70-369c881d34a9
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [doc-ledger-column-is-not-enforcement, doc-algo-term-drift-variance-vs-range, forensic-grep-self-hit-current-session]
---

# 合规审计里，文档树的命中不算实现证据

**主张**：审「文档宣称的特性到底有没有实现」时，grep 命中必须按**目录角色**分类：只有实现树内的命中才算落地证据；全仓 grep 命中的 PLAN / 规格 / 旧审计文档，只是这条主张自己的副本（连同它的上一版），必须排除。判别力来自**分树 grep 的退出码**（`rg` 零命中 = 1），不是全仓命中数。

## 为什么

文档是主张的载体，不是实现的载体。对一个**已经被写下来**的断言，全仓搜它的关键词，命中数必然 ≥ 1——保证来自断言自身所在的文件，因此「全仓命中 > 0」对「是否落地」零信息量。PR 里越重要的特性名，越会同时出现在 PLAN、PLAN 的旧版、既往审计文档里，全仓 grep 会把这三处都算进去。落到实现树单独搜，命中/退出码才把「写过」和「实现过」分开。

## 证据（切片命令 ↔ 结果，逐字）

被审断言：`rg -n 'NaN|nan' PLAN.md` →
`487:    - **LCG 合成**（\`seed=12345\`，复刻 \`test_fft_mixed.c\` 风格）：全零帧、NaN 注入、满 \`MAX_DETECTIONS\` 饱和帧；`

实现树内零命中：`cd /Users/zodyne/Dev/algommw-plus && rg -in 'nan|infinity|quiet' tools/parity/ --no-heading; echo "---exit=$?"`
→ `---exit=1`

紧接的全仓分段（排除 build/.git）→ 命中只有
`./PLAN.v1.md ./PLAN.md ./docs/specs/audit_2026-09-16.md ./docs/specs/a…`
——即：现行方案、方案旧版、既往审计文档。没有一个实现文件。

实现里真实存在的是别的：`rg -n '12345|SynthSource|ulSeed' tools/parity/*.cpp tools/parity/*.hpp` → `tools/parity/frame_source.cpp:219:/* … SynthSource */`；产物自报 `build/parity/afm761_synth.json` → `{"format": "afm761", "source": "synth", "frames": 24, "reinits": 0, "spectra_compared": false, …}`。合成源存在、且没有任何 NaN 注入。

结论（切片末条 assistant）：`复核完成：对抗式重跑未能推翻该结论，判定 **confirmed**（PLAN.md:487 的「NaN 注入」不成立，severity 维持 major）。`
确认前的重跑把两侧成对打印：`[A] PLAN.md:487` 的主张原文 / `[B] rg -in 'nan|infinity|quiet' tools/parity/`（大小写不敏感、限定实现树）。

## 边界 / 反例

- 判据是「该说法由**哪一层**承载」，不是「文件是不是 .md」：若命中落在 CI 配置、构建脚本、hook 这些会被执行的文件上，命中就算数（与 `doc-ledger-column-is-not-enforcement` 同一判据面的另一侧）。
- 零命中只覆盖**被搜的拼写与目录**。下否定结论前要扩宽重跑（本例重跑用 `-i` + 实现树限定），并明说排除面：「实现树内 nan/infinity/quiet 零命中」≠「任何写法都不存在」。
- 反向坑同样成立：文档里命中不代表该主张是假的——文档即产物、文档驱动的项目里，改动文档就是改动实现。仍要回到「谁在执行」这一层判。

## 失败信号（未来命中即该想起本条）

- 报告写「PLAN 承诺的 X 已实现」，唯一证据是一条全仓 grep，命中处就是 PLAN 自己。
- 否定性的符合性发现只有一句「我没找到」，没有分树 grep 的退出码/范围声明。
- 审计输出把文档命中与实现命中混在一张清单里，没有分开列。

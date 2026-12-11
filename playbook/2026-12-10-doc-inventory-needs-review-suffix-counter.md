---
id: doc-inventory-needs-review-suffix-counter
type: lesson
status: validated
scope: global
domain: doc-governance
tags: [doc-inventory, needs-review, suffix, classification, triage, build-artifacts]
triggers:
  - "给文档盘点/导入脚本定分类表（哪些后缀算文档、哪些算代码/数据/跳过），准备一次拍完整张表"
  - "盘点输出里 needs_review 几千条，人工看不完，不知道该先调哪一条规则"
  - "文档清单里混进 .make / .d / .m 这类构建中间件或源码后缀（失败信号：needs_review 里同一后缀占成百上千条）"
  - "想衡量分类表改得对不对，手上只有『needs_review 还剩 N 条』一个总数"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25d58-1c5e-77da-8816-b6b4c987acbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [manifest-generation-must-exclude-gitignored-cache]
---

# needs_review 靠「按后缀 Counter 排序、每轮只补一类后缀」收敛，不要一次拍完整张分类表

**主张**：文档盘点脚本的 `needs_review`（待人工判断）量大时，不要凭感觉一次写全后缀表；每轮跑完先对 needs_review 项做**后缀计数**，取占比最高的一两类，判断它该归 CODE / DATA / SKIP，只改这一类，复跑看降幅——直到剩余项全是真文档后缀。本会话按这个循环把 `needs_review` 从 4864 压到 23（4 轮）。

**做法（本会话实测顺序）**：

1. 首轮全量跑完只看总数：`needs_review 4864`（同行 skip 数在切片里被截断）。
2. 补完第一类后缀后复跑得 `2196`，对**这一轮**的 needs_review 做后缀 Counter：`.make 1148 / .d 314 / '' 156 / .md 133 / .m 104`——`.make`、`.d` 是构建中间件，说明缺的是"构建产物"类别，而不是"文档需要人看"。
3. 把 `.make`/`.d` 这类归入数据/构建产物（改 `DATA_SUFFIXES`）后：`needs_review 212`；再 Counter → `.m 104 / .md 70 / '' 28`，这次是 MATLAB/ObjC 源码被当文档。
4. 把 `.m` 等源码后缀归 CODE（改 `CODE_SUFFIXES`）后：`needs_review 57`，Counter 只剩 `{'.md': 57}`。
5. 再收一轮 → `23`。收尾判据不是"降到某个数"，而是"剩余项全是 `.md`"，即后缀法已到极限，剩下的必须看内容。

**为什么**：`needs_review` 是分类表**没覆盖到**的差集，总数只说明表有多大洞，不说明洞在哪。后缀 Counter 直接给出洞的位置和大小排序，一改一条规则就能看到对应降幅——比"猜一张完整后缀表 → 全量跑 → 看不出改对了没"收敛快得多，也让每轮改动可归因（改的是哪一类、降了多少）。

**边界 / 反例**：

- 只在"分类主要靠后缀"的盘点里成立。需要按目录语义（`archive/`、`vendor/`）或文件内容判断的类别，后缀 Counter 帮不上。
- `''`（无后缀）和 `.m`（MATLAB 也可能是 Objective-C）这类有歧义的后缀，单看计数不足以定类，要么抽样看内容，要么保留在 needs_review。
- 后缀表扩太猛会把真文档也 skip 掉：每轮只动计数最高的 1-2 类，并顺带核对 `import` 数没有异常暴涨（本例 import 235 → 267 → 269 → 302，是逐步涨的）。
- 剩余项全 `.md` 不等于"这些 md 都该导入"，只是说后缀维度已经没有信息量了。

**证据**（session 01a25d58 切片，命令 ↔ 结果）：

- `… scripts/doc_inventory.py --reports-dir ~/prism/.reports` ↳ `== doc inventory suc221 == … files: 8632 actions: import 235 · needs_review 4864 · skip 3…`
- 改 `SOURCE_SUFFIXES` 后复跑 ↳ `import 235 · needs_review 2196 · skip 6…`；对该轮报告 JSON 做 Counter ↳ `count 2196 suffix [('.make', 1148), ('.d', 314), ('', 156), ('.md', 133), ('.m', 104), ('.internal', 100), ('.dat', 50), …]`
- 改 `DATA_SUFFIXES` 后 ↳ `import 267 · needs_review 212 · skip 81…`；Counter ↳ `count 212 suffix Counter({'.m': 104, '.md': 70, '': 28, '.in': 4, '.css': 2, '.template': 1, '.patch': 1, '.eml': 1, …})`
- 改 `CODE_SUFFIXES` 后 ↳ `import 269 · needs_review 57 · skip 830…`；剩余项 ↳ `Counter({'.md': 57}) archive/firmware-pcf-m6/docs/why_symlinks_needed.md archive/firmware-pre-merge/docs/why_symlinks_ne…`
- 最后一轮 ↳ `import 302 · needs_review 23 · skip 830`

**失败信号（未来命中即该想起本条）**：

- needs_review 是四位数，却只有总数、没有按后缀/目录的分解。
- 一次改完所有后缀规则后，needs_review 只降了一点，且说不清是哪条规则起的作用。
- needs_review 里同一个构建中间件后缀占了上千条，还在逐条人工看。

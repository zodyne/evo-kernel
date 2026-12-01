---
id: doc-exclusionary-claim-needs-checking-excluded-form
type: lesson
status: candidate
scope: global
domain: doc-audit
tags: [doc-audit, conformance, implementation-claim, negative-claim, algommw-plus]
triggers:
  - "符合性审计方案文档里的实现断言，尤其是『用 A，不是 B』式排除句"
  - "只确认了文档点名的 A 存在，就判该排除句『符合』（失败信号）"
  - "文档声称某函数只用一种写法，但要判代码里另一种写法是否真的不存在"
  - "逐字节/golden 对拍语境下核对文档的公式与实现细节声明"
  - "审计结论要在 confirm/refuted 之间定级，证据只有对 A 的关键词命中（失败信号）"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a0b3e4-8fc3-7475-af70-368a2a169471
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [doc-algo-term-drift-variance-vs-range, doc-self-hit-fakes-implementation-evidence, design-review-cross-check-implementation, matlab-vs-numpy-reduction-order-ulp-tie]
---

# 文档「用 A，不是 B」的排除句：B 未被独立核对就不算验证

**主张**：符合性审计里，方案文档对实现细节的排除式断言（「用 A，不是 B」）不能靠确认 A 存在来判定。B 可能仍在同一函数里与 A 并存——「B 不存在」正是这条断言里唯一有信息量、且无法被 A 的命中覆盖的部分，必须在函数级实现里单独检索/通读 B。A、B 两者都查过，才谈得上符合/不符合。

**为什么**：关键词命中 A 只证明 A 存在，对 B 的存在与否零信息量；只 grep A 就判「符合」，等于把断言里真正待证的那一半跳过了。若在逐字节对拍语境下，两形态并存的后果还不止文字层面：数学等价的两种均值写法在 float32 下会产生位级差异（机制与量级见 related 的归约顺序条目），把文档排除句当实现规格，会漏掉能打穿对拍闸门的写法。

## 证据（会话 01a0b3e4 切片，逐字）

- 被审文档行（`grep -n "质心\|sum/N\|增量均值\|xCentroid\|xCenXyz" PLAN.md` 命中）：
  `448: - track 关联：贪心 + 严格 `<`，平局保留最小槽位；分配器质心用**增量均值** `(c·n+x)/(n+1)`（不是 `sum/N`）。`
- 函数级实现核对：`awk 'NR>=678 && NR<=700 {printf "%d: %s\n", NR, $0}' core/src/dpu/track/track.c`
  → `678: static void prvAllocate( uint32_t ulNumPts )`；同文件 `awk 'NR>=700 && NR<=790 …'` 读函数主体；
  原仓 `awk 'NR>=731 && NR<=754 …' ../algommw/core/src/dpu/track/track.c` → `731: for( ulM = 0U; … 733: xSum[`（另一种累积形态）。
- 审计结论（切片末条 assistant，逐字）：
  `Verdict: **confirmed** (agent's `partial`/`major` holds).`
  `- `PLAN.md:448` says the allocator centroid uses the incremental mean "(不是 `sum/N`)". In `prvAllocate`, both forms coexist: incremental mean …`
  ——即被审的排除句（「不是 sum/N」）被判定不成立：两种形态并存。
- 同一切片另有一条 float32 位差探针（`python3 -c`，`struct`/`random`，`seed=7`），原始输出 `trials 2000 bit-differing 128`；脚本体在切片里被截断，无法从切片复核它比对的两种形态，仅记原始结果。
- 定级说明：切片把 `prvAllocate` 的命令输出截断到函数头几行，并存处的源码行未展示；本条 `verified_by: human`，依据切片内已确认的审计结论而非可复核的源码行。

## 边界 / 反例

- B 只出现在注释/文档字符串里不算「实现里并存」；判据是 B 是否在被执行的代码路径里（与 doc-self-hit 的分树判据同一判据面）。
- 排除句也可能是对的：本条要求把「B 不存在」当独立待证命题，而不是预设文档有错。
- 若 A、B 分属不同编译档（如 `Real_t` 的定点/浮点切换），要先确认当前实际生效档位再定级，否则会把「另一档的写法」误判成并存。
- 与 `doc-algo-term-drift-variance-vs-range` 的分工：那条管文档**正面用词**漂移（方差 vs 极差），本条管断言里**否定/排除的那一半**。

## 失败信号（未来命中即该想起本条）

- 审计报告写「文档声称只用 A、代码里有 A，符合」，而 B 从未被单独搜过。
- 「不是 B」被当成 B 已被排除的证据。
- 只在关键词命中清单里找 A，没有读一遍函数级实现。

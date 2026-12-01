---
id: snapshot-claims-about-other-repos-must-be-rechecked-against-current-head
type: lesson
status: candidate
scope: global
domain: verification
tags: [snapshot, drift, other-repo, audit, stale-claim, head]
triggers:
  - "条目/文档描述的是**另一个仓库**的状态（某文件写了什么、某产物是什么）"
  - "要引用一条关于别仓的断言，但它记的是几天前的读数"
  - "审别仓快照类条目，手上只有它当时引的输出"
  - "某条经验记的'文档里写着 X'，而那份文档可能已经改过"
created: 2026-09-22
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-09-22
superseded_by: null
schema_version: 1
related: [doc-selfreported-counts-drift, milestone-status-claims-conflict-in-repo, bin-shim-symlink-still-points-old-repo, evidence-grade-is-command-record-not-observed-wording]
---

# 别仓快照类断言：必须回**目标仓的当前 HEAD**复核，不能只读它当时引的输出

**主张**：一条关于**另一个仓库**的断言（「PLAN.md 的 M6 写的是 `nm -gU libcore_cxx.dylib | grep -c ' T _'`」、
「`snap.h` 缺 `extern "C"`」、「`chain.c` 里有 `case eDoaVariantDbf2d`」）复验时，
**读它自己引的那段输出是不够的** —— 那段输出永远会自证。必须**回目标仓的当前状态**重跑同一判据，
因为别仓的 HEAD 一直在动，而**快照类断言的失效是静默的**：条目读起来毫无破绽。

## 证据（2026-09-22 本会话，命令 ↔ 结果）

审核员被要求「逐个去确认提案引用的产物存在、且内容与表述一致」之后，一批 6 条关于同一仓
（algommw-plus）的条目里，**3 条的断言已在目标仓被改掉**：

| 条目断言 | 回目标仓当前的实测 |
|---|---|
| 「PLAN.md:57 的 M6 用 `nm -gU libcore_cxx.dylib`」 | M6 已移到 `:62`，命令**已改成** `nm -gU build/core/libcore.a`，那个 dylib 名已从文件消失 |
| 「4 个 `__Z` 导出、全部来自 `snap.h`」 | `core/src/dpu/doa/snap.h` **已被删除**（`find` 无结果）；当前产物 **135 个 T 符号全是 `__Z`** |
| 「88 未修饰 / 4 已修饰」 | PLAN.md 现在写「**84 未修饰 + 4 已修饰 = 88 总数**」—— **该教训已被目标仓的文档吸收** |

另有一条：`blind-spot-claim-needs-instance-count` 的核心证据（「`core` 里限定数学调用 0 命中」）
**已翻转** —— 同一宽模式现在得 **22 命中**（全在会话之后约 40 分钟才引入的 `core/include/base/libm.hpp`）。
**该条自己的边界「零实例是当下快照」因此从提醒升级为已知反例。**

## 判据

1. 断言里出现「<某仓库> 的 <某文件> 写的是…」⇒ 它是**快照**，复验必须进那个仓、按**当前 HEAD** 重跑判据。
2. 优先引**引文本身**而不是行号：同一个晚上实测 `PLAN.md:608` 已漂到 `:754`、文件从 937 行涨到 1594 行。
   行号型引用是快照里最脆的一维。
3. 若断言的载体**已被删除**（文件没了、提交被 revert），该条不该按「已证伪」处理，
   而应标成「载体已消失、主张无法复验」并降为候选 —— 两者含义不同。

## 边界 / 反例

- **不是**「别仓条目一律不可信」：主张的**真值类型**仍可能是本机稳定的（那类该换证据留在注入集，
  见 `audit-ingested-entries-zone-follows-claim-truth-not-citation-runnability`）；本条只讲
  「复验动作必须落到目标仓当前状态」。
- 只在**审/用**别仓快照类断言时需要这步；本机工具链真值（rg 方言、clang 上限）不受影响。
- 本条的 `verified_by: human`：结论是对审核记录（各批 journal）的归纳，不是单条可复跑命令。

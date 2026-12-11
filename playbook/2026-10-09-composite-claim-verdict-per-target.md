---
id: composite-claim-verdict-per-target
type: lesson
status: validated
scope: global
domain: doc-audit
tags: [verification, claim-adjudication, doc-diff, byte-identical]
triggers:
  - "复核一条同时覆盖多个对象/区块的『与旧版逐字节一致』断言（如 C 表 + G 闸门表一起写）"
  - "claim 里最显眼的那部分已被证实，准备据此整条判 confirmed（失败信号）"
  - "多区块 diff 只对账了其中一个区块就收尾（失败信号）"
  - "修订文档审计要在一份清单里对每一条编号 claim 给出 confirmed/refuted"
  - "把多张表的对比结论合并成一条 claim 写进审计报告"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a0b3ce-4270-7184-a4b7-4bd015dfc248
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [doc-exclusionary-claim-needs-checking-excluded-form, adversarial-review-separate-evidence-from-impact-attribution, markdown-table-version-diff-by-awk-range-extract, doc-revision-keep-provenance-column, doc-revision-coverage-by-anchor-keyword-count]
---

# 多对象合一的「逐字节一致」claim：逐对象取证，任一对象不成立即整条 refuted

**主张**：一条 claim 若把多个对象/区块的「与旧版逐字节一致」并在一起（如「C1–C40 表与 G 闸门表都逐字节一致，仅 C9 例外」），核验时对每个对象分别取证、分别记分；只要有一个对象不成立，整条 claim 就判 refuted。不能因为主体部分为真（大表确认仅一行改名）就顺带确认同一条里的另一个区块。反过来，某个对象不成立也不代表其余分项为假——其余分项的真实性另行记录，不连带。

**为什么**：claim 是裁决的最小单位，但证据是按对象取得的。「部分为真 + 部分为假」的全称断言整体为假；合并裁决会同时产生两类错误：放行假 claim（被主体为真掩护）或丢弃真结论（被一个分项拖累）。本会话 36 条 claims 里唯一被 refuted 的 claim 35 就是这种形态。

**证据（切片命令 ↔ 结果）**

末条 assistant（切片原样，200 字符处截断）：

```
Verification complete. Summary of findings:

**35/36 claims confirmed, 1 refuted (claim 35).**

Key points:
- **Claim 35 refuted**: C1–C40 tables are indeed byte-identical except C9, but the G-gate cl
```

即：claim 35 覆盖的 C 表分项为真（除 C9 的 `eStatus`→`Status` 外逐字节相同），但同一条涉及的 G 闸门分项不成立 → 整条 refuted。

同一切片里逐区块取证的命令（原样，长行被截断）：

- C 表：`rg -n '^\| C[0-9]+ \|' PLAN.v1.md | head -3` → `332:| C1 | .bin 载入：SR61 IMRE 复数 / AFM761 列主序 real + rx_map 置换 | ✅ |`
- v1 闸门表：`grep -n '^| G[0-9] ' PLAN.v1.md` → `275:| G0 | 单元/集成测试 | ctest 24/24 | 现状；M2 已验证 C++ 编译下通过 |`
- v2 闸门表：`sed -n '493,497p' PLAN.md` → 表头为 `| Gate | 内容 | 判据 | v2 变化 |`

诚实标注：切片在末条 assistant 的 `G-gate cl` 处截断，G 闸门分项的具体差异文本不可见；「C 表分项真、G 闸门分项假」由该摘要句给出，故本条 `verified_by: human`。

**边界 / 反例**

- 不要求把多对象 claim 拆成多个报告条目；要求的是核验侧逐对象对账、能回溯到是哪个对象不成立。
- 若多个对象同源（同一张表的不同行区间），分项结论一致时可按一个对象记录。
- refuted 的依据是 claim 的字面覆盖范围，不是影响面大小：G 闸门只改了一列表头，也足以推翻「两张表都逐字节一致」。
- 反向边界同样重要：若 claim 只覆盖 C 表（不含 G 闸门），则 G 闸门的变化属于 claim 之外的新发现，不能用来判它 refuted——裁决范围与 claim 字面严格对齐。

**失败信号（未来命中即该想起本条）**

- 一条编号 claim 只给了一个总 verdict，却对账了不止一个对象，回溯不出哪个对象失败。
- 看到 claim 里的主表通过就整条打勾。
- 多区块 diff 只跑了其中一个区块的命令就下结论。

---
id: doc-per-frame-count-needs-instance-enumeration
type: lesson
status: candidate
scope: global
domain: doc-audit
tags: [doc-audit, conformance-audit, counting, instance-vs-type, parity-checkpoint]
triggers:
  - '审计方案/设计文档里「每帧 N 次 X」「每帧 N 个检查点」这类计数断言'
  - '文档的计数与一串类型名/阶段名并列给出，想直接按名单条数核对（失败信号）'
  - '对拍/验收记录（ADR、capture 日志）里的检查点数与文档正文对不上'
  - '实现里同一类型/阶段有多个实例（如两个 Cube_t buffer 两个检查点），文档只列一次（失败信号）'
  - '拿文档列举的类型数当「每帧比对次数」的档位，准备判 confirmed（失败信号）'
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-5fa0-7475-af70-36997c9bd859
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [doc-selfreported-counts-drift, revised-doc-carries-unverified-claims, callsite-count-includes-prefix-sibling-function, blind-spot-claim-needs-instance-count]
---

# 「每帧 N 次 X」的计数是**实例**数：不能用文档并列列举的类型/阶段名单去核对

## 主张

审计文档里「每帧 N 次 memcmp / N 个检查点 / N 处比对」这类计数断言时，不能拿同段并列出现的**类型名或阶段名**名单当计数依据。那串名字描述的是类型/阶段，实际计数对象是**实例**——同一类型在实现里可以出现多次。N 必须展开到实现里的检查点实例（`Checkpoint_t` 声明、`vCheck` 调用点）或产物日志里的 checkpoint 行去清点，再判 confirmed/contradicted。

## 为什么

文档把 5 个名字与「5–6 次」并列时，名单条数与数字"看起来一致"，按名单核对会得到 confirmed 的假象；而实现里单个 `Cube_t` 就有多个 buffer 检查点，实例数可以是名单条数的约两倍。只看名单不会暴露差异：名单是**代表**，实例才是被 `memcmp` 的对象，两者之间没有一一对应保证。

## 证据（切片命令 ↔ 结果）

- `awk 'NR==484' PLAN.md` → `3. 比对粒度：每帧每阶段边界 → `Cube_t / SnapCube_t / RdMap_t / Cloud_t / Tracks_t`，5–6 次 memcmp/帧。`（名单 5 个名字 + 数字 5–6）
- `rg -n '5–6|5-6|5—6' PLAN.md PLAN.v1.md docs/` → `PLAN.v1.md:257: 即 5–6 次 memcmp/帧 × 2200 帧 × 双板。` 与 `PLAN.md:484: …5–6 次 memcmp/帧。`
- 实例层（同一行两个同类型检查点）：`rg -n 'Checkpoint_t xCp|vCheck\( xCp' tools/parity/main.cpp` → `271:    Checkpoint_t xCpRangeCube{ "range.cube", BufKind::eCube }, xCpDopCube{ "doppler.cube", BufKind::eCube },`（两个 `Cube_t` 检查点）
- 产物自报：`cat build/parity/sr61_capture.log` → `parity  format=sr61  frames=1200  reinits=0  spectra=compared  legacy=2.198s  native=2.175s  wall=5.1s   checkpoint …`，checkpoint 清单含 `range.cube / doppler.cube / doppler.rdmap / cfar.cloud / doa.cloud / doa.spect…`（超出 5 个类型名）
- ADR 实测：`grep -n '10 个检查点' docs/adr/0001-freeze-layout-not-api.md` → `40:| G3 sr61 真实采集 1200 帧,10 个检查点 | **0 差异字节**;legacy 2.22 s / native 2.12 s |` / `41:| G3 afm761 真实采集 1000 帧,10 个检查点(含 SnapC…`
- 末条 assistant 结论：`Verdict: **confirmed** — the agent's finding stands, severity `major` is correctly calibrated.` 且 `PLAN.md:484 says "5–6 次 memcmp/帧". Actual is 10 per frame`。

## 修法

- 先把断言里的计数对象还原成实例：在实现里清点 `Checkpoint_t` 声明 / `vCheck` 调用点（如 `rg -n 'Checkpoint_t|vCheck\(' tools/parity/`），在产物侧清点日志的 checkpoint 行，两边对齐到 10 这个实例数。
- 判级时在报告里点名映射关系：`Cube_t → range.cube + doppler.cube` 等，说明「5–6 是类型/阶段数、10 是实例数」，避免下一个读者再按名单复核。
- 同段的名单只当"有哪些阶段"的导航，不当计数依据；计数一律回到实例清单。

## 边界 / 反例

- 名单与实例一一对应时（每个类型恰好一个检查点），按名单核对不会错——判据是**映射是否一一对应**，不是"名单永远不可用"。
- 实例数可能随运行配置变化（某些检查点按配置启用/跳过），所以要写清对照的是哪次运行（本切片是 sr61 1200 帧 / afm761 1000 帧的 G3 记录）。
- 本条的适用范围是"计数对象是实例、文档却只列类型"；若文档数字只是随时间漂移（并未由名单推导），归 drift/carryover 两类已有条目，不要混写进本条。

## 失败信号（未来命中即该想起本条）

- 审计报告写「文档列了 5 个类型、数字写 5–6，量级一致 ⇒ confirmed」，没有展开到实例。
- 实际检查点数（ADR/日志）是文档数字的约 2 倍，却被归因为"文档笔误一两个"。
- 报告里的检查点清单每个类型只出现一次，但实现 grep 出该类型的多个 buffer/调用点。

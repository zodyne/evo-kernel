---
id: algommw-ui-range-skip-mask-from-cfar-config
type: fact
status: validated
scope: project:algommw
domain: ui-spec-audit
tags: [algommw, uidesign, ui, cfar, skip, range-bin, design-vs-implementation]
triggers:
  - "审查 algommw 屏 2（距离 FFT）的灰幕/skip 区画法，要判是规格问题还是默认配置问题"
  - "docs/uidesign.html 写灰幕只标实际 skip 区，界面却把大段有效距离门画灰（失败信号）"
  - "把 CFAR 的 skip 值接到 UI 灰幕，想预判 afm761 默认 profile 会画出多大范围"
  - "换 profile 后屏 2 灰幕覆盖范围突变，先怀疑渲染代码（失败信号：没先查 skip 参数）"
  - "审计结论写『默认配置把有效距离门全部画成跳过区』，要复核它是拿哪些实值算出来的"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23886-52c8-7040-bfb4-b82e104fbf4b
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [design-review-cross-check-implementation, algommw-cfar-range-skip-changes-noise-estimate, algommw-ui-probes-offscreen-sentinel]
---

# algommw 屏 2 的灰幕覆盖范围取决于 CFAR skip 实值：afm761 默认 profile 下被判成「有效距离门全画成跳过区」

## 主张

`docs/uidesign.html`（v2.3）对屏 2（距离 FFT）的灰幕只给了相对语义：「灰幕只标实际 **skip** 区」（`docs/uidesign.html:1282`），覆盖范围因此由当前 profile 的 CFAR skip 值决定。只读审计在 afm761 默认 profile 下取到的实值是 **384 个距离 bin、`skip_high=192`**，据此把「默认配置把有效距离门全部画成跳过区」列为屏 2 的第 1 条设计-实现偏差。结论：审这块灰幕时要把默认 profile 的 skip 实值代入覆盖范围，按「实际 skip 区」这句话去比文字或看示意图，判不出偏差。

## 为什么

规格用「实际 skip 区」这种相对措辞，把覆盖范围的定义权交给了运行期配置。默认 profile 的 skip 值与规格作者设想不一致时，链路不报错、单元测试也拦不住——界面只是把一大片有效距离门涂灰，读者据此会以为这些门无效/无数据。这种偏差只有在把 profile 实值代入渲染口径算范围时才显形。

## 证据（切片）

- 首条 user（切片截断）：审计范围 = `/Users/zodyne/Dev/algommw`（只读），对照 v2.3 `docs/uidesign.html` 的屏 1–4（ADC、range FFT、Doppler/DDM、CFAR）与实现。
- 末条 assistant（切片截断于 200 字，逐字）：`1. **屏 2 · 默认配置把有效距离门全部画成跳过区。** 规格要求灰幕只标实际 skip 区（docs/uidesign.html:1282）。AFM761 的 384 个距离 bin 中，skip_high=192`
- 基线取自同会话唯一一条命令：`$ git -C /Users/zodyne/Dev/algommw status --short --branch --untracked-files=no; git -C ... rev-parse --short HEAD` ↳ `## feat/adcr-replay-export  M README.md  M core/include/core/dpu/decouple/pair.h  M core/src/dpu/decouple/pair.c  M docs` —— 被审工作树含未提交改动，报告正文把基线写成 `536b33d`。
- 该审计全程只读：切片「写/改文件」段为空，末条 assistant 明示「未运行 GUI、测试或构建」，因此以上属源码级推导，不是渲染实测。

## 边界 / 反例

- 切片在 `skip_high=192` 处截断：`skip_low` 的取值与「全部画成跳过区」的推导过程都没取到，本条只保留该结论的原文措辞，不复述其算式。
- `384`（bin 数）与 `192`（`skip_high`）都是 afm761 默认 profile 的读数；sr61 或换 profile 后的值未取证，不要外推。
- 未跑 GUI/探针，灰幕的像素级范围没有实测；要把本条当「渲染 bug」用之前，先按 `algommw-ui-probes-offscreen-sentinel` 跑离屏探针确认。
- 本条不主张实现有 bug：规格只给了相对语义，偏差也可能应通过改默认 profile 或改规格措辞消除，方向未定。

## 失败信号（未来命中即该想起本条）

- 审 algommw 屏 2 灰幕只读规格文字/看截图，没查当前 profile 的 skip 实值。
- 换 profile 后灰幕覆盖范围突变，第一反应去查渲染/绘制代码。
- 看到「灰幕只标实际 skip 区」就判定实现符合规格，没有代入默认 profile 实值算覆盖比例。

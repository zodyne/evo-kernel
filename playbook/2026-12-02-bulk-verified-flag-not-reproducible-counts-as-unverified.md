---
id: bulk-verified-flag-not-reproducible-counts-as-unverified
type: lesson
status: validated
scope: global
domain: verification
tags: [verification, evidence, audit, re-derivation, gate]
triggers:
  - "接到一份 `verified: true` 覆盖全部条目的验收 JSON，准备据此放行门禁或写进结论"
  - "对同一批样本重跑审计脚本，结果与原产物的 verified 计数对不上（失败信号：原产物 100/100 verified，重放只有 43 条 CORRECT、57 条 UNVERIFIED）"
  - "旧验证产物没有留下逐条命令与结果，但被当成『已核验』引用"
  - "要区分『这条核查过且通过』与『这条没人核过、只是没报错』"
  - "批量核查成本高，想用整体 verified 字段替代逐条复算"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23554-dfe1-70a5-aa8a-8e4dbe57244a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [structure-only-pass-is-not-semantic-pass, keep-full-compare-json-not-only-tail]
---

# 批量产物里的 `verified: true` 不是证据：重放不出来的条目一律按 UNVERIFIED 记

## 主张（一句话）

一份验收 JSON 声称 100/100 条 `verified: true`，不等于这 100 条被逐条核实过；判据只能是**独立重放能否对每条给出 CORRECT**。本次对同一批 100 条直接调用边独立审计，首轮只复现出 `CORRECT 43 / UNVERIFIED 57`——与原产物的 100/100 直接冲突，因此旧产物的 verified 标志整体不能作为放行依据，必须按逐条重放结果重新计数。

## 为什么

`verified` 是**写入者自述的字段**，不是可执行的检查：它不携带命令、不携带目标提交、也不携带判据，重跑时无法被证伪。而「没报错 / 没查出错」与「查过且通过」在字段上长得一模一样，批量脚本一旦把默认值写成 true，就会产出 100% 通过的假象。唯一能抗这种漂移的做法是把每条结论绑到一条可重放的命令与结果上，重放不出来的条目保持 UNVERIFIED（未核验 ≠ 已证伪），而不是继承旧标志。

## 证据（切片命令 ↔ 结果，逐字；长输出有截断）

- 任务背景（首条 user）：先前 `docs/g1-3-clang-ast-review-v2.json` 的 100 条 `verified=true` **并非逐条实际验证**，因此不能沿用。
- 独立审计首轮：`python3 .atlas-gates/m1-evidence-repair/audit.py`
  ↳ `Counter({'UNVERIFIED': 57, 'CORRECT': 43}) compiler exit Counter({'0': 73, 'no command': 23, '1': 4})`
- 同一命令再跑一次：↳ 同样的 `Counter({'UNVERIFIED': 57, 'CORRECT': 43})`——重放结果稳定，说明 43 不是偶发抖动。
- 补探测后重算：`python3 .../macro_arg_820.py` 与 `annotate_v2.py`
  ↳ `{'CORRECT': 74, 'ERROR': 0, 'UNVERIFIED': 26}`——覆盖率是靠**补命令**提上去的，不是靠改标志。

## 反例 / 边界

- 这条不主张「旧产物一定错」：57 条 UNVERIFIED 里有一部分是审计方法不够（宏展开、多候选 TU），后来补探测转成了 CORRECT。它主张的是**在重放给出 CORRECT 之前，任何条目都不能算已验证**。
- 反向也不成立：重放通过只覆盖该条命令实际检查的范围（本例只核到调用者→直接被调函数，未逐项核对所有调用范围的结束字节），写结论时要把覆盖边界一起写出来。
- 若旧产物确实带逐条命令与结果，且能在当前提交上重放，则可以直接采信——判据是可重放，不是文件新旧。

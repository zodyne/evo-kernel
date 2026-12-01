---
id: multi-agent-audit-claim-reconcile
type: playbook
status: validated
scope: global
domain: agent-workflow
tags: [subagent, audit, verification, claims, fan-out, review]
triggers:
  - "一次 fan-out 多个审计 agent（每个负责一个主题），准备汇总它们的主张"
  - "各审计 agent 的 JSON 产出都有 findings/claim 清单，但没有任何一方被第二路核对"
  - "审计产出只剩每路的 summary，准备据此下结论（失败信号）"
  - "多路审计结论要写进报告，需要区分『单侧主张』与『双方吻合』"
  - "复核产出与审计产出对不上，需要一条可复算的吻合率（matched_claims）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c7-05ee-7184-a4b7-4bba04d40b2f
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [adversarial-review-repro-as-written, proposal-independent-review-before-curate, pi-subagent-task-outputs-in-tmpdir]
---

# 多路审计 agent 的产出要按 claim 与复核产出对账后再采信

## 主张

把审计任务 fan-out 给多个 agent（每路一个主题）后，不要按各路的 summary/findings 直接汇总下
结论；先另出一路复核产出，再用脚本把两侧的主张按 claim 逐条对账，得到可复算的吻合计数
（如 `matched_claims=16`），把「只有单侧提出」与「双方吻合」分开之后再采信。

## 为什么

每个审计 agent 的产出都是自证式的：它自己收集证据、自己下结论，fan-out 只把主题拆开，
不会自动产生任何一方对另一方的检查。claim 级对账把「单侧主张」变成可数、可复核的集合，
比读各 agent 的摘要更有判别力；分主题的审计摘要天然无法回答「这一条有没有第二方印证」。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

审计侧先落成 digest（6 路主题：`p0-reality` / `core-facts` / `bit-exact-contract` / `v1-gap` /
`p1-design` …），复核侧是**另一份** digest 文件：

```
$ cd /tmp/wfaudit && python3 - <<'EOF' > digest_verify.txt
import json,glob
names=['p0-reality','core-facts','bit-exact-contract','v1-gap','p1-design'…
  ↳    10635 digest_verify.txt ======…（切片截断）
```

随后用脚本把审计 JSON 与复核 JSON 按 claim 对账（`difflib`，审计侧取自 `0[0-5]_*.txt`）：

```
$ cd /tmp/wfaudit && python3 - <<'EOF'
import json,glob,difflib
audits={f:json.loads(open(f).read()) for f in sorted(glob.glob('0[0-5]_*.txt'))}
verifs=…
  ↳ 06_78f774cbc41411262953099414f46070.txt  <->  05_c0674de2c9f9705cdc547950c56a164a.txt  matched_claims=16 / audit_finding…（切片截断）
```

（审计侧同批 digest 为 `digest_audits.txt` 75662 字节、`digest_audits_short.txt` 55639 字节；
复核侧独立成 `digest_verify.txt` 10635 字节。）

## 边界 / 反例

- 切片只显示对账机制跑出了 `matched_claims=16`，**没有**显示分歧项清单或最终裁决——本条只
  主张流程（先对账再采信），不主张本次对账抓到了什么。
- 复核方若拿到的是审计方的结论而非原始材料/原始命令输出，对账只是抄写；同源复核会把审计方
  的偏差原样复制。
- 吻合 ≠ 正确：两侧同源偏见会一起错；分歧项和高影响主张仍要回原始证据或独立测量。
- 单主题、小影响面的审计不必强上第二路复核；成本应与主张要支撑的结论重量匹配。

## 失败信号（未来命中即该想起本条）

- 报告里引用的审计主张，追下去只有单路 agent 的 JSON，没有第二路产出或对账记录。
- 多路审计的收口只剩「各 agent summary 拼接」，没有任何 claim 计数或吻合率。
- 复核意见与审计意见措辞高度一致，看不出复核方自己动过原始材料（同源抄写信号）。

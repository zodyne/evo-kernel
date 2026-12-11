---
id: keep-full-compare-json-not-only-tail
type: lesson
status: validated
scope: global
domain: acceptance-artifacts
tags: [verification, json, artifacts, auditability, replay, reporting]
triggers:
  - "任务单要求把 JSON 报告 `tail -3` 存成 compare.txt 之类的摘要文本"
  - "验收产物里 compare.txt 只有几字节，事后查不到 findings / layers（失败信号：cat 出来只有 `}`）"
  - "复核上一轮对拍结论，找不到当轮完整的 compare 报告"
  - "写 RESULT-*.md 要引用逐层 findings，手上只剩被截断的报告"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24dee-4d29-772d-bfcf-af92b41ffb46
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [adc-replay-compare-exit-zero-not-layer-coverage, board-replay-completion-needs-manifest-and-nonzero-artifacts]
---

# 验收报告别只存 `tail -3`：JSON 收尾的 `tail -3` 会剩 8 字节，事后没法复核

## 主张

任务单要求"`compare.txt` 只保留 `tail -3`"时，要同时把**整份** JSON 另存一份（`compare-<run>.json`），报告里只做摘录。照 `tail -3` 存的结果是 8 字节的 `}` `}`：`first_unexplained_layer`、各层 `status`、`findings` 全丢了，验收完成后想复核任何一条结论都得重跑。

## 为什么

JSON 报告的末尾几行永远是收尾括号，`tail -3` 截到的信息量恰好是 0。而这类 compare 报告的判据恰恰在**中间**的 `layers` / `findings` 里（`L0 unavailable`、`L1 partial` 这类结论一丢，"通过"就成了无据之名）。截断式存档还会把复核成本推给下一个接手的人：他只能重跑一遍，而重跑可能拿不到同样的帧/同样的板端状态。

## 证据（切片命令 ↔ 结果，逐字）

- 截断后无法 grep：`T=out/adc_replay/board-20261207/r24-001 && grep -n "board_host\|findings\|status\|PASS\|FAIL" $T/comp…` → `=== size ===        8 out/adc_replay/board-20261207/r24-001/compare.txt`（8 字节，关键字一个都没命中）。
- 同一份 JSON 整份读得出来：`python3.14 … json.load(open(f"/tmp/compare…"))` → `===== r24-prior first_unexplained_layer: None available_frames: {'B': [400, …]}`、`L0: status=unavailable checks=[] findings=0  L1: status=partial checks=['board_cfar', 'tlv21_p6', …]`。
- 后续轮次改成整份另存：`cp /tmp/compare-r26-incoming.json out/adc_replay/board-20261208/r26-001/compare-r26-incoming.json`；r27 同样是 `cp /tmp/compare-r27.json out/adc_replay/board-20261208/r27-001/compare-r27-incoming.json`。
- 报告里的判据表能逐项写出来，靠的正是整份 JSON 里的 `layers`/`cfar`/`pair_info` 字段，而不是 `compare.txt`。

## 边界 / 反例

- 本次的 8 字节是"JSON 收尾括号"这一特定结构造成的；如果摘要对象是行式输出（如 timing 表），`tail -N` 是合理的，本条不反对截断本身。
- 任务单说"只留 tail"通常是想控制产物体积；整份 JSON 只有几十 KB 量级（本次 compare 报告可整份 `json.load`），不算负担。
- 与 `adc-replay-compare-exit-zero-not-layer-coverage` 配套：那条讲"别把 exit=0 当逐层通过"，这条讲"别把能证明层的证据自己截掉"。

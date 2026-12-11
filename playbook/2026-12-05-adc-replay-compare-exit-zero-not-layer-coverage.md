---
id: adc-replay-compare-exit-zero-not-layer-coverage
type: lesson
status: validated
scope: project:afm761
domain: verification
tags: [adc-replay, compare, exit-code, layer-coverage, acceptance]
triggers:
  - "准备把 `adc_replay compare` 的 exit=0 / first_unexplained_layer None 写成『逐层对拍通过』"
  - "compare 输出里 L0/L2/L3 是 unavailable、L1 只有 partial（失败信号：绿结论但层没比）"
  - "CI 闸门只取 compare 的进程退出码，不看 layers 字段"
  - "验收报告要写清楚这一轮对拍实际覆盖了哪几层"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [pairinfo-pass-must-report-missing-tlv23-frames, parity-spectra-skipped-not-compared, count-only-acceptance-gates-miss-value-drift]
---

# `adc_replay compare` 的 exit=0 只说明「没有未解释差异」，不说明逐层都比过

## 主张

`adc_replay compare` 返回 0 时，同一份输出仍自报 `layers {'L0': 'unavailable', 'L1': 'partial', 'L2': 'unavailable', 'L3': 'unavailabl…`。exit=0 + `first_unexplained_layer None` 的含义是「没有发现无法解释的差异」，不是「各层对拍通过」。写验收结论必须把 `layers` 字典一起抄出来，覆盖率另算。

## 为什么

`unavailable` 的层根本没参与比对，`partial` 的层只比了一部分；只报 exit=0 会让下游把「没比」读成「比过且一致」。本会话最终报告的主判据是 `pairinfo_cmp` 的逐点对账（四次 `mismatch 0`），compare 的 exit=0 只作为旁证——两者的覆盖面不是一回事。

## 证据（切片命令 ↔ 结果，逐字）

- 成功退出但层缺失：`python3.14 -m adc_replay compar…` → `exit=0 first_unexplained_layer None layers {'L0': 'unavailable', 'L1': 'partial', 'L2': 'unavailable', 'L3': 'unavailabl…`（r21-fast-m1 / cap3 / fastinj-m1 多次同形）。
- 帧级确有 match，但不是全层：同命令另一段输出 → `"frames": [ "status": "match", "board_only": 0, "status": "match", …`。
- 独立逐点判据另行给出：`for r in r21-reacq r21-fast-m1 …` → `r21-reacq total 7664 mismatch 0 half_bin 3  r21-fast-m1 total 7055 mismatch 0 half_bin 1 …`；收尾结论原话是 `主判据 PASS：pairinfo_cmp 四次全 PASS`。

## 边界 / 反例

- exit=0 并非无意义：它排除了「存在未解释差异」这一类；本条反对的是把它写成「逐层通过」。
- L0…L5 各层的具体定义本次切片没展开，别替它们编含义；只按输出里的 `status` 值原样报告。
- 若 compare 将来把 `unavailable` 改成硬失败或补上层定义，这条判据要按当次输出重读，不能沿用。
- 与 `parity-spectra-skipped-not-compared` 同型：跑完/退出 0 与「该通道真比过」是两件事，只是字段名不同。

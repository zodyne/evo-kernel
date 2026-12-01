---
id: xelatex-warning-line-compare-across-iterations
type: lesson
status: candidate
scope: global
domain: latex
tags: [xelatex, overfull, underfull, compile-log, verification]
triggers:
  - "改完 .tex 重新 xelatex，想判断某个排版告警是不是真的消掉了"
  - "编译 exit=0、PDF 也生成了，日志里却还有 Overfull / Underfull \\hbox（失败信号）"
  - "最后一次编译日志里 Underfull \\hbox (badness N) 与上一轮逐字相同（失败信号：这次修改没动到它）"
  - "交付摘要准备写『无 overfull 告警』，但日志里还有 Underfull 告警"
  - "多轮修 .tex，日志分别写到 /tmp/texN.log，需要拿前后两轮做对照"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a12f1d-a1be-740e-9538-07d112f1fde7
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [latex-tabularx-conversion-must-flip-end-tag, latex-log-undefined-grep-hits-font-warnings]
---

# xelatex 的排版告警跨轮对比：同一条告警行逐字复现 = 这次修改没动到它

## 主张

判断一次 `.tex` 改动是否真的修掉了排版告警，要比对前后两轮编译日志里的**同一条告警行**（告警类型 + 行号 + badness/pt 数值），而不是看 `exit=0` 或「PDF 生成了」。本会话一次批量间距替换（`第 2.5 周` → `第2.5周` 等）前后，`Underfull \hbox (badness 2582) in paragraph at lines 57--57` 逐字复现，说明该告警没有被这次替换动到；而首轮编译在返回 `exit=0` 的同时日志里就有 `Overfull \hbox (38.47536pt too wide) in paragraph at lines 47--68`。

## 为什么

`-halt-on-error` + `exit=0` 只说明 TeX 跑完并写出了 PDF；Overfull/Underfull 是 log-only 信号，不影响退出码。修改后告警可能消失、可能换行号/换数值、可能原样保留——「原样保留」恰恰说明改动没触及病灶。把每轮日志分开留（如 `/tmp/tex2.log`、`/tmp/tex3.log`、`/tmp/tex5.log`）并回读同一告警行，是区分「修掉了」与「改到别处」的最便宜判据。

## 证据（切片命令 ↔ 结果）

- `xelatex -interaction=nonstopmode -halt-on-error "地面近程无人机探测_任务计划表.tex" > /tmp/tex2.log 2>&1; echo ...` → `exit=0 Overfull \hbox (38.47536pt too wide) in paragraph at lines 47--68`（编译成功与超宽告警并存）。
- 后续一轮 `... > /tmp/tex3.log ...` → `exit=0 ... Output written on 地面近程无人机探测_任务计划表.pdf (2 pages)`（该轮输出尾部没有 Overfull 行）。
- `... > /tmp/tex5.log ...` → `exit=0 Underfull \hbox (badness 2582) in paragraph at lines 57--57 Output written on ... (2 pages)`。
- 对 `.tex` 做批量文本替换（`("第 2.5 周","第2.5周")` 等）后重编译 → `patched exit=0 Underfull \hbox (badness 2582) in paragraph at lines 57--57 Output written on ... (2 pages)`：行号与 badness 与上一轮逐字相同。

## 边界 / 反例

- Underfull（拉伸不足）与 Overfull（溢出到版心外）是两类告警；本会话最终交付摘要只声明「无 overfull 告警」（日志里 Underfull 仍在）。若验收口径要求「零告警」，必须把 Underfull 单列，不能用「无 overfull」代替「无告警」。
- 告警行可能因前面内容增删而漂移：本次两轮恰好同行号同 badness；行号变了时应按告警类型 + 数值 + 上下文一起比。
- 段落级小 Overfull 是否必须清零取决于交付标准；本条只主张「日志行跨轮对比」这个判据本身，不给出阈值。

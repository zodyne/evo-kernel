---
id: python-print-whole-file-persisted-output
type: lesson
status: candidate
scope: global
domain: agent-tooling
tags: [bash, python, output-limit, persisted-output, rg, head]
triggers:
  - "在 Bash 里用 python3 -c 读取并 print 整个源码/配置文件"
  - "工具结果只剩 <persisted-output> Output too large …（失败信号：内容没进上下文）"
  - "想核对某个脚本里改过的几行，准备把整文件打印出来"
  - "要判断输出被转存后原文还在不在"
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b2ad9003-85bb-4b7c-ab8d-4a9d864b56bd
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: []
---

# 别用 python print 整个源码文件：会变成 319KB 的 persisted-output，内容不进上下文

## 主张

在 Bash 里用 `python3 -c` 读取并 `print` 整个源码文件，会触发工具输出上限，结果只返回 `<persisted-output> Output too large (319.1KB)` 和落盘路径，文件内容不进上下文；核对源码应先用 `rg -n`、`sed -n`、`head` 精确取行，或只打印目标片段。

## 为什么

把整文件送进 stdout 并不能保证你看到它：超过阈值后 harness 只回一条转存提示，等于这一步没读到任何内容，还占掉一次工具调用。精确取行（先 `rg -n` 定位再 `sed -n 'a,bp'`）既避免超限，也让证据里带行号。

## 证据（切片命令 ↔ 结果）

- 命令（切片原样，尾部截断）：`cd ".../workspace/scripts" && python3 -c "from pathlib import Path; p = Path('gen_w32_report.py'); s = p.read_t…`
- 结果：`<persisted-output> Output too large (319.1KB). Full output saved to: /Users/zodyne/.claude/projects/-Users-zodyne-Docume…`
- 同一会话里改用 `rg -n` / `head -60` / `sed -n '499,721p'` 的读取都正常返回了目标行（如 `330: apply_cell(c, "SUC221 无人机避障雷达 — 软件算法阶段性汇报"`）。

## 边界 / 反例

- 本次只看到 persisted 提示，切片里没有回读该保存路径；不能据此断言内容丢失——工具结果已落盘，可按 `claude-code-tool-results-recover-from-disk` 再取。
- `319.1KB` 是本次文件大小；触发阈值未测，不要把它当固定上限。
- 若确实需要全文语义（如整体审阅），应分段读取或先复制到临时文件再用专用工具处理，而不是一次 print。

---
id: doom-cli-verbose-output-redirect-and-filter
type: lesson
status: candidate
scope: global
domain: emacs-doom
tags: [doom, emacs, doom-doctor, doom-sync, output-volume, context]
triggers:
  - "要跑 doom doctor / doom sync 排查 Doom 配置"
  - "doom doctor 直接跑被工具报 Output too large（失败信号：本机实测 234KB）"
  - "对有输出上限的 agent 会话 grep doom 日志，grep 结果本身挤爆上下文（失败信号）"
  - "只想看 doom doctor 的 ! / > 摘要行，不要全部缩进明细"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:cee62938-4c6d-4297-a609-4e21f9056be3
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [doom-local-per-version-artifacts, doom-native-comp-first-start-not-hang, claude-code-tool-results-recover-from-disk]
---

# Doom CLI（doctor/sync）输出量足以挤爆会话：先落盘再窄过滤

## 主张

`doom doctor` / `doom sync` 的输出与日志量远超预期：本机实测 `doom doctor 2>&1 | head -80`
仍被工具报 `Output too large (234KB)`；对 `doom sync` 日志跑
`grep -n -i "error\|warn\|fail"` 也直接产出 199.8KB（被落盘）。
正解：`doom doctor --no-color < /dev/null > <file>`（sync 同理落盘），再在文件上窄过滤读取——
如 `grep -v '^    '` 去掉缩进明细、配 `grep -n` 定位，不要让原始输出进会话上下文。

## 证据（本会话命令 ↔ 结果）

- `doom doctor 2>&1 | head -80` → `<persisted-output> Output too large (234KB)`。
- 改法：`doom doctor --no-color < /dev/null > $S/scratchpad/...` 后再 `grep -v "^    " | head -40`
  → 得到 `The doctor will see you now... ! Detected a development version of Emacs (31.1) ...` 摘要。
- `grep -n -i "error\|warn\|fail" $S/doom-sync.log` → 同样触发 `Output too large (199.8KB)`。

## 边界 / 反例

- 234KB 这条阈值属本机工具层（Claude Code Bash 的输出上限），不同 harness 数值不同；
  但「doom CLI 输出啰嗦、先落盘再过滤」与 harness 无关。
- `< /dev/null` 用于非交互执行；在交互终端里直接跑无此问题。

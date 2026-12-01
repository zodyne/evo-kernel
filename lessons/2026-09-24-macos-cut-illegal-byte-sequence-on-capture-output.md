---
id: macos-cut-illegal-byte-sequence-on-capture-output
type: lesson
status: candidate
scope: global
domain: macos
tags: [macos, cut, utf-8, illegal-byte-sequence, tmux, capture-pane, ansi]
triggers:
  - "macOS 上把 tmux capture-pane / 终端捕获直接喂给 cut -c"
  - "cut 报 `cut: stdin: Illegal byte sequence` 且整条命令 exit 1（失败信号）"
  - "管道里混着 ANSI 逃逸与不完整多字节字节，cut 前几步看着都正常"
  - "要从带 24-bit 色序列的 TUI 输出里按字符数截片段"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:62610bf5-8c58-4780-bd2a-576e9e1f5360
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [nvim-render-verify-via-tmux-capture-pane, macos-bsd-cat-no-dash-a]
---

# macOS 的 `cut -c` 遇到 terminal 捕获里的非法 UTF-8 会直接 exit 1

**主张**：macOS 自带 `cut` 在 UTF-8 locale 下按字符切流（`-c`）时，遇到非法多字节字节序列会直接报
`cut: stdin: Illegal byte sequence` 并 exit 1。`tmux capture-pane` 的输出里混有 ANSI 序列与不完整的多字节字符，
正好触发——本会话两次踩中，整条复合命令因此报废。

## 证据（2026-09-24 本会话，命令 ↔ 结果）

- `grep -n '────' cap_tmux.txt | cat -v | cut -c1-120`
  → `✗ Exit code 1 cut: stdin: Illegal byte sequence 27:^[[38;5;59m`（已经过 `cat -v` 仍在 `────` 这类多字节字符处炸）。
- 另一条对 tmux 捕获做 `cut` 的复合命令同样 `✗ Exit code 1 … cut: stdin: Illegal byte sequence`，
  输出前段还带着 24-bit 色序列（`^[[38;2;26;27;38m<LINE>`）。
- 改走「提取物落盘 + `rg` 有界匹配」后成功：`strings -n 6 "$B" > …/scratchpad/cc.txt`，再
  `rg -o '.{0,150}to cycle.{0,150}' cc.txt` / `rg -c 'to cycle' cc.txt` 都正常返回。

## 判据

1. 不要在 capture-pane 的原始流上直接 `cut -c`；先落盘再处理，或改用能限定输出宽度的方式（`rg -o` 带上下文的模式）。
2. 看到 `cut: stdin: Illegal byte sequence` 时，**先怀疑输入含非法 UTF-8，而不是命令写错**：它不会留下半截可用输出，
   exit 1 会顺带中断 `;` / `&&` 链，失败点看起来像在后面几步。
3. 报错文本里 `Illegal byte sequence` 是 BSD `cut` 的 locale 相关行为；换字节模式（如 `LC_ALL=C`）是标准替代路线，
   **但本会话没有验证**，这里只背「落盘 + `rg` 有界提取」这条。

## 边界 / 反例

- `cat -v` 并不能消掉所有高位字节：有效的多字节字符会原样通过、只有控制字符被转义，
  所以「`cat -v` 过了」并不等于后面的 `cut` 就安全。
- 本条是 BSD `cut` 的实测；GNU coreutils 的 `gcut` 行为未在本会话验证。

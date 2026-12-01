---
id: zsh-history-byte-safe-read
type: lesson
status: candidate
scope: global
domain: macos
tags: [zsh, history, illegal-byte-sequence, sed, cut, python3, bytes, locale]
triggers:
  - "sed/cut 直接吃 ~/.zsh_history 报 `illegal byte sequence`，整条复合命令 exit 1（失败信号）"
  - "要按时间戳/主机名从 shell 历史里捞取证命令，管道里 `sed -n` 一上就炸"
  - "`grep ~/.zsh_history 2>/dev/null` 恒为空，准备下结论『历史里没有这条命令』（失败信号：没确认工具本身是否被 locale 掐死）"
  - "要在 macOS 上写解析 shell 历史的脚本，先定一条字节安全的读法"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4d95abb5-1349-4da4-be12-31808ce7a06e
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [zsh-history-epoch-timestamp-decode-date-r, macos-cut-illegal-byte-sequence-on-capture-output]
---

# `~/.zsh_history` 含非法 UTF-8 字节：用 python3 按 bytes 读，别拿 sed/cut 直接吃

**主张**：macOS（UTF-8 locale）下 `~/.zsh_history` 里混有非 UTF-8 字节时，BSD `sed`/`cut` 会直接中止——本会话解析历史时间戳的管道报 `sed: RE error: illegal byte sequence`（同一输出里还有 `cut: stdin: Illegal byte sequence`），整条复合命令报废。同一文件改用 `python3` 以 `open(p,"rb").read()` 按 bytes 读，立刻拿到 `size: 124415   NUL bytes: 0` 与 `192\.168\.10` 的 **9 处命中**（含 `: 1788140194:0;ping <lan-ip>`）。

**为什么**：shell 历史按字节原样落盘，里面可能有任意编码的粘贴内容与控制字符；BSD 文本工具在 UTF-8 locale 下按字符解码，遇到非法多字节序列不是跳过而是报错退出（exit 1 还会顺带打断 `;`/`&&` 链）。python 的 bytes 路径不做解码，能保证「文件里有什么就拿到什么」。

**证据（会话 4d95abb5 命令 ↔ 结果）**：
- 失败：`tail -30 ~/.zsh_history | while IFS= read -r l; do ts=$(echo "$l" | sed -n 's/^: \([0-9]*\)...' ...); done` → 输出里出现 `sed: RE error: illegal byte sequence` 与 `cut: stdin: Illegal byte sequence`。
- 成功：`python3 -c '... open("/Users/zodyne/.zsh_history","rb").read() ...'` → `size: 124415  NUL bytes: 0`，随后 `=== 192\.168\.10 : 9 matches ===` 并逐条打印匹配行。
- 未验证旁路：中途加 `LC_ALL=C` 前缀的几轮 `grep` 不再报 illegal byte sequence，但显示为空，与 python3 的 9 处命中对不上（原因未定位）——所以本条不把 `LC_ALL=C` 当已验证路线推荐。

**边界 / 反例**：
- 只影响「文本工具的解码路径」：文件没有整体损坏，python3/bytes、`strings` 之类仍可用。
- 不要把 `grep ... 2>/dev/null` 的空结果当「历史里没有这条命令」：本会话早期几轮就是这个形态，后来 python3 在同一文件命中 9 处——结论下早了，要先确认工具没被 locale 掐死。
- related 的 `macos-cut-illegal-byte-sequence-on-capture-output` 讲的是「tmux 捕获流喂 cut」；那条的「落盘再处理」对本文件不适用（非法字节就在文件里），字节读 / 换 locale 才是这里的解法。
- `LC_ALL=C` 理论上把解码降为单字节、绕开非法多字节判定，但本会话未取得一致证据；要用得自己先对着一个已知命中的模式验证。

**失败信号（未来命中即该想起本条）**：文本工具在 `~/.zsh_history` 上以 `illegal byte sequence` 退出；或 grep 空手而归却没有「工具没被 locale 掐死」的确认。

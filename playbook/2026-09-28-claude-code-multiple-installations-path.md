---
id: claude-code-multiple-installations-path
type: playbook
status: validated
scope: global
domain: claude-code
tags: [multiple-installations, native-install, npm-global, claude-update, type-a]
triggers:
  - "claude update 输出 Warning: Multiple installations found（失败信号）"
  - "本机同时存在 ~/.local/share/claude/versions/ 与 npm 全局 @anthropic-ai/claude-code 两份 claude"
  - "要更新 / 换版本 / 对 claude 二进制做 strings 取证，却不确定操作的是哪一份安装"
  - "claude --version 与某个安装目录下的版本对不上，想先确认 PATH 实际生效的那份"
  - "换版本后行为没变，怀疑改到的是没在 PATH 上生效的另一份安装（失败信号）"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d0523383-1e37-423d-b19c-091e8d577b59
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: []
---

# `claude update` 报 Multiple installations found：先用 `type -a claude` 确认生效安装

## 主张

macOS 上 claude 可以同时存在两份安装：native（二进制在 `~/.local/share/claude/versions/<ver>`，PATH 入口 `~/.local/bin/claude`）与 npm 全局（`/opt/homebrew/lib/node_modules/@anthropic-ai/claude-code`）。`claude update` 会打印 `Warning: Multiple installations found - npm-global-o…` 警告。做更新、切版本或对二进制做 strings 取证之前，先 `type -a claude` 确认 PATH 上实际生效的是哪一份（本例为 native 入口），避免对着不生效的那份操作或下结论。

## 证据（命令 ↔ 结果）

- `claude update` → `Current version: 2.1.273 Checking for updates to latest version... Warning: Multiple installations found - npm-global-o...`
- `type -a claude` → `claude is /Users/zodyne/.local/bin/claude`（PATH 生效的是 native 入口）
- `ls -la ~/.local/share/claude/versions/2.1.273` → 存在（212228880 字节可执行文件）
- `ls -la /opt/homebrew/lib/node_modules/@anthropic-ai/claude-code` → 存在（另一份 npm 全局安装）
- 更新后 `claude --version` → `2.1.281 (Claude Code)`，`~/.local/share/claude/versions/2.1.281` 二进制出现

## 边界

- 切片里该警告与 npm 包版本的输出被截断（`- npm-global-o...`），完整后缀与 npm 那份的版本号未落在证据里，不要引用未见原文。
- 本例只确认了「PATH 生效的是 native」；npm 全局那份是否随 `claude update` 一起变、要不要卸载，本次未验证。
- 版本号与路径是 2026-09-24 本机观测，换机器/换安装方式后重新确认。

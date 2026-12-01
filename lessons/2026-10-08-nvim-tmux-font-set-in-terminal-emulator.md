---
id: nvim-tmux-font-set-in-terminal-emulator
type: lesson
status: candidate
scope: global
domain: terminal-fonts
tags: [nvim, tmux, ghostty, font, guifont]
triggers:
  - "要把某个字体同时用到 ghostty + nvim + tmux"
  - "在 nvim 配置里找 guifont / 在 tmux 配置里找字体项，一无所获（失败信号）"
  - "终端里的 nvim/tmux 字体或字号不对，想分别给它们设字体"
  - "换了终端字体后，纠结要不要同步改 nvim/tmux 配置"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:34eb15fe-38d2-41b6-8fad-66165f27f6f8
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [ghostty-font-family-fallback-append, nvim-config-live-dir-is-dotfiles-symlink]
---

# 终端里的 nvim/tmux 没有独立字体设置：字体只由终端模拟器决定

**主张**：跑在终端模拟器（本机 Ghostty）里的 nvim 和 tmux 不持有字体配置——字体族名/字号只由终端的 `font-*` 配置决定。所以「把 Emacs 的字体用到 ghostty + nvim + tmux」实际只需改 Ghostty 一处，去 nvim/tmux 配置里找字体入口是白费功夫。

**为什么**：本会话按此结论收口——唯一被写的文件是 `~/Dev/dotfiles/config/ghostty/config`；对 nvim 配置做字体相关检索只命中一条与终端字体无关的 HTML/CSS（`html_card.lua` 里的 `font-family: -apple-system,...`），说明 nvim 侧没有终端字体配置；`~/.config/neovide` 不存在，本机没有 GUI nvim 客户端。

**边界 / 反例**：
- `guifont` 是 GUI 客户端（neovide 等）的设置，不是终端 nvim 的；本机未装 neovide，切片没有 GUI 侧对照，不要据此断言「nvim 永远不能设字体」。
- 切片里 tmux 配置的输出被截断，不能引用其内容；tmux 部分的依据是「本会话未写 tmux 配置，问题在 Ghostty 侧解决」，不是对 tmux.conf 的正面检查。

**证据（本会话命令 ↔ 结果）**：
- 首条 user 问：Emacs 字体（@.config/doom/config.el）能否配给 ghostty + nvim + tmux
- `rg -n -i 'guifont|font|neovide|vim.g.gui' ~/.config/nvim --glob '*.lua' --glob '*.vim'` → 唯一命中 `lua/configs/html_card.lua:19: font-family: -apple-system,...`（非终端字体）
- `ls -la ~/.config/ghostty ~/.config/nvim ~/.tmux.conf ~/.config/tmux ~/.config/neovide` → `ls: /Users/zodyne/.config/neovide: No such file or directory`
- 写/改文件仅一处：`/Users/zodyne/Dev/dotfiles/config/ghostty/config`
- 末条 assistant：Ghostty `font-size` 改成 15，`+validate-config` 通过，`+show-config` 里 `font-size = 15`

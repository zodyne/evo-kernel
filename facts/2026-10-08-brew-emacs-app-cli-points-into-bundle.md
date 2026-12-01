---
id: brew-emacs-app-cli-points-into-bundle
type: fact
status: validated
scope: global
domain: macos-tooling
tags: [emacs, homebrew, emacs-app, macos, app-bundle, version]
triggers:
  - "在 macOS 上排查 Doom/Emacs，要确认命令行 emacs 到底是哪个二进制、哪个版本"
  - "brew list 里只有 emacs-app 没有 emacs formula，怀疑 CLI 和 GUI 是不是两套"
  - "emacs --version 报 Development version / HEAD branch，怀疑装错或有多版本冲突"
  - "GUI 与 CLI 行为不一致，要核对两者是否同一二进制"
  - "换 Emacs 版本（比如从 30.2 到 31.1）前想确认 brew 装的是哪一个"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4b21b2ad-5038-4f1a-a479-20e9b04dc643
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [doom-local-per-version-artifacts]
---

# Homebrew emacs-app：/opt/homebrew/bin/emacs 是指向 Emacs.app 内二进制的符号链接，CLI 与 GUI 同一版本

**主张**：本机用 Homebrew cask `emacs-app` 装 Emacs 时，`/opt/homebrew/bin/emacs` 不是独立的命令行构建，而是指向 `/Applications/Emacs.app/Contents/MacOS/Emacs` 的符号链接；`brew list --versions` 只列 `emacs-app 31.1`。因此 `emacs --version` 输出的 `GNU Emacs 31.1 Development version fac653279dcb on HEAD branch` 就是 GUI 那个版本——CLI 与 GUI 共用同一二进制，排查 Doom 时不存在「CLI 一套版本、GUI 另一套」的偏差。

**为什么**：cask 把 `.app` 安装到 `/Applications` 并做 CLI 软链；`emacs --version` 报 Development version 是因为 emacs-app 的 31.1 本身就是 HEAD 构建，不是装错。

**证据（本会话命令 ↔ 结果）**：
- `brew list --versions | grep -i emacs; brew tap | grep -i emacs; readlink -f /opt/homebrew/bin/emacs` → `emacs-app 31.1`，软链解析为 `/Applications/Emacs.app/Contents/MacOS/Emacs`。
- `which -a emacs; emacs --version` → `/opt/homebrew/bin/emacs`、`GNU Emacs 31.1 Development version fac653279dcb on HEAD branch; build date 2026-08-24`。
- `ls /Applications/Emacs.app/Contents/Frameworks/native-lisp/` → `31_1-032f33bc 31_1-38fe94a6`（app 自带与 31.1 对应的 native-lisp）。

**边界/反例**：这是本机（Apple Silicon + brew cask emacs-app）的事实。若换用 `brew install emacs`（终端 formula）或 emacs-mac，路径与版本体系不同，`readlink -f` / `brew list --versions` 的结果不能照搬。

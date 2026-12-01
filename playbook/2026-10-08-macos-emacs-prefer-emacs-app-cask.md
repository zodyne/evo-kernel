---
id: macos-emacs-prefer-emacs-app-cask
type: playbook
status: validated
scope: global
domain: macos
tags: [emacs, macos, homebrew, cask, install]
triggers:
  - "macOS 上要装 GNU Emacs，不想从源码编译"
  - "brew 的 emacs / emacs-app / emacs-plus / emacs-mac 该选哪个（失败信号：分不清 formula 与 cask 是否要编译）"
  - "机器上 `command -v emacs` 无输出（rc=1）但存在 ~/.config/emacs，纠结算不算已安装"
  - "需要官方纯净 universal 构建的 Emacs（emacsformacosx）而不是第三方 fork"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11540-a13f-77c4-a1af-391bf5dd911b
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# macOS 装当前版 GNU Emacs：优先 brew cask `emacs-app`（emacsformacosx 官方预编译 universal 构建）

**主张**：macOS 上想免编译拿到跟进主线的 GNU Emacs，优先 `brew install --cask emacs-app`——本会话（2026-10-07）cask 元数据显示 `version 31.1`、`url: https://emacsformacosx.com/emacs-builds/Emacs-31.1-universal.dmg`，是 emacsformacosx 的官方纯净 universal 构建。对比路径：`emacs-plus@31` 虽是 31.1 但是 formula，`depends_on "make" => :build`、`depends_on "autoconf" => :build`（需本机编译）；railwaycat `emacs-mac` 版本停在 29.4。另外，机器上可能根本没有 emacs（Cellar / `/Applications` 无命中、`command -v` rc=1），而 `~/.config/emacs` 目录存在**不代表**已安装——判断是否安装看 `command -v`，别用配置目录。

**为什么**：Homebrew 里 formula 与 cask 是两条不同安装路径：cask 落地的是预编译 dmg，formula 拉源码构建。会话先确认系统/brew 均无 emacs 后，选了 cask 这条免编译路线。

**证据（本会话切片，命令 ↔ 结果）**：
- `brew info --cask --json=v2 emacs-app` → `CASK emacs-app 31.1 | url: https://emacsformacosx.com/emacs-builds/Emacs-31.1-universal.dmg | minOS: {}`
- `curl https://emacsformacosx.com/` → `<h1 id="title">GNU Emacs For Mac OS X</h1>`、`<h2>Pure builds of Emacs for Ma...`
- `emacs-plus@31.rb` → `class EmacsPlusAT31 < EmacsBase  init "31.1", sha256: ...` 且 `depends_on "make" => :build`、`depends_on "autoconf" => :build`
- `command -v emacs emacsclient` → `rc=1`（同时 `ls -d ~/.emacs.d ~/.config/emacs ~/.doom.d` 命中 `~/.config/emacs`）；`ls -d /opt/homebrew/Cellar/*emacs* /Applications/Emacs*.app` → `none found`
- 末条 assistant：`好，就装最快的那条路：brew cask emacs-app（31.1 官方纯净 universal 构建，免编译）。开始安装：`

**边界 / 未验证**：
- 切片里 `brew install --cask emacs-app` 只有命令、没有结果（会话在安装处结束）——**安装是否成功、耗时多少均未验证**；「免编译 / 最快」是基于「dmg 预编译 vs formula 源码构建」的推理，不是实测 benchmark。
- cask 元数据是 2026-10-07 的 31.1；版本会随 cask 更新，复用前先 `brew info --cask emacs-app` 核对。
- `brew search emacs` 还列出 `emacs-app@nightly`、`emacs-app@pretest` 等变体，未逐一核对版本；本条只针对主 cask。
- emacsformacosx 构建的签名 / 公证状态未在切片内检查。

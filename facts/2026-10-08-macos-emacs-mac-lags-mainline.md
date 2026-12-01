---
id: macos-emacs-mac-lags-mainline
type: fact
status: validated
scope: global
domain: macos
tags: [emacs, macos, homebrew, emacs-mac, version]
triggers:
  - "在 macOS 上挑选 Emacs 分发（emacs-app / emacs-plus / railwaycat emacs-mac / macports）"
  - "想用新版 Emacs 的功能或对照新版行为，却打算装 railwaycat 的 emacs-mac"
  - "emacs-mac 装出来版本比预期旧（失败信号：cask version 停在 emacs-29.4-mac-10.1）"
  - "评估 mituharu/emacs-mac 是否还在跟进 GNU Emacs 主线"
  - "调研 macOS 上有哪些 Emacs 版本渠道，怀疑各渠道版本不同步"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11540-a13f-77c4-a1af-391bf5dd911b
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# macOS 上 railwaycat emacs-mac 明显落后 GNU Emacs 主线；选它之前先查 cask/tags 的 version

**主张**：macOS 选 Emacs 分发时，不要假设 railwaycat 的 `emacs-mac` 跟得上主线。本会话（2026-10-07 快照）实测 `emacs-mac` cask 的 `version` 是 `emacs-29.4-mac-10.1`，其 bitbucket tags 按时间倒序的第一条同为 `emacs-29.4-mac-10.1`（2025-03-31）；而同期主线已是 31.1（brew formula `emacs` stable 31.1、ftp.gnu.org 有 `emacs-31.1.tar.xz`、`emacs-plus@31` 的 `init "31.1"`、macports `emacs-app` version 31.1）——落后两个大版本。要新版行为/功能就别默认选 emacs-mac；判断前拉 cask 的 `version` 字段或 `api.bitbucket.org/2.0/repositories/mituharu/emacs-mac/refs/tags?sort=-target.date` 核实，别看名字猜。

**为什么**：emacs-mac 是基于主线旧版的 macOS 原生 fork，有自己的发布节奏，与上游 Homebrew formula / `emacs-app` cask 不同步；本会话是把 brew formula、ftp.gnu.org、emacs-plus、macports 四个渠道并行核对后才看出这段落差，单看一个渠道会误判「macOS 上能装到的就是最新版」。

**证据（本会话切片，命令 ↔ 结果）**：
- `curl ...raw.githubusercontent.com/railwaycat/homebrew-emacsmacport/master/Casks/emacs-mac...` → `cask 'emacs-mac' do  version 'emacs-29.4-mac-10.1'`
- `curl ...api.bitbucket.org/2.0/repositories/mituharu/emacs-mac/refs/tags?pagelen=50&sort=-target.dat...` → `emacs-29.4-mac-10.1 | 2025-03-31T07:07:54+00:00 emacs-29.1-mac-10.0 | 2023-08-05T07:18:11+00:00`
- 主线对照：`brew formula versions emacs {'stable': '31.1', 'head': 'HEAD', 'bottle': True}`；`curl ftp.gnu.org/gnu/emacs/` → `emacs-30.1.tar.xz emacs-30.2.tar.xz emacs-31.1.tar.xz`；`emacs-plus@31` → `init "31.1"`；macports → `{"name":"emacs-app","version":"31.1",...}`。

**边界 / 反例**：
- 这是 2026-10-07 的快照；emacs-mac 之后可能发布新 tag，复用前重查 tags。
- `emacs-29.4-mac-10.1` 是 emacs-mac 的 port 版本号，不能据此推断它的功能集合与主线 29.4 完全等价——本条目只证明版本落后，不比较功能差异。
- 该 tags 输出在切片中只显示了两条，按 `sort=-target.date` 首条即最新；若接口排序参数行为变化，需重新确认。

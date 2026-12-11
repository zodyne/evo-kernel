---
id: brew-cat-cask-source-missing-fetch-raw-rb
type: lesson
status: validated
scope: global
domain: homebrew
tags: [homebrew, cask, brew-cat, tap, raw-github, 源码]
triggers:
  - "brew cat --cask <名字> 报 source doesn't exist on disk，提示 the tap hasn't been tapped"
  - "brew info --cask 查得到版本号和 URL，brew cat 却打不开这个 cask 的源码（失败信号）"
  - "想读某个 cask 的 .rb 确认下载 URL / sha256 / uninstall 段，本机没有 tap 副本"
  - "brew search 时看到 Downloading Homebrew API data，说明走的是 API 而不是本地 tap"
  - "改装/核对 cask 安装脚本，需要拿到 GitHub 上 homebrew-cask 仓库的原始 rb"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23abb-9407-77dd-b0e7-e42a06711173
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [cask-bundled-cli-version-not-app-version]
---

# brew cat --cask 在这台机器上读不到源码：改 curl homebrew-cask 的 raw rb

## 主张

`brew cat --cask <name>` 依赖本机有 homebrew-cask tap 的磁盘副本；本机走的是 API 模式（`brew search` 时会先 `Downloading Homebrew API data`），没有那份副本，于是 `brew cat` 直接报错，而 `brew info --cask` 仍然能给出完整元数据。要读 cask 的 .rb，直接 curl `https://raw.githubusercontent.com/Homebrew/homebrew-cask/HEAD/Casks/<首字母>/<name>.rb`。

## 证据（切片命令 ↔ 结果）

- `$ brew info --cask topnotch 2>&1 | head -30` → `==> topnotch (TopNotch): 1.3.2 (auto updates) Utility to hide the notch https://topnotch.app/ Not installed`（元数据齐全）。
- `$ brew cat --cask topnotch 2>&1 | head -40` → `Error: topnotch's source doesn't exist on disk. The name may be wrong, or the tap hasn't been tapped. Instead try: brew …`（同一条 cask，源码读不到）。
- `$ curl -sL https://raw.githubusercontent.com/Homebrew/homebrew-cask/HEAD/Casks/t/topnotch.rb` → `cask "topnotch" do  version "1.3.2"  sha256 "bedf07c46884e7c6bf43482fd48061beaf2f032a1e8bb23b422d55b85963e3d7"  url …`（拿到原始 rb，version/sha256 与 `brew info` 一致）。
- 会话开头 `brew search --cask forehead` 的输出里带 `Warning: packages.arm64_sequoia.jws.json: update failed, falling back to cached versio…` —— 本机 Homebrew 的元数据来自下载的 JSON（API）＋缓存，印证「有元数据、无 tap 源码」。

## 为什么

`brew info` / `brew search` 读的是 API 下发的 JSON，`brew cat` 却要求磁盘上真有 `Casks/t/topnotch.rb` 这个文件。API 模式下两者不再同源，所以「info 能查」不能推出「cat 能读」。而 raw.githubusercontent 上 homebrew-cask 是 HEAD 跟踪的，永远是当前版本。

## 边界 / 反例

- 路径按 cask 名首字母分目录（`topnotch` → `Casks/t/topnotch.rb`）；名字首字母变了路径就错。第三方 tap 的 cask 要换成对应 tap 仓库的 raw 路径，不能套 homebrew-cask。
- 本次只验证了 `--cask`；formula 没有实测。
- raw rb 是上游当前 HEAD，可能与本机已装版本不同（需要「我装的那版」时以 `/Applications/*.app/Contents/Info.plist` 或 `brew info --cask` 的版本号为准）。

## 失败信号

- `brew cat --cask X` 报 `Error: … source doesn't exist on disk. The name may be wrong, or the tap hasn't been tapped.`，同时 `brew info --cask X` 正常。
- 想确认 cask 的真实下载 URL / sha256 / uninstall 残留清单，却只有 `brew info` 的一行摘要。

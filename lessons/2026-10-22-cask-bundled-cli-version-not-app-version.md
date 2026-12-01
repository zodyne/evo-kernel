---
id: cask-bundled-cli-version-not-app-version
type: lesson
status: candidate
scope: global
domain: macos-tooling
tags: [homebrew, cask, macos, version, cli, app-bundle, coteditor]
triggers:
  - "用 Homebrew cask 装完 GUI 应用后，要确认实际装到的版本"
  - "cask 自带命令行工具的 --version 与 brew info --cask 显示的版本对不上（失败信号：把 CLI 版本当成 App 版本写进报告）"
  - "排查 macOS 应用版本 / 判断升级是否成功，手上只有 `xxx --version` 的输出"
  - "要回答『这个 App 装的是哪个版本』，而它的 CLI 是指向 .app 内部的符号链接"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:eed74955-c32e-404b-b2cd-4374dd3fdc45
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [brew-emacs-app-cli-points-into-bundle]
---

**主张**：Homebrew cask 应用自带的 CLI，其 `--version` 报的是该 CLI 自己的版本，不一定等于 `.app` 的版本。验证 cask 应用版本要读 `Contents/Info.plist` 的 `CFBundleShortVersionString`，不要把 `cot --version` 之类的输出当作应用版本。

**为什么**：本会话用 `brew install --cask coteditor` 装完 CotEditor 后，`cot --version` 输出 **7.0.1**，而同一时刻 `/Applications/CotEditor.app/Contents/Info.plist` 的 `CFBundleShortVersionString` 是 **7.0.9**。`/opt/homebrew/bin/cot` 是指向 app bundle 内部的符号链接（`.../CotEditor.app/Contents/SharedS…`），说明这个 CLI 随 App 一起分发，但版本号独立。末条 assistant 也据此把应用版本记为 7.0.9，并注明 7.0.1 是 CLI 工具自身的版本。

**怎么做**：
1. 应用版本以 bundle 为准：`defaults read /Applications/<App>.app/Contents/Info.plist CFBundleShortVersionString`（或读同一 plist 的 `CFBundleShortVersionString`）。
2. 需要 CLI 时先确认它到底指向哪里：`ls -l "$(command -v cot)"` / `readlink -f "$(command -v cot)"`；若指向 `.app/Contents/...`，就把"App 版本"和"CLI 版本"分开写。
3. 报告里不要混用两个数字；若只测了 CLI 版本，就明说测的是 CLI，而不是"应用已升级到 X"。

**证据（切片原文）**：
- `ls -d /Applications/CotEditor.app && cot --version 2>&1 | head -2` → `/Applications/CotEditor.app`、`7.0.1`
- `defaults read /Applications/CotEditor.app/Contents/Info.plist CFBundleShortVersionString; ls -l /opt/homebrew/bin/cot` → `7.0.9`，以及 `cot -> /Applications/CotEditor.app/Contents/SharedS…`
- 同一会话更早的 `brew info --cask coteditor` 显示 `coteditor (CotEditor): 7.0.9`

**边界**：本条只实测了 CotEditor + cask 的 `cot`。并非所有 cask 的 CLI 都与 App 版本脱钩——例如本库已有 `brew-emacs-app-cli-points-into-bundle` 记录的是 CLI 直接指向 App 主二进制、两者同版本。所以结论是"必须核对来源"，不是"CLI 版本一定旧于 App 版本"。切片里 `ls -l` 的目标路径被截断为 `Contents/SharedS…`，未看到完整文件路径。

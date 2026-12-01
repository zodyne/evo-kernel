---
id: rex-terminal-prefs-in-defaults-workspace-keys
type: fact
status: validated
scope: global
domain: rex
tags: [rex, macos, defaults, terminal, font]
triggers:
  - "要改 Rex 终端的外观/字体，却在 init.lua 或 rex config 里找不到字体项"
  - "想换 Rex 的中文回退字体，不知道键名（失败信号：grep init.lua 零命中）"
  - "在 macOS 上要定位某个 app 的偏好键名但只知道 GUI 里有这个开关"
  - "改完 Rex 字体配置不知道有没有落盘"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309b-07cd-760a-a354-1b6219b363ae
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: []
---

Rex 的终端外观偏好存放在 macOS defaults 的 `com.superlogical.rex` domain、键名 `Workspace.*` 下，**不在 `rex config` 管理的 init.lua 里**；CJK 回退字体键是 `Workspace.terminalFallbackFontNames`（数组，按顺序生效），主字体是 `Workspace.terminalFontName`。

为什么：`rex config --help` 自述配置文件是每个账号一份 `init.lua`，只用 `rex.bind` / `rex.unbind` 管键位与动作；`defaults read com.superlogical.rex` 导出 8466 行，字体/终端类键全在 `Workspace.*`（如 8443 行 `Workspace.terminalFallbackFontNames`、8447 行 `Workspace.terminalFontName = "Agave Nerd Font Mono"`）。

操作与边界：改回退用 `defaults write com.superlogical.rex "Workspace.terminalFallbackFontNames" -array "Sarasa Mono SC" "Agave Nerd Font Mono"`，写完必须 `defaults read` 回读确认数组（本次回读到 `( "Sarasa Mono SC", "Agave Nerd Font Mono" )`）。已验证的是写入落盘；**正在运行的 Rex 是否热加载该键未验证**，若界面没变需重启 app。键名未知时先把整个 domain dump 到 `/tmp` 再 `rg` 关键词，别把 8000+ 行直接灌进上下文。

证据：`defaults write ... && echo written` 回 `written`；随后 `rg -n "FallbackFont|terminalFont" /tmp/rex-defaults-after.txt` 命中 8443/8447 行并显示新数组。

---
id: launchd-minimal-env-missing-lang-empty-resurrect-snapshot
type: lesson
status: candidate
scope: global
domain: tmux
tags: [launchd, LANG, tmux-resurrect, 自动保存, 空快照]
triggers:
  - "launchd/cron 定时跑 tmux-resurrect 的 save.sh，自动保存静默失效（失败信号：快照为空、last 不更新）"
  - "resurrect 快照只有 12 字节、内容只有 state_main_"
  - "手动跑自动保存脚本正常，launchd 跑出来是空快照（失败信号）"
  - "用 env -i HOME=... PATH=... 复刻 launchd 精简环境验证脚本行为"
  - "写 LaunchAgent plist 定时调用外部脚本，怀疑缺环境变量"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [tmux-continuum-save-needs-status-bar-rendering]
---

# launchd 精简环境缺 LANG：tmux-resurrect 自动保存产出空快照

## 主张

launchd 定时任务只拿到 plist 里声明的环境（本机那份 plist 的 `EnvironmentVariables` 实测只有 `HOME` 与 `PATH`，没有 `LANG`）；在这个精简环境下，tmux-resurrect 的 `save.sh` 产出的快照是空的——快照目录里存在 12 字节、内容只有 `state_main_` 的 `.txt`。用 `env -i HOME="$HOME" PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin /bin/bash` 可以复刻出与手动运行不同的分隔符行为（`baseline env -i → paneUmainU1`，完整环境 `→ paneTmainT1`，标注 `T=制表符✓ U=下划线✗`），关键候选指向 `+LANG`。会话提交 `693fa45 fix(tmux): 自动保存其实是空转——launchd 任务缺 LANG，且 plist 只在仓库外`。

## 为什么

`save.sh` 里 `d=$'\t'` / `delimiter=$'\t'`，pane/window 的解析全依赖这个制表符分隔；一旦分隔符在精简环境下变成别的东西，后续按 `\t` 切分的解析就得不到有效行，最终落盘成空快照。真实环境 `LANG=en_US.UTF-8`，tmux server 的全局环境里也有 `LANG=en_US.UTF-8`；launchd 那份 plist 没有。

## 边界

- 切片里「加 LANG 后恢复」的完整结果行被截断（只看到 `关键候选 +LANG`），机制层面（是 bash 对 `$'\t'` 的解析，还是 tmux 在无 locale 下的格式处理）未在切片中定论，不要写成单一机制。
- 结论依据 = 空快照文件 + plist 环境清单 + 提交信息，不是逐字节的 before/after 对照。
- 快照目录是 `~/.local/share/tmux/resurrect`（实测 `~/.tmux/resurrect` 不存在），排查时别找错目录。

## 证据（切片命令 ↔ 结果）

- `plutil -p ~/Library/LaunchAgents/com.zodyne.tmux-resurrect-autosave.plist` → `EnvironmentVariables => { HOME, PATH }`（无 LANG）
- `env -i HOME=... PATH=... /bin/bash save.sh` → `退出码: 0`，`测试 A 是否产出了新 .txt`
- `ls -lat ~/.local/share/tmux/resurrect/` 与 `各快照大小与内容` → `tmux_resurrect_20260904T112835.txt (12 字节) state_main_`
- `真实环境里的 LANG` → `LANG=en_US.UTF-8`
- 提交 `693fa45`（自动保存空转：launchd 缺 LANG + plist 只在仓库外）

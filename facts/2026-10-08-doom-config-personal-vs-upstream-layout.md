---
id: doom-config-personal-vs-upstream-layout
type: fact
status: validated
scope: global
domain: emacs
tags: [emacs, doom, config, dotfiles, uninstall, backup]
triggers:
  - "清理/迁移/备份 Doom Emacs 配置前，要判断哪些目录是个人配置、哪些可以重装恢复"
  - "看到 ~/.config/emacs 有几百 MB，犹豫要不要整份备份"
  - "~/.config/doom/snippets 下几千个文件，拿不准是否自己维护（失败信号：个人 dotfiles 仓库 git ls-files 对该目录计数为 0）"
  - "卸载 Emacs/Doom 前决定备份范围（只留 init.el/config.el/packages.el 够不够）"
  - "在 ~/.config 下发现多个 emacs/doom 相关目录，分不清各自角色"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11926-4035-7778-b6fb-8e161d4bc6f7
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [doom-local-per-version-artifacts, config-symlink-reference-scan-before-delete]
---

# Doom Emacs 目录角色：~/.config/emacs 是上游副本，个人配置在 ~/.config/doom，运行时数据在 .local/etc

**主张**：本机 Doom Emacs 的目录分工是——`~/.config/emacs` 为上游 `doomemacs/doomemacs` 的 git 工作副本（本次 462 MB，其中 `.local/straight` 375 MB 属可重建的包缓存；但 `.local/etc` 下有 UI 产生的个人运行时数据，如书签）；`~/.config/doom` 是个人配置三件套 `init.el/config.el/packages.el`（本次 12 MB）；`~/.config/doom/snippets` 是上游 `doomemacs/snippets` 的克隆（3003 个文件，在个人 `~/.config` 仓库里 0 个被跟踪）。备份/清理决策应只把个人部分当不可恢复内容。

**为什么**：判断"哪些能重装拿回、哪些拿不回"才能缩小备份面：上游 clone 与 straight 包目录可重新 clone + `doom sync`；个人配置与 `.local/etc` 运行时数据不行。

**证据（本会话命令 ↔ 结果）**：
- `cd ~/.config/emacs && git remote -v` → `origin https://github.com/doomemacs/doomemacs`。
- `du -sh ~/.config/emacs/.local/straight` → `375M`；删除前 `du -sh` → `462M ~/.config/emacs`、`12M ~/.config/doom`。
- 归档脚本两条：`cp ~/.config/doom/init.el ~/.config/doom/config.el ...`（个人三件套）；`mkdir -p "$BK/doom-runtime"; cp ~/.config/emacs/.local/etc/bookmarks ...`（个人运行时数据）。
- `git -C ~/.config ls-files doom/snippets | wc -l` → `0`，`find ~/.config/doom/snippets -type f | wc -l` → `3003`；`~/.config/doom/snippets/.git` 的 remote → `https://github.com/doomemacs/snippets.git`。

**边界/反例**：以上是本机默认 XDG 布局的事实。若设置了 `DOOMDIR` 或使用 `~/.doom.d`，个人配置位置不同；`snippets` 也可能是自己写的而非上游克隆——用前先看该目录的 `.git` remote 与个人仓库的 `git ls-files` 计数，不要凭路径名套用。

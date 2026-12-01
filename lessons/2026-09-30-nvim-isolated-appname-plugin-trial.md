---
id: nvim-isolated-appname-plugin-trial
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [nvim, NVIM_APPNAME, lazy-nvim, 隔离测试, 插件试装]
triggers:
  - "要在不影响在用 nvim 的前提下试装/评估一个新插件（avante、codecompanion 这类重插件）"
  - "试装插件前担心污染 ~/.config/nvim 与 ~/.local/share/nvim（失败信号：真实 lazy 树 / lazy-lock.json 被动过）"
  - "想用 headless nvim 装插件并断言它能加载，又不想让真实 lazy profile 变化"
  - "试装完不知道隔离出来的配置/数据目录在哪、怎么确认真实环境没被碰"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: []
---

# 试装 nvim 插件用 NVIM_APPNAME 起独立 profile：config/data 全隔离，真实环境零污染

## 主张

`NVIM_APPNAME=<name> nvim ...` 会把配置目录切到 `~/.config/<name>`、数据目录切到 `~/.local/share/<name>`（lazy.nvim 的插件树也在其下）。用它跑 `--headless "+Lazy! sync" +qa` 安装新插件，再用 `NVIM_APPNAME=<name> nvim --headless -c 'lua ... require(...) ...'` 做加载断言，安装/构建/生效判定全在隔离目录完成；在用 nvim 实例与 dotfiles 仓库不受影响。

## 为什么

本次会话要实测 avante.nvim 的 ACP 集成。直接往真实 profile 装插件会动 `~/.local/share/nvim/lazy/`、`lazy-lock.json` 等在用状态，事后难清理。隔离 profile 把风险限制在两个目录里，验证过程可复现，收尾只需删目录。

## 证据（切片命令 ↔ 结果）

- 隔离安装：`cd /tmp && NVIM_APPNAME=nvim-avante-test nvim --headless "+Lazy! sync" +qa` → 插件落在 `~/.local/share/nvim-avante-test`；后续命令可直接读 `~/.local/share/nvim-avante-test/lazy/avante.nvim` 的源码与 Makefile。
- 隔离配置：本次在 `~/.config/nvim-avante-test/init.lua` 里做 `ACP_PERMISSION_MODE` 试验，不碰真实配置。
- 隔离断言：`NVIM_APPNAME=nvim-avante-test nvim --headless -c 'lua local ok,av=pcall(require,"avante"); ...'` → `avante loaded: true`，`acp providers: gemini-cli, codex, goose, claude-code, kimi-cli, opencode`。
- 污染核查：dotfiles `git status --short` 只有与本次无关的 `?? docs/trio-manual.pdf`；测试遗留物只是 `/Users/zodyne/.config/nvim-avante-test` 与 `/Users/zodyne/.local/share/nvim-avante-test` 两个目录。

## 边界

- 只验证了 lazy.nvim 的插件树；其它 plugin manager 的目录布局未核。
- 隔离 profile 里可能产生构建产物/缓存，收尾要整个目录删除；不要把隔离 profile 的 lockfile 反向拷回真实 profile（本次未做，也未验证后果）。

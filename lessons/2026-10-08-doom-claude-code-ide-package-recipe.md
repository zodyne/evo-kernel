---
id: doom-claude-code-ide-package-recipe
type: lesson
status: candidate
scope: global
domain: emacs-doom
tags: [doom, emacs, claude-code, claude-code-ide, package-recipe]
triggers:
  - "想在 Doom Emacs 里用 Claude Code（终端/IDE 集成）"
  - "packages.el 里要写 claude-code-ide 的 package! recipe，不确定 :host/:repo 怎么写"
  - "调研 Claude Code 的 Emacs 集成，分不清官方与社区包"
  - "打开 claude-code-ide.el 仓库却按 README.md 抓不到文档（失败信号）"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:cee62938-4c6d-4297-a609-4e21f9056be3
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [github-readme-fetch-404-use-readme-api, emacs-batch-does-not-load-doom-init]
---

# Doom 里装 claude-code-ide.el：packages.el 的 package! + :recipe

## 主张

Doom Emacs 集成 `claude-code-ide.el` 的写法由该仓库 README 的「Doom Emacs」小节给出：
在 `~/.config/doom/packages.el` 里加
`(package! claude-code-ide :recipe (:host github :repo "manzaltu/claude-code-ide.el"))`。
该仓库入口文档是 `README.org`（不是 README.md），默认分支 `main`。

## 证据（本会话命令 ↔ 结果）

- `curl -s https://api.github.com/repos/manzaltu/claude-code-ide.el` →
  `stargazers_count: 1672`、`pushed_at: 2026-09-14T16:21:41Z`、`archived: False`（仓库活跃、未归档）。
- 经 `/readme` API 解析出 `README.org` 后按 `main/README.org` 抓取并 `sed -n '106,124p;129,150p'`，
  输出含：
  `*** Doom Emacs  In =packages.el=: (package! claude-code-ide :recipe (:host github :repo "manzaltu/claude-code-ide.el"))`。

## 边界 / 反例

- 本条只记录 README 给出的安装写法；「它比 stevemolitor/claude-code.el 更合 Doom」是本会话的选型判断，
  没有对照实测，不作为主张。
- 「Claude Code 官方不支持 Emacs」只出现在会话末条助手叙述里，本会话未用官方文档核实，不要据本条之外的推断下结论。
- recipe 随版本可能变化；真正执行前可重抓 README 确认。

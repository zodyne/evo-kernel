---
id: sidekick-keep-claude-main-screen-reverted
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [sidekick, claude-code, alternate-screen, scrollback, 回退]
triggers:
  - "想通过让 claude/pi 不进备用屏来恢复 nvim 终端 scrollback"
  - "sidekick 面板宽度跳变或 claude 输入框错位，怀疑与主屏方案有关"
  - "看到历史提交『claude/pi 不进备用屏，恢复终端 scrollback』，考虑重新采用"
  - "在 sidekick 里改 claude 的终端渲染行为之前，想先知道这条路线有没有被回退过"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [nvim-terminal-alt-screen-kills-scrollback, nvim-main-screen-cli-input-box-anchor-bottom]
---

# sidekick「让 claude 不进备用屏」换 scrollback 的路线已被回退：最终回默认备用屏

## 主张

本会话的 sidekick 历史里：`633a4fe` 让 sidekick 里的 claude/pi 不进备用屏以恢复终端 scrollback；随后 `90cca89` 修「面板宽度跳变与 claude 输入框错位」；最后会话内提交 `e57a644` 让 claude 回默认备用屏，并给分割宽度还原加夹取。即：主屏方案最终被放弃，sidekick 回到 claude 默认进备用屏的行为。

## 为什么

这条路线要同时处理备用屏、光标锚点、分割窗口宽度还原等多个耦合点，本次以回退收场。再遇到「sidekick 里 claude 没有 scrollback」时，不要重复这条已被放弃的路线；要 buffer 形态的输出改用 ACP 集成。

## 证据（切片命令 ↔ 结果）

- `git log --oneline -15 -- config/nvim/lua/configs/sidekick.lua config/nvim/lua/plugins/sidekick.lua` → `90cca89 fix(nvim): sidekick 面板宽度跳变与 claude 输入框错位`、`633a4fe fix(nvim): sidekick 里 claude/pi 不进备用屏，恢复终端 scrollback`。
- 会话内提交：`git add ... && git commit` → `[knowledge-weekly-rollup-archive e57a644] fix(nvim): sidekick claude 回默认备用屏；分割宽度还原加夹取  3 files changed, 68 insertions(+)`。
- 末条 assistant 明确本轮 avante 落地时「sidekick 一行未动」。

## 边界

- 证据是提交信息与提交顺序，没有行为录像；「宽度跳变/错位与主屏方案之间的因果关系」未在切片里被独立复现。
- `e57a644` 之后 sidekick 中 pi 的表现、以及全屏 TUI 在这些改动下的最终布局，本次未再验证（末轮验证集中在 avante）。

---
id: ghostty-live-config-outside-dotfiles
type: lesson
status: candidate
scope: global
domain: ghostty
tags: [ghostty, dotfiles, 配置漂移, Application Support, Option-as-Alt]
triggers:
  - "dotfiles 里的 ghostty 配置校验通过，换机器后 Option-as-Alt / 主题等设置失效（失败信号）"
  - "排查 ghostty 实际行为与仓库配置不一致"
  - "审计 dotfiles 里的 ghostty 配置是否完整"
  - "macos-option-as-alt 不生效 / M-* 整层失效"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [ghostty-show-config-default-docs-query]
---

# ghostty 实际生效的配置不止 dotfiles 那一份：仓库外还有 Application Support

## 主张

本机 ghostty 在 `~/Library/Application Support/com.mitchellh.ghostty/config`（实测 2319 字节）里有一份仓库副本之外的配置，里面有仓库 `config/ghostty/config` 没写的设置——典型是 `macos-option-as-alt`。只审计/校验 dotfiles 里那份副本，会在换机器时漏掉这些设置（提交 `a021b7c fix(ghostty): 补上仓库外的那条 Option-as-Alt（否则新机器整层 M-* 失效）`）。核对方法：把仓库配置放进假 HOME（`/tmp/fakeghostty-home/.config/ghostty/config`），用 `ghostty +show-config --config-file=<仓库配置>` 看这份配置的生效值缺什么。

## 为什么

仓库外这份配置里存在仓库副本没有的设置；本机实测默认 `+show-config` 与「假 HOME 下只喂仓库配置」的输出不同。仓库里校验通过只说明仓库这份语法没问题，不代表运行时看到的完整设置集。补上缺失项时同时做了对照：假 HOME 下只用仓库配置的 `+show-config` 输出里能看到差异项。

## 边界

- 切片没有落出假 HOME 对比的两份完整 diff，也没验证「Application Support 那份是否覆盖仓库配置」的优先级；不要据此断言覆盖顺序。
- 仓库外那份的完整内容与它是否被管理（是否软链回仓库）未在切片中定论。
- 只在本机本次实测成立；换机器先确认两处路径与环境变量（`GHOSTTY_CONFIG_PATH` 之类）的实际行为。

## 证据（切片命令 ↔ 结果）

- `ls -la "$HOME/Library/Application Support/com.mitchellh.ghostty/config"` → 存在（2319 字节，Mar 31 修改）
- 假 HOME 下 `ghostty +show-config --config-file=<仓库配置>` → `theme = TokyoNight`、`custom-shader = /tmp/fakeghostty-home/.con...` 等生效值
- `ghostty +show-config`（默认路径）→ 输出的 `font-family` 等项与仓库副本对照
- 提交 `a021b7c`（补上仓库外的那条 Option-as-Alt + 校正 shader 列表）

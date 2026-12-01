---
id: tpm-plugin-path-under-symlinked-tmux-dir
type: lesson
status: candidate
scope: global
domain: tmux
tags: [tpm, tmux, symlink, TMUX_PLUGIN_MANAGER_PATH, dotfiles]
triggers:
  - "TPM 插件一个都不加载 / @plugin 配了但功能没有（失败信号）"
  - "~/.tmux 或 ~/.config/tmux 是符号链接（dotfiles 仓库）时用 TPM"
  - "要让 TPM 在 dotfiles symlink 布局下找到 plugins 目录"
  - "排查 tmux 插件目录被 TPM 解析成了什么路径"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [config-symlink-reference-scan-before-delete]
---

# tmux 目录是符号链接时，TPM 的默认插件路径会解析错：显式设 TMUX_PLUGIN_MANAGER_PATH

## 主张

TPM 按 `~/.tmux/plugins` 一类的默认路径解析插件目录；当 `~/.tmux` 本身就是指向 `~/.config/tmux/plugins` 的符号链接（dotfiles 布局）时，这条路径会解析到错误位置，表现为 `@plugin` 都配了、插件却静默不加载——会话提交的原话是「一行路径静默废掉三个插件」。修法：在 tmux.conf 里显式设置 `TMUX_PLUGIN_MANAGER_PATH` 为真实插件目录的绝对路径；并且值要用会展开的写法——实测 `set-environment` 里 `$HOME/...` 与 `~/.config/...` 会存成展开后的 `/Users/zodyne/...`，而 `#{HOME}/...` 会原样存成字面量。

## 为什么

TPM 的路径解析脚本（`plugins/tpm/scripts/variables.sh`）只在没设置 `TMUX_PLUGIN_MANAGER_PATH` 时走默认推断；默认推断对 `~/.tmux` 的直接假设在符号链接下不成立。设置后 tmux server 全局环境与子进程都能拿到展开后的真实路径（实测 `TMUX_PLUGIN_MANAGER_PATH = [/Users/zodyne/.config/tmux/plugins/]`，插件加载仍正常）。

## 边界

- 提交信息与 `ls -ld` 输出都被截断，`~/.tmux` 与 `~/.config/tmux` 两级链接的确切指向未完整落在切片里；机制表述以「默认解析错 → 显式设变量后恢复」为准。
- 切片实测没有留下 `plugins/plugins` 嵌套垃圾目录（`无 config/tmux/plugins/plugins/ ✓`），不要写成「TPM 往里装过东西」。
- 换机器/换 dotfiles 布局后先重跑 `ls -ld ~/.tmux ~/.config/tmux` 确认形态。

## 证据（切片命令 ↔ 结果）

- `ls -ld ~/.tmux ~/.config/tmux` → 符号链接（输出含 `lrwxr-xr-x@ ... /Users/zodyne/.config/tmux -> /U...`）
- `cat -n plugins/tpm/scripts/variables.sh` → TPM 解析插件目录的默认逻辑
- `三种写法的实际存储值` → `T1 = /Users/zodyne/.config/tmux/plugins/`、`T2 = #{HOME}/.config/tmux/plugins/`、`T3 = /Users/zodyne/.config/...`
- `tmux -L vA -f "$CF" ...` → `TMUX_PLUGIN_MANAGER_PATH = [/Users/zodyne/.config/tmux/plugins/]`，`子进程看到 = [/U...`
- 最终回归 → `TPM 目录=/Users/zodyne/.config/tmux/plug...`
- 提交 `fix(tmux): 修 TPM 引导路径（一行路径静默废掉三个插件）...`（根因指向 `~/.tmux` 的符号链接指向）

---
id: lazy-nvim-headless-install-named-plugin
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [nvim, lazy-nvim, headless, 插件安装]
triggers:
  - "刚往 lua/plugins/*.lua 加了 lazy.nvim 插件声明，想不打开 TUI 就把它装上"
  - "无头 / 脚本环境里要给已有 lazy spec 补装某个插件（常规路径只有 TUI 里的 :Lazy install）"
  - "`nvim --headless \"+Lazy! install <name>\" +qa` 跑完，要确认插件是否真的落到 ~/.local/share/nvim/lazy/<plugin>"
  - "ls ~/.local/share/nvim/lazy/<plugin> 报 No such file or directory（失败信号：以为 install 失败，其实是前面的命令根本没执行）"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:69550e14-2bf9-409f-b152-f7d4ccd0f8a0
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [nvim-isolated-appname-plugin-trial]
---

# 不打开 TUI 装 lazy.nvim 插件：`nvim --headless "+Lazy! install <name>" +qa`

**主张**：插件已在当前 profile 的 lazy spec 里声明、但尚未安装时，`nvim --headless "+Lazy! install <name>" +qa` 可以在无头模式完成安装（本会话输出 `[popai.nvim] clone | Cloning into '/Users/zodyne/.local/share/nvim/lazy/popai.nvim'...`），装完后插件源码就在 `~/.local/share/nvim/lazy/<plugin>/`。要在真实 profile 之外试装，用 `NVIM_APPNAME=<name>` 隔离（见 related）。

**证据（本会话命令 ↔ 结果）**：

- 第一次尝试带 `timeout 150`：`timeout 150 nvim --headless "+Lazy! install popai.nvim" +qa 2>&1 | tail -15; echo "rc=$?"; ls ~/.local/share/nvim/lazy/popai.nvim/lua/popai` → `(eval):1: command not found: timeout`，随后 ls 报 `No such file or directory`（macOS 无 `timeout`，整条 nvim 命令根本没跑）。
- 去掉 `timeout` 重跑：`nvim --headless "+Lazy! install popai.nvim" +qa 2>&1 | tail -15` → `[popai.nvim] clone | Cloning into '/Users/zodyne/.local/share/nvim/lazy/popai.nvim'...`。
- 事后确认落地：`sed -n '/^function M.start_spinner/,$p' ~/.local/share/nvim/lazy/popai.nvim/lua/popai/ui.lua` 成功读出 `function M.start_spinner(label) …`，说明插件目录与源码都在本地。

**边界 / 反例**：

- 依赖插件已在 lazy spec 里声明；`<name>` 用 spec 里的插件名。本会话只验证了 clone 型安装，未验证有 build 步骤（如 tree-sitter/npm build）的插件是否也会在 `+qa` 前完成构建。
- `2>&1 | tail -15` 会截断输出，且安装在 nvim 子进程内进行；「命令没报错」不等于装上了，收尾应 `ls` 插件目录确认（本会话正是第一次没落地、第二次 clone 后才有源码）。
- macOS 上没有 `timeout`（见已入库 `macos-no-timeout-command`），不要用它包这条命令。

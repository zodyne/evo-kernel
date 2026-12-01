---
id: sidekick-custom-cli-tool-in-config-sk-dir
type: playbook
status: validated
scope: global
domain: nvim
tags: [nvim, sidekick, cli, runtimepath, lazy-nvim, claude-code]
triggers:
  - "要给 sidekick.nvim 加一个自带列表里没有的 CLI 变体（同一 CLI 换后端 / 包一层启动器）"
  - "希望 sidekick 的 tools 列表里出现自定义工具名（如 claude_ds）"
  - "想直接改 lazy/sidekick.nvim/sk/cli/*.lua 加工具（失败信号：插件升级即被覆盖）"
  - "nvim 配置根出现 sk/cli/ 目录，不确定算用户配置还是插件文件"
  - "改完 sidekick 工具后要验证注册了哪些 tool、实际 spawn 的命令行是什么"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0048ddfb-3703-45d6-9a0f-af339ce63e92
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [sidekick-pi-cli-cmd-defined-in-plugin-sk-dir, nvim-terminal-tmux-env-poisons-osc52-passthrough]
---

# 主张

sidekick.nvim 的 CLI tool spec 按 `sk/cli/<tool>.lua`（`---@type sidekick.cli.Config`）解析，查找走 **runtimepath**（插件源码 `lua/sidekick/cli/tool.lua:13` 即 `nvim_get_runtime_file("sk/cli/" .. key .. ".lua", false)`）。因此自定义工具不必改插件目录：在 `<nvim 配置根>/sk/cli/<name>.lua` 放一份 spec（本会话为 `claude_ds.lua`，复用内置 claude 的 format/resume/continue、只把 `cmd` 换成包装脚本），sidekick 就会注册出 `claude_ds`，终端实际调起 `claude --settings ~/.config/claude-ds/settings.json`。落点在配置根而非 `lazy/sidekick.nvim/`，插件升级不覆盖。

# 证据（本会话切片，命令 ↔ 结果）

- 本会话写/改文件包含 `<nvim 配置根>/sk/cli/claude_ds.lua`（新目录；`git status --short` 显示 `?? config/nvim/sk/`）。
- 对照内置 spec 的位置：`ls ~/.local/share/nvim/lazy/sidekick.nvim/sk/cli` → `aider.lua amazon_q.lua claude.lua codex.lua … pi.lua qwe…`。
- headless nvim 检查（加载 lazy + sidekick）→ `lazy.load sidekick: true  tools: claude,claude_ds`。
- headless nvim 启动该工具 → `show claude_ds: true  terminal claude_ds 20d49da tool=claude_ds job pid=11213   ps: claude --settings /Users/zodyne/.con…`，证明注册项确实按其 spec 拉起进程。

# 边界 / 反例

- 本会话同时用 `restrict_tools()` 改写 `config.cli.tools` 把工具限定为 claude/claude_ds 以裁掉内置 codex/gemini 等；「spec 文件被 runtimepath 加载」与「setup 的 tools 表里同名注册」两条路径并存，未单独验证只放 spec、不放 setup 项是否也足够。
- 只验证了 terminal backend 的启动；mux（zellij）分支未验证。
- 自定义工具若只是同一二进制的包装器，需自行评估 `is_proc` 这类进程匹配字段是否会造成 tool 认领冲突；本会话未在 mux 场景复现/验证。

# 失败信号（未来命中即该想起本条）

sidekick 里工具跑不起来时，先确认 spec 是放在用户配置根还是在 `lazy/sidekick.nvim/sk/cli/`（后者会被升级冲掉）；工具是否真的注册、真命令行是什么，用 headless nvim 断言而不是只看配置文件。

---
id: missing-local-model-explicit-disable
type: lesson
status: validated
scope: global
domain: nvim
tags: [nvim, lazy.nvim, local-model, degradation, notify, keymap-gate]
triggers:
  - "删掉本地模型后，编辑器插件还留着指向它的按键/命令"
  - "插件后端资源（模型/服务）不在了，想让功能优雅停用而不是按键才报错"
  - "要给 nvim 本地模型功能加可用性门控（模型存在才注册键）"
  - "用户只是清理模型、不是卸载插件，插件要怎么从缺模型中恢复（放回即用）"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23549-379a-7195-9fd2-47ce3ba713ad
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [model-delete-consumer-and-handle-scan, nvim-require-ok-does-not-mean-keymap]
---

# 本地模型缺失时让插件显式停用：`fs_stat` 门控按键 + 模块内 notify 停用原因

**主张**：用户清理本地模型后，依赖该模型的插件不应留一个"按下去才失败"的入口。做法：在 lazy spec 里用 `vim.uv.fs_stat(MODEL)` 作为门控，模型不存在就不注册按键；模块入口检测缺模型时 `vim.notify` 一句可读的停用说明并正常返回。本会话改完 `~/.config/nvim/lua/plugins/codelens.lua` 与 `~/.config/nvim/lua/codelens/init.lua` 后，headless 调 `require("codelens").analyze()` 打印 `codelens: 本地模型已删除，功能停用（放回 ~/models/ 后自动恢复）`，exit=0；启动检查无报错、exit=0。

**为什么**：用户要的是"清理模型"，不是"卸载插件"。插件留着但后端没了，按键还在就会在按下时才失败，且不告诉用户原因；把"资源不存在"变成一条明确提示 + 恢复条件（放回原路径即自动恢复），比删插件或留坏键都更符合意图，也让下次放回模型时零配置复活。

**边界 / 反例**：

- 门控只该挡"需要模型的入口"；别让整个插件加载失败，否则其它不依赖模型的功能（若有）一起没了。
- 提示里要带恢复路径（本会话是 `~/models/`），只写"功能不可用"用户无法自助。
- 本会话只在 headless 下验证了 `analyze()` 的提示与启动退出码，未在 TUI 里实按 `<leader>k`；键位是否注册要另用 maparg 探（见 related）。

**证据**（session 01a23549 切片，命令 ↔ 结果）：

- 写/改文件：`/Users/zodyne/.config/nvim/lua/plugins/codelens.lua`、`/Users/zodyne/.config/nvim/lua/codelens/init.lua`
- 末条 assistant 给出的改动：`local MODEL = vim.fn.expand "~/models/Qwen2.5-Coder-14B-Instruct-Q4_K_M.gguf"` / `local have_model = vim.uv.fs_stat(MOD…`（按键注册加前置条件）
- `nvim --headless -c 'lua require("codelens").analyze()' -c qa` ↳ `codelens: 本地模型已删除，功能停用（放回 ~/models/ 后自动恢复）exit=0`
- 启动无报错检查 `nvim --headless …` ↳ 空输出，`exit=0`

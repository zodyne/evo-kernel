---
id: nvim-require-ok-does-not-mean-keymap
type: lesson
status: validated
scope: global
domain: nvim
tags: [nvim, lazy.nvim, keymap, maparg, headless, verification]
triggers:
  - "在 nvim 里按 <leader>k（或任意插件键位）没反应，想确认插件到底加载了没"
  - "用 nvim --headless 做插件冒烟，pcall(require, ...) 已打印 OK，准备收工（失败信号：没单独查键位）"
  - "lazy.nvim 的 keys 懒加载插件，怀疑按键根本没注册上"
  - "要证明某个键位有没有映射、归哪个插件"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23549-379a-7195-9fd2-47ce3ba713ad
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [nvchad-mappings-override-lazy-keys-after-schedule, lazy-nvim-headless-install-named-plugin]
---

# `require` 成功不等于按键已注册：nvim 插件冒烟要单独用 maparg 探键位

**主张**：验证 nvim 插件/键位可用性时，`pcall(require, "<mod>")` 打印 OK 只能证明模块能加载，不能证明键位已注册。本会话同一个 headless 进程里 `require("codelens")` 返回 `codelens module OK`，而 `vim.fn.maparg("<leader>k", "n", false, true)` 返回 `vim.empty_dict()`——键位当时并不存在。要另跑一条 maparg 探针，或直接在插件冒烟里断言 `not vim.tbl_isempty(maparg(...))`。

**为什么**：lazy.nvim 的 `keys` 是懒加载/可条件注册的，模块可加载与键位已注册是两条独立路径；只 require 就宣布"插件正常"，会把"按了没反应"漏到用户侧。

**边界 / 反例**：

- `maparg` 为空只说明该 mode/lhs 没有映射，不指认原因（keys 未加载、条件未满足、或根本没声明）；别据此单条断定"插件坏了"。
- 用 `vim.inspect(vim.fn.maparg(lhs, mode, false, true))` 打印整表，可看 `desc`/`callback` 判归属；只打印布尔会丢信息。
- headless 启动路径与 TUI 的加载时机可能不同，headless 命中/未命中都要说明是在哪种启动方式下测的。

**证据**（session 01a23549 切片，命令 ↔ 结果）：

- `nvim --headless -c 'lua local ok,e=pcall(require,"codelens"); print(ok and "codelens module OK" or ("codelens load FAIL: "..tostring(e)))' -c 'qa'` ↳ `codelens module OKexit=0`
- `nvim --headless -c 'lua local k=vim.fn.maparg("<leader>k","n",false,true); print("maparg:", vim.inspect(k))' -c 'lua local ok,e=pcall(require,"codelens"); print(ok and "module OK" or ...)' -c 'qa'` ↳ `maparg: vim.empty_dict() module OKexit=0`

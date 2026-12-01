---
id: popai-nvim-explain-takes-visual-selection-not-range
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [nvim, popai, headless, 可视选择, 浮窗]
triggers:
  - "在 headless 脚本里驱动 popai.nvim 的 :Popai explain 做冒烟测试"
  - "报 PopAI: No text selected or found under cursor 且浮窗内容 chars=0（失败信号：命令跑过但没请求）"
  - "用 `1,2Popai explain` 这类命令行行范围给 popai 传输入"
  - "要自动选中一段代码再触发基于可视选择的 nvim 插件动作"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:69550e14-2bf9-409f-b152-f7d4ccd0f8a0
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
---

# popai.nvim 的 `:Popai explain` 取可视选择，不取命令行行范围

**主张**：popai.nvim 的 `:Popai explain` 不把命令行给出的行范围（如 `1,2Popai explain`）当输入，它读当前可视选择 / 光标处的文本。headless 测试脚本里必须先用 `vim.cmd "normal! ggVj\27"` 建立 1-2 行的可视选择，再执行 `vim.cmd "'<,'>Popai explain"`；否则命令会报 `PopAI: No text selected or found under cursor`，浮窗与请求都不发生。

**为什么**：popai 的 explain 入口按可视选区 `'<` `'>`（或光标所在符号）取代码，命令行 range 只被当成 Ex 命令的前缀被忽略，所以行范围形式拿不到任何文本，浮窗 chars=0。headless 测试想复现「选中一段再解释」时，等价动作是先把文本变成可视选择，再走 `'<,'>` 触发。

**证据（本会话命令 ↔ 结果）**：

- 测试脚本初始版本执行 `vim.cmd "1,2Popai explain"`，`nvim --headless -c "luafile …/popai_test.lua"` → `PopAI: No text selected or found under cursor first_content_at=-1.0s last_change_at=0.0s chars=0 ---- float buffer ----`（没有内容、没有请求）。
- 用 sed 把该行改成 `vim.cmd "normal! ggVj\27"` + `vim.cmd "'<,'>Popai explain"` 后重跑同一条 headless 命令 → `first_content_at=2.8s last_change_at=4.5s chars=839 ---- float buffer ---- # 一句话说明 维护一个全局递增的 32 位毫秒…`（浮窗拿到实际回答）。
- 同会话另一条探针（`POPAI_TEST_MODE=pe …`）也产出 `thinking_seen=true first_content=11.2s … chars=2773`，说明改法在无头模式下可重复。

**边界 / 反例**：本会话只验证了「行范围形式不产文本 → 可视选择形式产文本」这一对照；没有去读 popai 源码确认 range 处理的具体分支。手动交互时用户本来就是先选区再呼命令，所以这个坑只会在脚本化 / 自动化驱动时出现。

**失败信号（未来命中即该想起本条）**：headless 里 `:Popai explain`（或带行范围的写法）跑了但浮窗一直空，日志只有 `No text selected or found under cursor` → 先检查是不是把选区/可视模式这一步漏了。

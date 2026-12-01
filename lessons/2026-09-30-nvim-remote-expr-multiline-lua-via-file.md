---
id: nvim-remote-expr-multiline-lua-via-file
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [nvim, remote-expr, luaeval, E5107, 探针]
triggers:
  - "用 nvim --server <sock> --remote-expr 跑多行 Lua，报 E5107 'end' expected near '<eof>'"
  - "内联进 --remote-expr 的 Lua 脚本只有一部分被执行（失败信号：本地 luafile 能跑、塞进字符串就语法错）"
  - "要从活着的 nvim 实例读 buffer/window/光标状态，需要一条能跑长脚本的调用姿势"
  - "探针脚本带自定义函数/循环，塞不进单行 luaeval 字符串"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [debug-nvim-lsp-via-live-server-socket]
---

# nvim --remote-expr 跑多行 Lua：别内联，写到文件再 luaeval(join(readfile(...)))

## 主张

想通过 `nvim --server <sock> --remote-expr` 在活着的 nvim 里跑多行 Lua 时，把脚本内联进 `luaeval("...")` 会以 `Lua: Vim:E5107: Lua: [string "luaeval()"]:1: 'end' expected near '<eof>'` 失败——脚本没有完整到达 Lua 解析器。可行姿势：把脚本写到文件（如 `/tmp/q_scroll.lua`），再用 `--remote-expr 'luaeval(join(readfile("/tmp/q_scroll.lua"), nr2char(10)))'` 调用。

## 为什么

`--remote-expr` 的表达式要经 shell 引号、命令行参数、远端表达式解析几层传递；多行/带引号的 Lua 在某一层被截断或改写，Lua 只看到不完整的片段，于是在 `<eof>` 处报缺 `end`。落成文件后传递的只是一个路径。

## 证据（切片命令 ↔ 结果）

- 内联失败：`nvim --server "$SOCK" --remote-expr 'luaeval(...)'` → `Lua: Vim:E5107: Lua: [string "luaeval()"]:1: 'end' expected near '<eof>'`。
- 文件方式成功：`nvim --server "$SOCK" --remote-expr 'luaeval(join(readfile("/tmp/q_scroll.lua"), nr2char(10)))'` → 正常返回活实例状态：`buftype=nofile filetype=Avante total_lines=567 win_height=41`，并逐条打出 `gg -> line 1 / G -> line 567 / 100G -> line 100` 等读数。

## 边界

- 脚本文件必须在 nvim 进程可读的同一路径下（本次是本地 unix socket）。
- E5107 的确切触发层（shell 引号还是 remote-expr 处理）本次没有逐层归因；结论是「多行脚本走文件方式」这一操作姿势，不是对根因的断言。

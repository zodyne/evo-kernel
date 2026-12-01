---
id: lua-ipairs-nil-hole-candidate-list
type: lesson
status: candidate
scope: global
domain: lua
tags: [lua, ipairs, pairs, nil, 数组, nvim]
triggers:
  - "Lua 用 ipairs() 遍历候选列表，后面的元素一个都没处理（失败信号）"
  - "数组字面量里混进了 nil（如 {nil, path, \"matlab\"}）"
  - "重写/审计「按给定顺序返回第一个可用候选」这类逻辑"
  - "需要在 Lua 里按顺序遍历可能带空值的表"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: []
---

# 候选列表里的 nil 空洞：ipairs 一个都看不到，pairs 又给不了顺序

## 主张

`ipairs()` 在遇到第一个 nil 时就停止：实测 `{nil, 路径, "matlab"}` 用 ipairs「一个都没有——在 [1] 的 nil 处停止」；`pairs()` 能看到 index 2、3（`2=true, 3=true`），但 `pairs` 不保证按键序，无法实现「按给定顺序返回第一个可用候选」的语义。结论：有顺序语义的候选数组必须先保证无 nil 空洞（构造时过滤掉，或显式收集再遍历），再用 `ipairs()`；不要用 `pairs()` 糊过去。

## 为什么

本切片审计的 `configs/env.lua` 里 `resolve_executable` 的注释是「按给定顺序返回第一个可执行的候选；全部不可用返回 nil」，且 5 个调用点全传数组；旧实现却写成 `for index, candidate in pairs(candidates or {}) do`。同一次审计里就在复现 `{nil, path, "matlab"}` 的构造方式——这类「数组里某几个候选可能不存在」的写法一旦有 nil，顺序遍历就会静默丢元素。提交里也把 `configs/env.lua 的 resolve_executable...` 列在修回清单里。

## 边界

- 切片没落出修好后的 `resolve_executable` 函数全文，最终采用「过滤 nil」还是「保证构造时无 nil」未定论；可以确定的是用 `pairs` 或裸 `ipairs` 都有坑。
- 「pairs 顺序不保证」是 Lua 语言语义（切片只实测到它看到了两个键），不要把语言语义当作这次测量出来的现象。
- `{nil, "x"}` 这类字面量在建表时长度语义就会歧义，不要靠 `#` 判断元素个数。

## 证据（切片命令 ↔ 结果）

- `构造 { nil, 路径, "matlab" }` → `ipairs 看到: （一个都没有 —— 在 [1] 的 nil 处停止）`；`pairs 看到: 2=true, 3=true`
- `sed -n '/^--- 按给定顺序返回第一个可执行的候选/,/^end$/p' lua/configs/env.lua` → `function M.resolve_executable...`，注释明确「按给定顺序」，且说明 `candidates 是数组（5 个调用点全部传数组字面量或 vim.list_extend 出来的数组）`
- 旧实现（`git show HEAD:...env.lua`）→ `for index, candidate in pairs(candidates or {}) do`

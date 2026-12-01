---
id: vim-globpath-recursive-scan-synchronous-cost
type: lesson
status: candidate
scope: global
domain: nvim
tags: [nvim, globpath, 性能, 同步, 递归搜索]
triggers:
  - "nvim 配置/插件用 globpath(root, '**/...') 找文件，界面卡数秒"
  - "在大工程/家目录上跑递归 glob（失败信号：UI 冻结、headless 超时）"
  - "评估 vim.fn.globpath 的代价 / 给符号跳转插件定位实现"
  - "matlab_nav 之类的文件搜索变慢"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: []
---

# vim.fn.globpath 的递归匹配是同步的：~/Dev（42561 目录）单次 5.1 秒

## 主张

`vim.fn.globpath(root, "**/pattern", ...)` 最坏情况（模式不命中任何文件）会同步走遍整棵子树：实测 `~/Dev`（42561 目录）单次 5143.0 ms、`algommw`（455 目录）60.4 ms、`dotfiles` 约 28.7–37.1 ms；同一段测速脚本整体甚至跑到超过 120 秒被转后台。把递归 globpath 放在同步路径（按键回调、跳转解析）上就是 UI 冻结。要么限制搜索根/深度（别拿 `~` 或 `~/Dev` 当根）、要么先查已知索引/缓存，要么异步 + 给时间预算。

## 为什么

规模对照显示根目录大小差 2~3 个数量级：`/Users/zodyne` 200527 目录 / 1269809 文件，`~/Dev` 42561 目录，`suc221-pointcloud-2.0` 2367 目录。globpath 没有剪枝参数，代价近似正比于子树规模；符号跳转类功能（本切片里的 `configs/matlab_nav.lua` 用 glob 找 `.m` 定义）正好会踩到。

## 边界

- 数值是同一机同一批量的单次测量（有热身差异：dotfiles 出现 28.7ms 与 37.1ms 两个值），只作量级参考，不是基准。
- 5143.0 ms 那次所在命令整体超了 120s 超时被转后台，输出来自后台文件；不要把 5143ms 当精确上界。
- 切片没有落出最终的 matlab_nav 改造方案，本条只覆盖「代价有多大、别放同步路径」。

## 证据（切片命令 ↔ 结果）

- `规模摸底` → `/Users/zodyne 目录=200527 文件=1269809`；`suc221-pointcloud-2.0 2367 目录`
- `=== globpath 同步耗时（模式不命中任何文件 = 走遍全树）===` → `algommw (455 目录) 60.4 ms`、`dotfiles (本仓库) 37.1 ms`
- `=== 单次 globpath（模式不命中 = 走遍全树）===` → `热身：dotfiles 28.7 ms`、`~/Dev (42561 目录) 5143.0 ms`
- `grep` / `sed` 查看 `configs/matlab_nav.lua` 的 `find_definition_in_file`（glob + readfile 实现）

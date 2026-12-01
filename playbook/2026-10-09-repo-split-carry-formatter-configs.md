---
id: repo-split-carry-formatter-configs
type: playbook
status: validated
scope: global
domain: repo-hygiene
tags: [git, repo-split, clang-format, cmake-format, conform-nvim, formatter]
triggers:
  - "从旧仓拆出新仓/新建仓库，把源码逐字搬入后准备收口提交"
  - "新仓里 C/C++ 或 CMake 文件保存后格式化风格与原仓不一致（失败信号）"
  - "nvim conform.nvim 的 clang_format / cmake_format 在新仓像是没生效"
  - "给新仓决定 .clang-format / .cmake-format.yaml 要不要随代码提交"
  - "git status 里格式配置文件显示未跟踪（??），而新仓马上要提交收口（失败信号）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3c7-05ee-7184-a4b7-4bba04d40b2f
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [ai-tool-local-dirs-gitignore-not-commit, dirty-worktree-port-baseline-must-pin-uncommitted-state]
---

# 拆仓时把源仓的 .clang-format / .cmake-format.yaml 逐字搬入并随代码提交

## 主张

从旧仓拆出新仓（源码逐字搬入）时，把旧仓的格式化配置（`.clang-format`、`.cmake-format.yaml`）
也 `cp` 进新仓并和源码同批提交。conform.nvim 不是在某个中心位置读配置，而是**按当前文件所在
目录向上搜索**这些文件；新仓没有它们时格式化会静默回退到默认风格，两仓从此各格式各的。

## 为什么

编辑器格式化配置是「源码契约」而不是本地偏好：同一批源码在旧仓按 FreeRTOS 风格排版，
到新仓换一套默认风格再排版，逐字搬入/对拍的 diff 里就会混进纯格式噪声。新仓与旧仓是同级
目录（`../algommw` → `../algommw-plus`）时，向上搜索不可能跨到旧仓，配置文件不复制就必然丢。
配置文件的头部注释本身就写明了两条机制：`.clang-format` 的「存在的意义：nvim 的 conform.lua
对 C/C++ 走 clang-format」、`.cmake-format.yaml` 的「供 nvim conform.lua 的 cmake_format 自动
发现（它会从文件所在目录向上找 .cmake-format.yaml）」。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

复制两份配置，并用 `git check-ignore` 确认没被 ignore 挡掉（exit 1 = 未忽略，可提交）：

```
$ cd /Users/zodyne/Dev/algommw-plus && cp ../algommw/.clang-format .clang-format && cp ../algommw/.cmake-format.yaml .cmake-format.yaml && git check-ign…
  ↳ rc=1
```

两份配置出现在新仓 `git status` 的未跟踪列表里，随后与源码同批提交：

```
$ … git status --short
  ↳  M .gitignore ?? .clang-format ?? .clangd ?? .cmake-format.yaml
$ … git add .gitignore .clang-format .clangd .cmake-format.yaml && git commit -q -m "chore(repo): 建仓收口 —— 格式规则随 core 搬入 + 忽略 pi 会话导出"
  ↳ 6d0ddef chore(repo): 建仓收口 —— 格式规则随 core 搬入 + 忽略 pi 会话导出
```

配置头部自述的发现机制（切片逐字截断）：

- `.clang-format`：`# algommw C/C++ 格式规则 —— 编码仓库既有的 FreeRTOS 风格。 … 存在的意义:nvim 的 conform.lua 对 C/C++ 走 cla…`
- `.cmake-format.yaml`：`# algommw CMake 格式规则 —— 供 nvim conform.lua 的 cmake_format 自动发现(它会从文件 # 所在目录向上找 .cmake-format.yaml)。`

## 边界 / 反例

- 用 `cp` 逐字复制，不要复制后顺手跑 formatter 重排——那会把「格式规则搬入」和「按新风格
  重排」混成一个改动，破坏逐字搬入对拍。
- 新仓若**刻意**换风格，也要显式提交新的配置文件并在提交信息里说明；缺文件与「有意换风格」
  在现象上分不出来（都是保存后风格变了），不能靠缺省。
- 同类工具链/编辑器配置按同一标准判断（本次提交同时收进了 `.clangd`）：决定它是不是所有
  协作者都需要、缺了会不会静默退化——是就往库里提交，而不是留在某台机器上。
- 本条只覆盖「配置要随源码走」；不主张新仓必须与旧仓同风格。

## 失败信号（未来命中即该想起本条）

- 新仓 `git status` 里 `.clang-format` / `.cmake-format.yaml` 是 `??`，或两仓同源文件的
  格式化 diff 开始成片出现。
- nvim 保存后 C/C++、CMake 文件的排版换了样子，但没有任何报错（conform 静默回退默认）。

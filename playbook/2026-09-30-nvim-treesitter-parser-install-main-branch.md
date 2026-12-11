---
id: nvim-treesitter-parser-install-main-branch
type: lesson
status: validated
scope: global
domain: nvim-tooling
tags: [nvim-treesitter, parser, main-branch, 安装失败]
triggers:
  - "nvim-treesitter 解析器一直装不上（matlab/cpp/html/css 等长期缺 parser）"
  - "改了 treesitter 安装配置但仍然缺 parser（失败信号：install 似乎跑了，parser 没落地）"
  - "打算重装 treesitter parser 前，想先看有没有换安装路径的既有修复"
  - "nvim-treesitter 的 master/main 分支 install API 差异导致安装脚本失效"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [treesitter-checkhealth-missing-lang-false-positive]
---

# nvim-treesitter 解析器长期装不上：本次修复是改走 main 分支的 install()

## 主张

本会话对「treesitter 解析器一直装不上」的修复是改走 nvim-treesitter main 分支的 `install()`（提交 `65afae4`，改 `config/nvim/lua/plugins/init.lua`，45 行增删）；提交信息里点名的长期缺失样本是 `matlab/cpp/html/css`。

## 为什么

nvim-treesitter 的安装入口在不同分支上是不同 API；此前配置走的安装路径在这台机器上始终没能把 parser 装下来，本次改为 main 分支的 `install()` 并落库。

## 证据（切片命令 ↔ 结果）

- 提交命令与结果：`git add config/nvim/lua/plugins/init.lua && git commit -m "$(cat <<'EOF' fix(nvim): treesitter 解析器一直装不上，改走 main 分支的 install() ... matlab/cpp/html/css 长期缺 ... EOF)"` → `[knowledge-weekly-rollup-archive 65afae4] fix(nvim): treesitter 解析器一直装不上，改走 main 分支的 install()  1 file changed, 45 insertions(+)`。
- 同会话既有的查重条目 `treesitter-checkhealth-missing-lang-false-positive` 说明 checkhealth 报缺失可能是误报——本条的失败样本是「确实长期装不上」，两条互补，别混用。

## 边界

- 证据只有提交信息：切片里没有修复后 parser 落地的命令回执，也没有 A/B 对照。
- 具体改动（分支名写法、lazy spec 的 build/init 钩子改法）未在切片中保留；要复现需读该 commit 的 diff。

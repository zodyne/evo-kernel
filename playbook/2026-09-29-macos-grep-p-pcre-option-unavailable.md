---
id: macos-grep-p-pcre-option-unavailable
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [grep, pcre, macos, bsd, unicode]
triggers:
  - '在 macOS 上跑 grep -P（想用 PCRE，如 \x{2212} 按码点匹配）报 grep: invalid option -- P（失败信号）'
  - '从 Linux/ugrep 习惯照搬 grep -P 到 macOS 自带 BSD grep'
  - '要检查脚本/文本里有没有某个 Unicode 字符（U+2212、U+207F 等）'
  - '管道里 grep 零输出，怀疑是选项失败而不是真的没命中'
created: 2026-09-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ebe6-88b8-74db-8897-c0680950f977
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [bsd-grep-empty-subexpression-hard-error, macos-bsd-cat-no-dash-a, grep-ugrep-wrapper-complexity-limit-context-regex]
---

# macOS 自带 BSD grep 不支持 -P/PCRE：Unicode 码点匹配改用 python3/perl

## 主张

macOS 自带的 BSD grep **没有 `-P` 选项**：`grep -n -P '\x{2212}|\x{207B}' <file>` 会直接报 `grep: invalid option -- P` 并打印 BSD usage（本会话实测），不会按 Unicode 码点匹配。要按码点/Unicode 类别搜文本，改用 `python3 -c`（`re` + `'\u2212'`）或 perl，或在 rg/ugrep 上确认其 PCRE 开关；不要把失败导致的零输出读成「该字符不存在」。

## 为什么

`-P` 是 GNU grep 的 PCRE 扩展，`\x{...}` 这类按码点转义也只有 PCRE 才认。BSD grep 遇到未知选项不是忽略而是报错退出；若命令嵌在管道/`$( )` 里且 stderr 被吞，外观与「零命中」相同——在「查脚本里有没有残留 U+2212」这类核验里会产出假阴性。

## 证据（切片命令 ↔ 结果，逐字）

- 失败：`grep -n -P '\x{2212}|\x{207B}' /tmp/teach_adaptive/make_fig4.py || echo "脚本自身无 U+2212/207B"; python3 -c ...` ↳ `grep: invalid option -- P usage: grep [-abcdDEFGHhIiJLlMmnOopqRSsUVvwXxZz] [-A num] [-B num] [-C[num]] [-e pattern] [-f ...`（BSD usage）。
- 替代路径（同会话用 python3 完成同一核验/替换）：`n=s.count('\u2212'); s=s.replace('\u2212','-')` ↳ `替换 U+2212 共 3 处 0 (0=无缺字形)`。

## 边界 / 反例

- 本条只覆盖 macOS 自带 BSD grep；GNU grep 与 ugrep（本 harness 里裸 `grep` 可能是 ugrep 包装，见 related）支持 -P，行为需单独确认。
- 报错是硬失败、不会静默——危险只在错误被重定向吞掉、空 stdout 被当成否定结论时（形态相近的坑见 `bsd-grep-empty-subexpression-hard-error`）。
- 只需要普通 ERE 时 `grep -E` 仍可用；本条只否掉 `-P`/PCRE。

## 失败信号（未来命中即该想起本条）

- grep 报 `invalid option -- P` 或打印 usage/选项表。
- 命令带 `-P` 且 stderr 被 `2>/dev/null`，stdout 为空后准备下「没有匹配」的结论。
- 要按 `\x{...}` 码点写法匹配，却直接照搬了 Linux 命令。

---
id: latex-reused-content-needs-preamble-macros
type: lesson
status: candidate
scope: global
domain: documentation
tags: [xelatex, latex, macro, preamble, cross-document, copy-paste, undefined-control-sequence]
triggers:
  - '把章节/段落从一份 .tex 复制到另一份 .tex，编译报 ! Undefined control sequence'
  - '报错指向 \RNum / \ts 这类本文件里 grep 不到的宏名（失败信号：只有源文档导言区定义过）'
  - '新建的第二份报告复用第一份的正文，导言区只抄了 geometry/tcolorbox 一类版面设置'
  - '同一宏名在新旧文档里大小写不一（\Rnum vs \RNum）导致未定义（失败信号）'
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b50b7013-806a-4d2c-bcba-f585ac738de5
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
---

# 跨文档复用正文前先搬导言区宏：\RNum/\ts 在新文档里未定义

## 主张

从一份 .tex 搬正文到另一份时，源文档导言区的自定义宏不会跟着走，第一遍编译就会在全文档第一处用到它的行报 `! Undefined control sequence`。搬之前先 `grep -n 'newcommand' 目标文档` 对照源文档的宏清单，把公共宏抽成共享导言（或用 `\input` 公共 preamble）；也可以先只编译一次、按报错行里的宏名定位缺哪个，而不是逐段猜。

## 证据（本会话命令 ↔ 结果）

- 新文档首编译硬失败：`1610:! Undefined control sequence.  <recently read> \RNum … l.195 \RNum`；修掉后又暴露第二个：`1619:! Undefined control sequence. <recently read> \ts … l.358 …\ttt{med} + $k\cdot$`。
- 目标文档确实没有任何自定义宏定义：`grep -c "newcommand{\\f[lst]}" dynamic_threshold_design.tex` → `0`，`grep -n "newcommand"` 只回 `\renewcommand{\topfraction}…` 一类版面设置。
- 同源的另一份文档栽在宏名大小写上：`sed -i '' 's/\Rnum{/\RNum{/g' dynamic_threshold_architecture.tex` 之后编译计数清零（`错误/未解析/缺字/Overfull/字体/页数: 0 0 0 0 0`）。

## 边界 / 反例

- 若走 `\input` 共享 preamble，宏定义与文档级 `\renewcommand` 的先后顺序要明确（后定义者生效）。
- 报错行号可能被前置文件偏移；定位应以报错里的宏名为主，行号只作参考。

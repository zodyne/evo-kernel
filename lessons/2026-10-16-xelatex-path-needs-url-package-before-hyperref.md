---
id: xelatex-path-needs-url-package-before-hyperref
type: lesson
status: candidate
scope: global
domain: latex
tags: [xelatex, ctex, hyperref, url, path, undefined-control-sequence]
triggers:
  - 'ctex/xelatex 文档里用 \path{...} 排版路径，编译报 ! Undefined control sequence（失败信号）'
  - '中文 LaTeX 报告导言区只加载了 ctex/hyperref，想确认 \path 由谁提供'
  - '给 ctex/hyperref 文档补 \usepackage{url}，纠结该放在哪一行'
  - '改了导言区后要确认两遍 xelatex 都 rc=0'
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4430c1be-bb9b-4952-aad9-3141408620e1
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [xelatex-section-math-hyperref-texorpdfstring]
---

# ctex+xelatex 用 \path 前需加载 url 宏包（放在 hyperref 之前）

## 主张

中文 ctex 文档里用 `\path{...}` 排版路径时，导言区只加载了 ctex/hyperref 会缺 `\path` 的定义，xelatex 报 `! Undefined control sequence`。修复方式：确保 `\usepackage{url}` 已加载，且排在 hyperref 之前。

## 证据（本会话切片，命令 ↔ 结果）

- 修复用的命令自带意图注释：`# ensure \path is available before hyperref`，随后用 `grep -q '^\\usepackage{url}' "CCM原理及其实现.tex" || sed -i '' 's|^\\usepackage{c...` 做检查并在缺失时插入。
- 同一命令里接着跑两遍编译：`pass1 rc=0 pass2 rc=0 --- hard errors --- --- missing chars: 1 290:Missing character: There is no ≈ (U+2248) in font [lm...`——硬错误清零，只剩 1 个与本条无关的缺字。
- 该缺字后续单独修掉后复编：`rc=0 --- errors --- 0 --- missing chars: 0`。

## 边界

- 与 hyperref 的 `\path` moving-argument 问题不同：若 `\path` 写在 `\section`/`\subsection` 标题里，报错形态是 `\Url Error ->\url used in a moving argument`，挪出标题即可，补宏包不解决；本条是 `\path` 本身未被定义。
- 判据是编译日志的 `! Undefined control sequence` 指向用到 `\path` 的位置；修完以两遍编译 rc=0 复核。

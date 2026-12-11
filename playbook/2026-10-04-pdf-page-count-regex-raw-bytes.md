---
id: pdf-page-count-regex-raw-bytes
type: lesson
status: validated
scope: global
domain: document-processing
tags: [pdf, 页数, regex, silent-failure, xelatex]
triggers:
  - "想数一份 PDF 有多少页，准备在原始字节里用 re.findall 找 /Page、/MediaBox 之类标记"
  - "脚本打印 Count entries: [] / MediaBox pages guess: 0，而 PDF 有好几百 KB（失败信号）"
  - "打算把正则扫 PDF 字节得到的 0 页当成『PDF 是空的/坏了』写进报告或结论"
  - "xelatex 生成的 PDF 想快速确认页数，手边没起 PDF 解析器"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0f191-edc4-75e8-a3c4-eb02b5c58677
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [scanned-pdf-empty-text-layer-render-pixmap, rebuild-pdf-verify-against-head-version]
---

# 别用正则扫 PDF 原始字节数页数：492 KB 的 PDF 会静默判成 0 页

## 主张

对 PDF 原始字节做 `re.findall` 来估算页数不可信：实测一份 492,029 字节的 xelatex PDF（`docs/decision_arch_design.pdf`），脚本输出 `Count entries: [] MediaBox pages guess: 0`——匹配列表为空、页数被猜成 0。这个 0 是「正则扫不到明文标记」的结果，不是文档真实页数。

## 为什么

PDF 允许把页面对象压进对象流（object stream），`/MediaBox`、`/Type /Page` 等标记不以明文出现在字节流里；正则匹配不到就返回空列表，而下游把「0 页」当合法数字打印出来，**静默失败长得像结论**（与 `ls --time-style` 被 BS D ls 静默拒掉后输出为空同类）。据此把正常 PDF 判成空文档/损坏，或把错误页数写进报告，都不会有报错提示。

## 边界

- 未压缩、未使用对象流的小 PDF 可能碰巧数对，不能依赖这条捷径。
- 本切片只证明了该启发式会归零；替代工具（PDF 解析器读页数）在本次会话中未实际验证，用时需自行确认。

## 证据（切片命令 ↔ 结果）

- 命令：`python3` heredoc 中 `pathlib.Path('docs/decision_arch_design.pdf').read_bytes()` 后 `re.findall(...)` 数页面标记，再据 `MediaBox` 猜页数。
- 结果：`Count entries: [] MediaBox pages guess: 0`；同目录 `ls -l` 显示 `docs/decision_arch_design.pdf` 为 492,029 字节（Sep 23 10:18）——文件非空，0 页是误报。

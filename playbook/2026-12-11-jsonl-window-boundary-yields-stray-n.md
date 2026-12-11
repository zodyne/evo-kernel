---
id: jsonl-window-boundary-yields-stray-n
type: lesson
status: validated
scope: global
domain: forensics
tags: [ripgrep, rg, jsonl, transcript, quote, escaping]
triggers:
  - "在 pi/Claude 会话 jsonl（一行一条记录）里用『排除反斜杠』的窗口裁上下文取引文"
  - "裁出来的片段以裸露的 n 开头（如 `nsed: RE error`、`n| 2 | 问题替换`），怀疑原文真有个 n（失败信号）"
  - "把从 transcript 裁出的窗口文本当证据粘进报告/提案/条目"
  - "窗口跨过转义换行或转义引号的边界后，引文与被讨论的原文对不上（失败信号）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2eb7-7257-880b-a84e1db21711
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [rg-o-window-search-in-jsonl-transcripts, rg-f-flag-kills-context-window-pattern, pi-transcript-tool-args-encoding-is-per-tool]
---

## 主张

在会话 jsonl 里用「排除反斜杠」的窗口取上下文（`rg -o '[^\\]{0,N}关键词'`）时，窗口起点会落在转义序列的**第二个字节**上，于是每个命中常常多出一个悬挂的 `n`——那是 `\n` 的 `n`，不是内容。裁出来的片段不能直接当引文：先剥掉这个前缀，或改用不以转义边界为边界的裁法。

## 为什么

jsonl 的换行在文件里是字面两字符 `\` + `n`。`[^\\]` 不允许跨过反斜杠，正则引擎找不到更早的起点，只能从反斜杠之后的 `n` 起算，所以 `…\n| 2 | 问题替换…` 被裁成 `n| 2 | 问题替换…`。JSON 里其它转义（`\"`、`\t`、`\\`）同理会在窗口头/尾留下残片。这不是文件里真有个 `n`，只是**显示层残片**。

## 证据（本会话命令 ↔ 结果）

- `rg -o -- '[^\\]{0,70}问题替换' <session>.jsonl` → 首条命中即 `n| 2 | 问题替换：把 " —— …`，同一条输出里还有 `把 n2. **问题替换 (question substitution)**:`、`n| **②` —— 每个命中都带同一个前导 `n`。
- 同文件 `rg -o -- '[^\\]{0,10}…'` → `n| **② 问题替换** | 「与 X 相关」被悄悄换成…`（窗口更窄，前缀仍是裸 `n`）。
- 另一份会话文件 `rg -o -- '[^\\]{0,2}…'` → `nsed: RE error: illegal byte sequence`（两处），原文是换行后的 `sed: RE error…`。

## 边界 / 反例

- 本切片只观察到 `\n` 造成的裸 `n`；`\"`（引号残片）、`\t`、`\\` 的同类残片**未在本会话验证**，机制相同但别当已实测。
- 残片是「窗口起点」的属性，不是文本的属性：拿 `nsed:` / `n| 2 |` 去文件里反向 grep 会 0 命中——别据此下「找不到原始出处」的结论。
- 换成 `.{N}` 定长窗口能从更早处起算，但会跨过转义边界进到 JSON 结构里（字段名、逗号），同样不能直接当引文。
- 本条不解决「命中是别处引用而非执行」的问题（见 related 的 transcript 取证条目）；它只管引文表面污染。

## 失败信号（未来命中即该想起本条）

- 引文里出现 `nsed:`、`n| `、`n2.` 这类开头字母明显不属于句子的片段，而你还打算把它写进报告。
- 用裁出的片段回搜原文时 0 命中，却判定「证据不存在」。

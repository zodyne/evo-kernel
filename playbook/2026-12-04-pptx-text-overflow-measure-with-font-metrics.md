---
id: pptx-text-overflow-measure-with-font-metrics
type: lesson
status: validated
scope: global
domain: pptx
tags: [pptx, 排版, 溢出, pil, fonttools, before-after, 复核]
triggers:
  - "检查 pptx 排版布局，但机器上没有任何能渲染幻灯片的软件"
  - "想知道某一页哪一段文字会压出文本框（只要页号 + shape 号 + 超出的 pt）"
  - "改完 pptx 要给出 before/after 的排版差异，而不是『看起来好多了』"
  - "投影/打印场景下怀疑小字或换行会溢出，无从逐个肉眼比对"
  - "需要一条可复跑的 pptx 排版基线脚本"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239ca-ce74-75ce-8eef-5d181559f30f
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [pptx-manual-edit-package-level-validation, pptx-media-slot-verify-by-sha256]
---

# 不能渲染 pptx 时，用字体度量算「超框多少 pt」，直接点名页号+shape

## 主张

没有 PowerPoint/LibreOffice 可渲染时，排版复核可以只用「PIL 写字体的度量 + shape 的 cx/cy」完成：按 run 的字号把文本排成外接框，与 shape 框相减，输出 `Pxx shape N before: text extends X pt below / Y pt right of box: <首行文字>`。本次据此点名了要改的位置（P01 shape 8 下方超 15.0pt、P05 shape 3 下方超 7.4pt 等），并用同一脚本跑 `before` / `after` 两轮作为改动前后基线。

## 证据（切片命令 ↔ 结果）

- `$ python3 .ppt-review.NiBv1D/review_render.py 'Natalie_I_Can_Help_Speech.pptx' before; …` → `P05 shape 3 before: text extends 7.4pt below / 0.0pt right of box: I Can Tidy | My Room P05 shape 5 before: text extends`。
- `P01 shape 8 before: text extends 15.0pt below / 0.0pt right of box: Small hands, warm heart — | how everyday kindness ma…`（同轮输出）。
- 脚本形态可见：`review_render.py` 是本次新建的三个脚本之一（`build.py` / `review_render.py` / `make_deck.py`），并在成品阶段被再跑一次：`python3 .ppt-review.NiBv1D/make_deck.py; python3 .ppt-review.NiBv1D/review_render.py "$file" after`。
- 交付自检也走命令而非肉眼：`Verified: 14 slides, slide text and original images/notes intact, original MP3 embedded byte-for-byte, first-slide autop…`（连跑两轮）。

## 为什么

pptx 里文字是否「出框」是纯几何问题：run 的字符数 × 该字体的 advance width 得到文本宽，× 行高得到文本高，与 `<a:off>/<a:ext>` 给的框比就有符号化的差值。它的价值在于**定位**（第几页第几个 shape、超多少 pt、往哪个方向超），比「翻 14 页找哪块难看」便宜得多，而且 before/after 可复跑、可进 diff。

## 边界 / 反例

- 「几何上超框」不等于「视觉上难看」：本次渲染目录始终为空（见另一条关于「容器现装 LibreOffice 出不来 PDF」的提案），没有任何渲染图/PDF 能证明这些 pt 数与真实观感一致。
- 数字的可信度完全压在字体上：字体被 `fc-match` 静默替代（Calibri→Verdana）时算出的是替代字体的度量，见另一条关于 fc-match 静默替代字体的提案。
- 只处理了「下方/右方超出」，未覆盖重叠、遮挡、自动换行后行数变化这类需要排版引擎的问题。

## 失败信号

- 拿到的是「这页看起来有点挤」而不是「P05 shape 3 下方超 7.4pt」。
- 改动后无法说明到底哪几个 shape 的溢出被消掉了。
- 同一份 pptx 两次测量结果不一致（字体或字号解析不稳定）。

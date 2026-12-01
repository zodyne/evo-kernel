---
id: tikz-single-page-pdf-to-png-for-slides
type: lesson
status: candidate
scope: global
domain: latex
tags: [tikz, xelatex, pdftoppm, pil, pptx, figure]
triggers:
  - "给 PPT/汇报页做示意图，想用 TikZ 出图再嵌成位图"
  - "xelatex 编译单页 TikZ 图后要拿 PNG 嵌幻灯片"
  - "插图要按幻灯片槽位缩放，但不知怎么控制成品像素尺寸"
  - "TikZ 图改了好几版，要确认 PPT 里嵌的是最新版（失败信号：图改了 PPT 还是旧的）"
  - "想给幻灯片图形定一个可复现的出图链路"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a0a7b714-6ca2-4a03-9138-47e68ff09c08
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [tikz-render-to-original-cm-scale-calibration, pptx-media-slot-verify-by-sha256]
---

# 幻灯片插图链路：单页 TikZ → xelatex → pdftoppm -png → PIL 定尺寸 → 嵌入后用 hash 对回

## 主张

本会话给幻灯片出图走的是这条链路：写单页 TikZ `.tex`（编译出的 PDF 页面尺寸就是图尺寸，如 `Page size: 936.53 x 207.72 pts`）→ `xelatex -interaction=nonstopmode <fig>.tex` → `pdftoppm -png` 栅格化（产物 `fw-1.png` 等）→ 按幻灯片槽位把 PNG 缩放到目标像素（framework 成品 `(1500, 607)`、network 成品 `(2388, 1553)`）→ 嵌进 pptx，最后用 sha256 把嵌入槽位对回源图（`image10 == abstract schematic: True` / `image10 == flow`）。framework / network / flow 三张示意图都走了同一条链路。

## 证据（本会话命令 ↔ 结果）

- 编译：`xelatex -interaction=nonstopmode framework.t…` → `exit 0 Page size: 936.53 x 207.72 pts fw-1.png`；同类输出还有 `Page size: 572.96 x 372.71 pts nw-1.png`、`Page size: 577.2 x 364.31 pts fl-1.png` 等——每张图一个单页 PDF。
- 栅格化 + 定尺寸：`(cd latex && pdftoppm -png …)` → `fw-1.png (1500, 607) 290 KB framework (3903, 866) … img/framework.png`；network → `network (2388, 1553) 7.96 x 5.18 in`。
- 嵌入确认：`image10 == abstract schematic: True`，换图后 `… image10 == flow`。

## 为什么

TikZ 保持矢量可编辑、字形/线宽可控，比直接截图稳；`pdftoppm` 一次栅格化再按页面槽位缩放，能把「图的逻辑尺寸」与「幻灯片上的像素尺寸」解耦，改图重编后只需重跑同一链路。嵌入后用 hash 对回（见 related 条目）避免「改了源图但 PPT 里还是旧图」。

## 边界 / 反例

- 切片未展示 `.tex` 的文档类与 geometry 设置，只说观测到单页 PDF、页面尺寸随图变化；`standalone` 之类的写法是常见做法但本次未直接看到。
- 缩放后的具体函数/插值未展示（输出里只有成品的宽高与大小），也未展示对不同宽高比图的统一缩放策略（本次各图的目标尺寸并不相同）。
- 中间产物与缩放在 `/private/tmp/.../ppt` 沙箱目录，最终交付件是拷到桌面的 pptx。

## 失败信号（未来命中即该想起本条）

- .tex 改了、xelatex 也重跑了，但幻灯片里还是上一版图（没重跑栅格化/缩放/嵌入链，或嵌入了旧文件）。
- 成品 PNG 的像素尺寸与槽位不符，版面上图被拉伸/溢出。
- 栅格化产物是空图/缺字（xelatex 日志有 warning 被忽略）。

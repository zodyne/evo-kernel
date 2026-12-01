---
id: img2pdf-convert-one-image-per-page
type: fact
status: validated
scope: global
domain: document-processing
tags: [img2pdf, pdf, 拼版, contact-sheet, layout]
triggers:
  - "用 img2pdf.convert([...]) 把一批图片转 PDF，结果页数正好等于图片张数"
  - "想把几十张图排成 A3/A4 拼版（contact sheet），找 img2pdf 的每页多图参数"
  - "img2pdf 生成的 PDF 一图一页，不符合『排列/拼版』需求（失败信号）"
  - "看 img2pdf 的 layout_fun / FitMode，以为它能控制一页放几张"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dcb7fd9d-b946-4d2f-a1bb-dbe726a612a2
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [pdf-page-count-regex-raw-bytes]
---

# `img2pdf.convert()` 是一图一页：一页多图要自己算坐标/拼版

## 主张

`img2pdf.convert([...])` 对每个输入图片生成一页；21 张图直接转换得到 **21 页** A3（切片原文 `21 pages -> .../图片合集-A3.pdf`）。它的 layout 钩子（`get_layout_fun(pagesize, imgsize, border, fit, auto_orient)` / `FitMode`）解决的是**单张图在自己的页内如何缩放/摆放**，不是「一页放几张图」。要一页多图（拼版 / contact sheet），必须自己按页算行列与坐标、把图摆到同一张页面上。

本会话为拿到「1 页 A3 放 21 张」和「2 页 A4 放 10/11 张」，另写了 `/tmp/make_a3_single.py`、`/tmp/make_a4_multi.py`，并逐页打印 `rows=[...]` 与 `coverage=...%` 来比较分配。

## 为什么

PDF 的一页是画布，img2pdf 的输入模型是「图片 → 页」，没有「每页 N 图」的入口。误以为 `convert()` 能拼版，会先拿到 N 页的成品，再整轮返工。

## 怎么做

1. 先确定每页张数、页数、纸张与横竖；这决定的是拼版算法，不是 `convert()` 参数。
2. 一页多图：要么先把一页的图合成一张位图再交给 img2pdf（注意最终 dpi），要么直接在页面画布上按矩形摆图。
3. 拼完必须核对页数与页面尺寸（`mdls` / MediaBox / 渲染成 PNG），别只看脚本打印的「N pages」。

## 边界

- 切片没有保留这两个脚本的源码，因此**不能**断言它们用的是 PIL 还是 reportlab，也不能断言 img2pdf 绝对无法一页多图；被证实的只有「直接 `convert()` 得到一图一页」。
- 切片里首次 `img2pdf.convert(...)` 曾报错（`make_a3_pdf.py` line 23，traceback 被截断），随后作者去读 `get_layout_fun`/`FitMode` 源码才跑通；具体报错文本不在切片内，本条不解释那次报错。

## 证据（切片命令 ↔ 结果）

- `cd ... && /tmp/pdfvenv/bin/python /tmp/make_a3_pdf.py ...` → `21 pages -> /Users/zodyne/Desktop/untitled folder/图片合集-A3.pdf`；随后 `mdls` 确认 `kMDItemNumberOfPages = 21`。
- `python3 -I /tmp/make_a3_single.py ...` → `21 images on 1 A3 page -> .../图片合集-A3-单页.pdf rows: [3, 4, 5, 4, 5]`。
- `python3 -I /tmp/make_a4_multi.py ...` → `page images=13 rows=[3, 3, 4, 3] coverage=94%` / `page images=8 rows=[2, 3, 3] coverage=89%` / `21 images on 2 A4 pages`。

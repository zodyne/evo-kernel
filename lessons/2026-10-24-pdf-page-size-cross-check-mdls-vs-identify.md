---
id: pdf-page-size-cross-check-mdls-vs-identify
type: lesson
status: candidate
scope: global
domain: pdf-tooling
tags: [pdf, imagemagick, mdls, mediabox, 验收, orientation]
triggers:
  - "生成 PDF 后要验收页面是不是 A3/A4、方向对不对"
  - "magick identify 报 842x1191，mdls 报 1190.55x841.89，两个读数对不上"
  - "想不打开 PDF 就核对页数与页面尺寸"
  - "PDF 页面方向看起来不对，怀疑 pagesize / rotate 写错"
  - "strings file.pdf | grep MediaBox 零命中，想据此判定 PDF 损坏"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dcb7fd9d-b946-4d2f-a1bb-dbe726a612a2
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [pdf-page-count-regex-raw-bytes, macos-sips-pdf-first-page-use-pdftoppm, pymupdf-getpixmap-dpi-must-be-integer]
---

# PDF 页面尺寸/方向别只信一个工具：mdls 与 `magick identify` 会给出相反读数

## 主张

同一份 PDF 的页面宽高在不同工具下可能相反：本会话的 21 页 A3 文件，`mdls -name kMDItemPageWidth -name kMDItemPageHeight` 报 **1190.551181 × 841.889764**（横向），而 `magick identify` 报 **842x1191**（竖向）。因此「纸张是 A3 还是 A4、横版还是竖版」不能只看单一工具的 `WxH`，要交叉核对 MediaBox 数值、Spotlight 元数据和实际渲染图。

## 为什么

两个命令取的不是同一个量：`identify` 给的是它解析/渲染出的页面几何（整数 pt，方向可能被归一），`mdls` 给的是 Spotlight 索引的页面属性（更接近显示尺寸）。本切片没有继续查 `/Rotate`，**无法判定哪个才是「对」的**；能确定的是二者会冲突，拿其中一个直接下结论就可能把横向 A3 判成竖向（或反之）。

## 怎么做（按可信度递增）

1. 读 MediaBox：`strings file.pdf | grep -m3 MediaBox`——本会话单页 A3 得到 `[ 0 0 841.92 1190.64 ]`，最终 A4 得到两条 `[ 0 0 595.2 841.92 ]`。只对未压缩对象流有效，**零命中不等于 PDF 坏了**。
2. 读元数据：`mdls -name kMDItemNumberOfPages -name kMDItemPageWidth -name kMDItemPageHeight file.pdf`（页数 + 宽高；注意它可能与 MediaBox 方向相反）。
3. 渲染目视：`magick -density 40 "file.pdf[0]" -background white -flatten -resize 400x /tmp/check/p%d.png`，看方向、留白、是否有内容被切。
4. 要机器判定，用 PDF 解析器（`pdfinfo` / PyMuPDF）读页数与 MediaBox，而不是 grep 字节。

## 边界

- 只有 **1 份文件**（21 页 A3）观察到 mdls 与 identify 方向相反；同会话的单页 A3 两者一致（都指向竖向 842×1191），说明不是每次必现。
- 切片未检查 `/Rotate`，所以本条不主张「identify 错了」或「mdls 错了」；只主张不能单点采信。
- `strings|grep MediaBox` 对压缩对象流会静默 0 命中，见 related 条目；别把它当唯一验收手段。

## 证据（切片命令 ↔ 结果）

- `mdls -name kMDItemNumberOfPages -name kMDItemPageWidth -name kMDItemPageHeight "图片合集-A3.pdf"` → `kMDItemNumberOfPages = 21`、`kMDItemPageHeight = 841.889764`、`kMDItemPageWidth = 1190.551181`。
- 同一文件 `magick identify "图片合集-A3.pdf"` → `PDF 842x1191 842x1191+0+0 16-bit sRGB`。
- `strings "图片合集-A3-单页.pdf" | grep -m3 MediaBox` → `/MediaBox [ 0 0 841.92 1190.64 ]`，`magick identify` → `842x1191`（此份一致）。
- `strings "图片合集-A4-多页.pdf" | grep MediaBox` → 2 条 `/MediaBox [ 0 0 595.2 841.92 ]`（A4 竖版，2 页）。
- 渲染核对：`magick -density 40 "图片合集-A3.pdf[0]" -background white -flatten -resize 400x /tmp/a3check/p%d.png` → 生成 `p1.png p2.png p5.png`；A4 版用 `-density 60 ... -resize 700x` 渲染出 `a4_top.png`，同目录另有拼合预览 `a4_joined.png`（1.7 MB）。

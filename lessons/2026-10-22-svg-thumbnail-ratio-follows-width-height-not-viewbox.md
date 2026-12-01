---
id: svg-thumbnail-ratio-follows-width-height-not-viewbox
type: lesson
status: candidate
scope: global
domain: macos
tags: [macos, qlmanage, svg, thumbnail, quicklook, verification]
triggers:
  - "要把 HTML/SVG 出成 PNG 看一眼，但机器上没有 Chrome/Chromium/playwright（失败信号：截图工具全缺）"
  - "改了 SVG 的 viewBox 想换出图比例，qlmanage 出来的缩略图尺寸一点没变"
  - "SVG 缩略图被拉成非预期长宽比（或留白），检查是不是 width/height 属性写死了"
  - "脚本 replace 之后没回读文件，两次渲染产物大小完全相同（失败信号：改动没落地）"
  - "macOS 上给交付文档/配图做快速视觉核验"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ef7907c6-b843-4dc9-a9b5-471500e3382b
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [qlmanage-epub-thumbnail-hangs]
---

# 改 SVG 出图比例要改 width/height（不是 viewBox），改完必须回读文件确认替换命中

**主张**
机器上没有 Chrome/Chromium/playwright 时，macOS 自带的 `qlmanage -t -s <px> -o <dir> <file>` 可以直接把 HTML/SVG 出成 PNG（本次 HTML 出了 407K 的整页图）。但 SVG 的缩略图比例由根元素的 **`width`/`height` 属性**决定，不跟 `viewBox` 走；只改 `viewBox` 的替换若没命中，渲染产物会和上一次**字节量级完全相同**，看起来「改了」其实没改。

**为什么**
`qlmanage` 走 QuickLook 的 SVG 渲染，按根元素声明尺寸出图；`viewBox` 只定义内部坐标映射。而脚本化改 SVG 最常犯的错是拿一段「看起来唯一」的字符串做 `replace`，属性顺序/多空格/style 位置一变就静默不命中——文件没变、出图没变，但脚本照样打印 `ok`。两个失效叠在一起时，唯一的信号就是产物尺寸没动。

**证据（切片命令 ↔ 结果）**
- 无浏览器确认：`ls -d "/Applications/Google Chrome.app" …; ls -d "/Applications/Chromium.app" …; command -v …` → `no-chrome no-chromium no-playwright`。
- `qlmanage` 出整页预览：`qlmanage -t -s 1400 -o /tmp /tmp/pcf_bundle_v2_management.html` → `-rw-r--r--@ 1 zodyne wheel 407K … /tmp/pcf_bundle_v2_management.html.png`。
- 从 HTML 里抽出的 SVG：`wrote 5131 -rw-r--r--@ … 113K … /tmp/diagram_check.svg.png`。
- 第一次「改成方形」的尝试：替换 `viewBox="0 0 980 400" width="9…` 后重渲染 → `ok … 113K … diagram_check_square.svg.png`（与上一次同为 113K）。
- 回读才暴露真相：`head -c 400 /tmp/diagram_check_square.svg; grep -o 'viewBox="[^"]*"'` → `<svg xmlns="http://www.w3.org/2000/svg" class="diagram" width="980" height="400" …`（`width/height` 根本没变）。
- 改成替换 `width="980" height="400" style="backgr…` → `ok … 85K … diagram_check_square.svg.png`（比例变了，字节数才跟着变）。

**边界 / 反例**
- `-s` 控制的是输出缩略图的最大边长，不是最终宽高比：比例由 SVG 自身尺寸决定，所以「-s 调大」不会修掉被拉扁的图。
- 若 SVG 只有 `viewBox` 而没有 `width`/`height`，渲染器会退化成默认尺寸/自适应；此时改 `viewBox` 才可能影响结果——本条实测的是「两者都有、`width`/`height` 说了算」的情形。
- `qlmanage` 不是浏览器：脚本、外链字体、CSS 变量、`<foreignObject>` 都可能不生效；要验交互/排版仍得用真浏览器。EPUB 场景下 `qlmanage -t` 还会挂住（见 `qlmanage-epub-thumbnail-hangs`）。
- 本次没有比对像素内容，只比对了产物字节数；「尺寸变了」不等于「图渲染对了」。

**失败信号（未来命中即该想起本条）**
- 两次渲染的 PNG 大小一模一样（如 113K → 113K），而你以为改了 SVG。
- 脚本打印 `ok` 但 `grep` 回读属性仍是旧值 —— 替换字符串没匹配上。
- 缩略图比例和 SVG 里写的 `viewBox` 对不上。

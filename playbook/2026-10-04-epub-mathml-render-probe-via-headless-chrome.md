---
id: epub-mathml-render-probe-via-headless-chrome
type: lesson
status: validated
scope: global
domain: doc-toolchain
tags: [epub, mathml, 公式, 渲染验证, headless-chrome, 截图, 探针]
triggers:
  - "EPUB/HTML 里的 MathML 公式到底渲染成什么样要看一眼，但手边没有电子书阅读器"
  - "想在解压后的 EPUB XHTML 里按小节 id / 锚点定位某条行间公式（失败信号：查出来的『所属 id』是空的）"
  - "交付前要抽检长文档里某类元素的真实渲染效果（公式 / 表格 / 封面）"
  - "需要一条可复现的『抽片段 → 独立页面 → headless 截图』验证流程"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0f181-5636-72c4-96c3-65b9feb865c1
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [playwright-chromium-arm64-binary-path, nvim-render-verify-via-tmux-capture-pane, macos-sips-pdf-first-page-use-pdftoppm]
---

# 抽检 EPUB 公式渲染：把片段抽成独立 XHTML 再用 headless Chrome 截图，别去整本里按锚点定位

## 主张

要确认 EPUB 产物里 MathML 公式的实际渲染，**不要**在解压出来的整本 XHTML 里按小节 id / 锚点找行间公式——本次在 `text/ch005.xhtml`（该章 25 条行间公式、5350 处 `id="..."`）里查前 3 条 display math 的归属 id，全部返回 `(无)`，说明行间公式并不挂在你以为的锚点上。可复现的做法是：从 XHTML 里按位置**抽出含公式的片段，拼成一个自包含的 `_probe.xhtml`**，再用 headless Chrome 对它截图落盘，人看一张图即可。

## 为什么

整本 XHTML 定位法把「找公式」和「看渲染」两件事耦在一起，前一步失败就全卡住；探针法把范围缩到几十 KB 的独立页面，一次截图就能看到行内公式（38 条）与行间公式（5 条）在真实浏览器排版下的样子——包括有没有退化成原始 TeX、有没有溢出/裁切。附带好处：探针页不必依赖 EPUB 阅读器，headless Chrome 即可。

## 证据（切片命令 ↔ 结果）

- 锚点定位失败：`cd /tmp/epubview/EPUB && python3 - <<'PY' ...` → `block math 序号 1 所属 id: (无)` / `序号 2: (无)` / `序号 3: (无)`；同一命令输出 `ch005 display math 总数: 25`。
- 该文件并非没有锚点：`grep -c 'id="' text/ch005.xhtml` → `5350`，` id="..."` 样本为 `id="第-04-章-cfar-恒虚警检测"`、`id="cb2"` 等——所以 `(无)` 不是文件缺 id，而是公式节点不落在带 id 的元素里。
- 探针可行：`写出 _probe.xhtml: 22144 bytes; 行间公式 5 行内公式 38`，随后得到 `-rw-r--r--@ 1 zodyne wheel 527653 Sep 30 16:56 /tmp/shots/math_probe.png`（52 万字节的渲染图）。
- 同一手段也用于封面等其它抽检：`Google Chrome for Testing ...` 依次产出 `cover.png`(406744 bytes) 与 `t05_top.png / t05_alpha.png / t01_tbl.png / t01_nav.png`。
- 收尾清理（探针是写进解压产物的，用完要撤）：`rm -f /tmp/epubview/EPUB/text/_probe.xhtml /tmp/shots/*.png; rmdir /tmp/shots` → `清理完毕`。

## 边界

- 本次只抽了 ch005 的 5 条行间公式做探针，**不是全量抽检**；切片也没有对截图做程序化判读（如 PIL 扫描），「渲染正确」这一步仍依赖人看。
- 探针页是临时文件，本次直接写在解压目录 `EPUB/text/` 下，验证后必须删；若要固化成流程，应写到解压目录之外。
- 截图的可行性依赖本机 Playwright 缓存的 Chrome for Testing，路径口径见 related `playwright-chromium-arm64-binary-path`。

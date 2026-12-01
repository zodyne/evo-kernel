---
id: headless-chromium-page-verify-console-overflow
type: lesson
status: candidate
scope: global
domain: web-artifact-verification
tags: [headless, chromium, playwright, console-errors, overflow, screenshot, html]
triggers:
  - "交付交互式 HTML/课件/playground 前，想用机器代替'打开看看'"
  - "页面源码里没法判断 JS 运行时是否报错（失败信号：只审过源码与 python 校验）"
  - "无头浏览器加载后只截图，没有收集 console/page error"
  - "手机宽度（~390px）下页面右侧被裁或出现横向滚动（失败信号）"
  - "要批量验证多页 HTML 的 widget/iframe/canvas 是否都能跑起来"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6b104b36-8783-4b7e-92b1-13730010d689
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: []
---

# 交互式 HTML 交付前用 headless chromium 过三关：console error、截图、窄宽度溢出量

## 主张

交付交互式 HTML（课件/playground/widget）前，用 headless chromium 逐页加载并做三件事：① 收集 console/page error 并断言为空；② 截图留证；③ 在窄宽度（本会话 390px）量 `scrollWidth / innerWidth`，把横向溢出量出来。这三件事都是源码审查和"本地 def 校验"替代不了的——JS 错误只在运行时炸，溢出只在真实排版下出现。

## 为什么

交互件的失败模式是"源码看着对、浏览器里跑不起来"：脚本里一个未定义变量、iframe 里 canvas 初始化失败、CSS 在某宽度下撑破容器，都不会让文件校验失败。headless 浏览器把页面真正执行一遍，console error 是硬信号；`scrollWidth > innerWidth` 是横向溢出的确定判据（本会话 390px 下量到 831 vs 390，直接暴露问题）。截图则给"无报错"加上可视证据，并留下回归对照。

## 证据（切片命令 ↔ 结果）

- 环境：`npx --no-install playwright --version` → `Version 1.61.1`；`ls ~/Library/Caches/ms-playwright` → `chromium_headless_shell-1223/1228/1234`、`chromium-1223/1228/…`（缓存里已有可用的 headless 二进制）。
- 批量截图脚本（`shot.js`/`shot_widget.js`/`shot_doc.js`，见写文件列表 `lab/shot.js`、`lab/shot_widget.js`、`lab/shot_doc.js`）：
  - `== budget no errors == phase no errors == probe no errors == playground no errors`；
  - `node shot.js index.html shots/index…` → `no errors no errors no errors`；
  - `node shot_widget.js lessons/0011-em-…` → `iframe canvases: 3 no errors`、`iframe canvases: 1 no errors`（连 iframe 内 canvas 数一起数出来）；
  - `node shot_doc.js` → 产出 `fig-collapse.png fig-cond.png fig-ladder.png fig-sweep.png lab-act.png net-evidence.png tbl-acthead.png …` 全部 `no errors`。
- 溢出量（`ovf.js`）：`390 light scrollWidth/innerWidth 831/390 no errors  1280 dark scrollWidth/innerWidth 1280/1280 no errors`。
- 后续修 `widget.css`/`playground.html` 后再截图 → `iframe canvases: 3 no errors`（修复路径也用同一闸门复核）。

## 边界 / 反例

- "no errors" 只证明无 JS 异常，不证明画得对；视觉正确仍需人看截图或做像素回归。
- `iframe canvases: N` 依赖选择器，页面结构一变数字就失真，不能当断言用。
- headless chromium ≠ 真 Safari/移动端；本会话末条也注明未测 Safari 与手机宽度实机。
- arm64 上别硬拼 `chrome-mac/Chromium.app` 老路径，取 headless 二进制要走真实缓存路径（见 ops/proposals/2026-10-04-playwright-chromium-arm64-binary-path.md）。

## 失败信号（未来命中即该想起本条）

- 交付前只跑了 HTML 语法/链接检查，从未在浏览器里执行过。
- 截图存在但没人看过 console 输出。
- 只在 1280 宽验收，窄屏溢出无人测。

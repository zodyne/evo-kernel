---
id: menubar-level24-two-windows-capture-by-owner-and-alpha
type: lesson
status: validated
scope: global
domain: macos
tags: [menubar, screencapture, cgwindowlist, alpha, windowserver, 菜单栏]
triggers:
  - "截了菜单栏窗口想判断覆盖层/黑化有没有生效，结果整条是壁纸色"
  - "用 screencapture -l 抓菜单栏，得到的图 alpha 全 255、看不出菜单文字在哪"
  - "CGWindowList 里同一位置冒出多个 level 24 的窗口，不知道哪个才是菜单内容"
  - "菜单栏类工具改完自测『空白处不是黑的』，怀疑实现没生效（失败信号）"
  - "想按窗口裁剪菜单栏做像素判据，需要先选对窗口 id"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25888-80d3-7772-8110-f07136988cb3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [screencapture-r-points-output-2x-pixels, screencapture-l-applescript-window-id-fails, menu-bar-visual-tool-verify-by-on-off-pixel-diff]
---

# 菜单栏位置有多个 level-24 窗口：截图前按 owner 选，判据用 alpha 统计

## 主张

菜单栏不是一个窗口。本机同一块 `(0,0,1710,43)` 至少有两个 level 24 窗口：

1. `79519`，owner `Window Server`，名字 `Menubar`；
2. `79000` / `78992`，owner 是**前台 app**（当时 Safari），同样是 1710×43。

`-l79519` 截出来是一张 alpha 全 255、颜色接近壁纸的图；`-l79000` 截出来只有 7178 个非透明像素、**0 个不透明像素**。所以「截菜单栏 → 看那块黑没黑」这种判据必须先按 owner 选对窗口，再用 alpha/颜色分布统计，而不是对整张图取平均色或只看文件大小。

## 证据（切片命令 ↔ 结果）

- 窗口清单（按 owner 打印）：`$ swift - <<'SWIFT'` … `let app = ws.menuBarOwningApplication ?? ws.frontmostApplication` …
  → `Optional("Safari") Optional(95830) 79519 24 Window Server Menubar (0.0, 0.0, 1710.0, 43.0) isOnScreen 1 share 1 76007 24…`
- ScreenCaptureKit 的同一份目录里并列出现：`79519  24 true (0.0, 0.0, 1710.0, 43.0) 79000 Safari 0 false (0.0, 0.0, 1710.0, 43.0) 78992 Safari 0 false (0.0, 0.0, 17…`
- 截 WindowServer 那个：`screencapture -x -t png -o -l79519 "$probe/menu.png"` → `pixelWidth: 3420   pixelHeight: 86   hasAlpha: yes`；
  像素统计 → `menu alpha0 0 alpha255 294120 nonzero 294120 5 NSCalibratedRGBColorSpace 0.623529 0.529412 0.615686`（294120 = 3420×86，即**每个**像素 alpha 都满，整体呈浅紫调）。
- 截前台 app 那个：`for n in 79000 78992 78983 78976 25; do screencapture -x -t png -o -l"$n" …` 都出图（3420×86），统计
  → `79000 pixels of 294120 nontransparent 7178 high-alpha bright 0 high-alpha dark 0 opaque 0`（7k 个字形像素，零个完全不透明）。
- 走 SCK 按「菜单栏层/状态栏层/两者」分别抓，同样只得到 `legacy-menu windows 1 3420 86 alpha gap 0.0`。

## 为什么

菜单栏由 WindowServer 与前台进程分工渲染：WindowServer 持有一条底，app 提供自己的菜单层。`screencapture -l` 对 WindowServer 的菜单栏窗口做的是「合成后取景」，于是透明度被抹平（alpha 255）且背后壁纸混进来；真正的菜单/图标在 app 那个窗口里，且是半透明字形（opaque=0）。这两点合起来意味着：任何「整图平均色变黑了吗」的判据都会在错误窗口上稳定给出「没生效」，把调试带向实现层而不是取样层。

## 边界 / 反例

- 没逐一确认 79000 与 78992 里哪一个承载菜单文字、哪一个只承载状态项图标；本条只主张「同一几何上存在多个 level 24 窗口，且两者 alpha 分布截然不同」。
- owner 名字随前台 app 变（Safari → 别的 app），窗口 id 也会随 app 切换而变，不能缓存 id。
- `alpha0 0` 只说明没有 alpha=0 的像素，不等于「菜单栏是纯色」；颜色仍是合成后的壁纸调。

## 失败信号

- `screencapture -l <菜单栏 id>` 的产物 alpha 全 255，却与屏幕观感不符（背景色而不是菜单栏色）。
- 菜单栏像素统计里 `opaque 0` 但 `nontransparent > 0`，却被解读成「没有画任何东西」。
- 拿 WindowServer 的 `Menubar` 窗口 id 当「当前 app 的菜单」用。

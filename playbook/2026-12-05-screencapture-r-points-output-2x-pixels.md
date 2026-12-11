---
id: screencapture-r-points-output-2x-pixels
type: lesson
status: validated
scope: global
domain: macos
tags: [screencapture, retina, 菜单栏, 刘海, sips, 像素换算]
triggers:
  - "用 screencapture -R 截菜单栏/刘海那条，量出来的高度是 88 而不是 44（失败信号）"
  - "把 -R 截图的像素宽当成 UI 逻辑宽，去和 1280 宽的界面尺寸对比"
  - "要按 point 计算的界面几何（菜单栏、刘海、状态栏）与截图像素数对不上"
  - "在 Retina 上截图后要把像素换算回 point（或反过来）"
  - "system_profiler 报 2560x1664，UI 却像是 1280 宽，截图宽度又是 2 倍"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23abb-9407-77dd-b0e7-e42a06711173
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [menubar-level24-two-windows-capture-by-owner-and-alpha, menu-bar-visual-tool-verify-by-on-off-pixel-diff]
---

# screencapture -R 的参数是 point，Retina 上输出 2 倍像素

## 主张

`screencapture -R<x,y,w,h>` 里的矩形是**逻辑 point**，产出 PNG 是**物理像素**：本机（Apple M3 / Built-in Liquid Retina，Resolution 2560x1664）上 `-R0,0,1200,60` 出 2400x120，`-R0,0,1280,110` 出 2560x220。所以从截图量出来的像素数要除以 2 才是 point——否则会把 44pt 高的黑条读成 88pt，界面尺寸结论直接翻倍。

## 证据（切片命令 ↔ 结果）

- `$ cd /tmp && python3 -c "…im = Image.open('topstrip.png')…print('size', im.size)…"` → `size (2400, 120)`，而截图命令是 `screencapture -x -R0,0,1200,60 topstrip.png`（1200×60 输入 → 2400×120 输出）。
- `$ screencapture -x -R0,0,1280,110 check.png && sips -g pixelWidth -g pixelHeight check.png | tail -2` → `pixelWidth: 2560` / `pixelHeight: 220`。
- `$ system_profiler SPDisplaysDataType … | rg -i "resolution|display type|…"` → `Chipset Model: Apple M3` / `Display Type: Built-in Liquid Retina Display` / `Resolution: 2560 x 1664 R…`。
- 反推验证：`… black rows span: 0 - 87 height_px= 88 => points: 44.0` —— 同一条命令里除以 2 得到的 44pt 正好是刘海/菜单栏黑区的合理高度，而 88 是像素值。

## 为什么

Retina 屏的 backing scale factor = 2：窗口/截图 API 收 point，落盘时按物理像素采样。凡是「先截一张再用 PIL 量边界、然后和 macOS 的 point 尺寸（菜单栏 24/25pt、刘海 ~32-38pt 等）比较」的流程都会踩到这一层，且方向是恒定的 2 倍偏差。

## 边界 / 反例

- 外接非 Retina 显示器 scale=1，同一段代码不除以 2 才是对的；多显示器拼接时各屏 scale 可能不同，不能全局硬编码 2。
- 本次只验证了 `-R` 矩形截取 + `-x`；没有验证窗口模式 `-l` / 交互模式是否同样按 point 解释。
- 更稳的做法是先看 `sips -g pixelWidth` 与逻辑宽度之比，而不是写死 2（本次两者都是 2 倍）。

## 失败信号

- 截图量出的菜单栏/刘海高度恰好像是目标值的两倍（88 vs 44）。
- 截图宽度是 `system_profiler` 里 UI 逻辑宽度的两倍（2560 vs 1280）。
- 用同一份 point 坐标去 `-R` 截两次，产物尺寸与请求尺寸不等且差 2 倍。

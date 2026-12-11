---
id: menu-bar-visual-tool-verify-by-on-off-pixel-diff
type: lesson
status: validated
scope: global
domain: macos
tags: [screencapture, 菜单栏, notch, 像素采样, 验收, pil]
triggers:
  - "装完菜单栏/刘海类视觉工具，要证明它真的改变了屏幕而不只是进程在跑"
  - "pgrep 到 app 进程还活着，就认为效果已生效（失败信号）"
  - "验收一个没有日志、没有状态输出的纯视觉工具（隐藏刘海、黑化菜单栏）"
  - "截了两张同区域图想判断有无差别，却只靠肉眼或文件大小"
  - "app 自称已启用，但用户看不出菜单栏有没有变化"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23abb-9407-77dd-b0e7-e42a06711173
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [screencapture-r-points-output-2x-pixels, pil-row-scan-verifies-terminal-render]
---

# 视觉类菜单栏工具用「关掉/开着各截一张 + 同坐标像素对比」验收

## 主张

判断一个只改屏幕观感的工具（本次是隐藏刘海 TopNotch）是否真生效，唯一硬证据是**同区域、同坐标、app 开/关两次截图后的像素对比**：进程存在、`defaults` 里有配置、app 自己说已启用，都不能证明屏幕上真的变了。

## 证据（切片命令 ↔ 结果）

- 关掉再截：`$ cd /tmp && osascript -e 'quit app "TopNotch"' 2>/dev/null; sleep 2; screencapture -x -R0,0,1200,60 off.png; python3 -c "…"` → `off samples: [(10, (107, 104, 153)), (1200, (91, 93, 155)), (2390, (73, 79, 153))]`（三个采样点都是偏紫的非黑色调）。
- 重新起来再截：`$ cd /tmp && pgrep -fl TopNotch | head -3; sleep 2; screencapture -x -R0,0,1200,60 on2.png; python3 -c …` → `14595 /Applications/TopNotch.app/Contents/MacOS/TopNotch` 且 `[(4, (0, 0, 1)), (10, (1, 0, 0)), (20, (0, 0, 1)), …]`（同区域变黑）。
- 量化边界：`… col=600 / rows=[y for y in range(h) if …]` → `black rows span: 0 - 87 height_px= 88 => points: 44.0`，说明开态下顶部 44pt 整条被涂黑，不是只有刘海那一小块。
- 对照：同会话早先 `pgrep -fl TopNotch` 也能查到进程（13906），仅凭这一条无法区分「进程在跑」与「屏幕真的被改了」。

## 为什么

这类工具的生效路径是往窗口/覆盖层写像素，没有退出码、没有状态文件；而「进程存在」「配置项写着 enabled」「安装成功」全都可能在效果没落地时成立（启动失败、权限不足、被别的覆盖层盖住）。像素对比把「有差别」变成可复核的两个数：同一坐标两次采样的 RGB 是否相同。

## 边界 / 反例

- 截图受时序影响：本次两次都在 quit/open 之后 `sleep 2~3`；不等 app 起停就截，容易截到中间态而误判。
- 壁纸/浅色区域可能本来就接近黑色，采样要取多列（本次取 x=10/1200/2390）并配合行扫描，不能只凭一个像素。
- 只证明「屏幕像素变了」，不证明「效果符合预期」（比如变黑但把图标也盖住了）；审美判断仍需人看。

## 失败信号

- 只有 `pgrep` / `defaults read` 的输出，就写下「已生效」。
- on/off 两张图同一坐标采样值一模一样（说明改动没落地，或截的是同一状态）。
- 截了图但没取像素值，只比文件大小或肉眼看。

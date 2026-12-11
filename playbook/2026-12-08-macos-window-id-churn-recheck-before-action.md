---
id: macos-window-id-churn-recheck-before-action
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [macos, cgwindowlist, screencapture, gui-automation, window-id, craft]
triggers:
  - "用 CGWindowListCopyWindowInfo 取到窗口 id 后 screencapture -l 报 could not create image from window"
  - "macOS GUI 自动化里反复 activate / 打开深链 / 新建窗口，之前缓存的 window id 失效"
  - "坐标点击前要确认目标窗口还是同一个（id/bounds/frontmost 变了就别点）"
  - "一次 screencapture -l 失败，准备判定 -l 在这台机器上不可用"
  - "同一个 app 在一次任务里窗口 id 连续变化（73851→74978→75061→75133→75169）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [screencapture-l-applescript-window-id-fails]
---

# macOS 窗口 id 会随 activate/深链/新建窗口变化：截图与点击前必须重取并校验

## 主张

`CGWindowListCopyWindowInfo` 给出的窗口 id **不是会话级常量**：本次 Craft 在一次任务里先后出现
`73851 → 74978 → 75061 → 75133 → 75169`。同一个刚取到的 id，下一步 `screencapture -l` 仍可能
`could not create image from window`；坐标点击若沿用旧 id/旧 bounds，会点到别的窗口。
正确做法：**在每个截图/点击动作之前重新枚举**，校验 `(window id, bounds, frontmost app)` 三者未变，
任何一项变了就中止或重取，而不是复用缓存值。

## 为什么

窗口是 app 侧对象，`activate`、深链打开、菜单「新窗口」都会创建/替换窗口，窗口服务器随之分配新 id。
旧 id 有两种坏法：指向已销毁的窗口（截图直接失败），或矩形恰好被另一个窗口占用（点击落到错误目标）。
两种都不会抛「你用了旧 id」，只会表现成 `could not create image` 或「点了没反应/点错」。

## 证据（切片命令 ↔ 结果）

- 第一次用 CGWindowList id 截图成功：
  `Craft window 73851: { Height = 1052; Width = 1694; X = 8; Y = 52; }` →
  `screencapture -x -l 73851 …` → `Window image size: (3524, 2240) …/sidebar.png`。
- 深链打开后 id 变了，且用新 id 截图失败：
  `open 'craftdocs://openspace?spaceId=…&tab=documents'` → `Opened … Craft window 74978: { … }`；
  紧接着 `screencapture -x -o -l 74978 …` → `✗ could not create image from window`。
- 同一个 `-l` 机制在另一个新 id 上可用（所以不能把上一次失败判成「-l 不可用」）：
  `screencapture -x -o -l 75061 …` → `Craft window: (3388, 2104) …/sidebar.png`。
- 点击守卫因窗口身份不匹配连续中止（这正是期望行为）：
  `✗ Verified Craft window not clickable; stopped without clicking.`
  `✗ Verified Craft Prism window is not active: stopped.`
  `✗ Craft window changed; no click.`
- 期间窗口 id 继续增长：`Front: Craft 75133 …`；点菜单「新窗口」后
  `menu item 新窗口 … window ID: 75169 pixels: (3388, …`。

## 边界 / 反例

- 74978 为什么失败没有被隔离：它只比枚举晚一步，可能是窗口仍在动画/未上屏，也可能就是 id 失效；
  切片不足以区分。因此本条的可执行结论是「重取后重试 + 全屏兜底」，不是「深链必然产生坏 id」。
- 3 次点击中止是**守卫在正常工作**，不是 app 故障；反过来，如果去掉守卫直接点，才会产生真正的误点。
- 既有条目 `screencapture-l-applescript-window-id-fails` 说的是「AppleScript 的 `id of window` 不能直接喂 `-l`」；
  本条补的是另一半：**CGWindowList 的 id 可以用 `-l`，但它有时效性**。两条不要互相否证。
- 全屏 `screencapture -x` 是兜底，但会带入其他窗口内容，仍需按 bounds 裁剪。

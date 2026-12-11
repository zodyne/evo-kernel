---
id: craft-ax-tree-exposes-no-document-controls
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [macos, accessibility, ax, system-events, craft, gui-automation]
triggers:
  - "用 System Events 遍历 group 1 of group 1 找文档正文控件，UI elements 返回空（失败信号：只剩 ,,）"
  - "window 1 的 every UI element 只有 AXGroup / AXToolbar / AXButton 几个，没有列表、文本区"
  - "Can't get every menu of window 1 (-1728)，想从 window 里读菜单而不是菜单栏"
  - "要判断某个 macOS 文档类 app（Craft / SwiftUI 壳）能不能纯靠 AX 树脚本化操作"
  - "只能靠坐标点击 + 截图验证来驱动 GUI 时，想先确认 AX 路是否真的走不通"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a243d5-c07e-7085-8876-7d690b28ca1e
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [safari-settings-pane-is-separate-window-not-sheet, screencapture-l-applescript-window-id-fails]
---

# Craft 主窗口的 AX 树只有 Group/Toolbar/三个 Button：正文与文档列表不可脚本化

## 主张

用 System Events 操作 Craft 这种文档类 app 时，**先打印窗口的 AX 角色清单再决定怎么做**。
本例 `window 1` 的 `every UI element` 只有 `AXGroup, AXToolbar, AXButton, AXButton, AXButton`；再往下
`UI elements of group 1` 只剩 `group 1 of group 1 ...`（一个单纯 group），而
`tell group 1 of group 1 to return {UI elements, ...}` 的结果是 `,,`（空列表）。
也就是说正文、文档列表都不在 AX 树里，`set roots to {group 1, toolbar 1}` 这类「按层级取第 2 个元素」的写法会直接
`Can't get item 2 of every UI element of group 1 (-1728 族)`。

可行的操作面只有两条：**菜单栏菜单项**（`click menu item "所有文档" of menu 1 of menu bar item "文件"`）、
**坐标点击 + 截图判位**。窗口里也没有 `menu`（`Can't get every menu of window 1 ... (-1728)`）。
例外是模态文件选择器：它会暴露真正的控件（`AXSheet, AXMenuButton, AXPopUpButton, AXTextField, AXButton, 取消, 打开`，以及 `位置：` 输入框）。

## 为什么

把「AX 树读不到」误判成「权限没给 / 脚本写错」，就会不断换选择器、加 `delay`、逐层试 `group N`，
本例在这上面烧掉了几十条 `osascript`（`Can't get item 2 ...`、`,,`、`-1719 Invalid index`、
`Can't get every menu ... -1728`）。而同一会话里真正推进动作的两条路都是「菜单项」和「截图」：
`click menu item "所有文档" of menu 1 of menu bar item` 立刻产出 `所有文档` 窗口，
`screencapture -x -o -l <窗口号>` 立刻产出 `/tmp/pcf-craft-ui.*.png`。
判据很直接：**AX 清单里没有的角色，不要用 AX 去找它**。

## 证据（切片命令 ↔ 结果）

- 角色清单：`osascript ... return {name, role of every UI element, descript...}` →
  `单帧先验修订设计与验证报告, AXGroup, AXToolbar, AXButton, AXButton, AXButton`。
- 往下走一层：`... return {UI elements of group 1, UI elements of t...}` →
  `group 1 of group 1 of window 单帧先验修订设计与验证报告 of application process Craft,`（只有嵌套 group，没有叶子控件）。
- 到叶子：`... tell group 1 of group 1 return {UI elements, ...}` → `,,`（空）。
- 层级假设崩掉：`set roots to {group 1, toolbar 1} ...` →
  `✗ 268:276: execution error: System Events got an error: Can't get item 2 of every UI element of group 1 of window "单帧先验修订设...`。
- 窗口里没有菜单：`... Can't get every menu of window 1 of process "Craft". (-1728)`。
- 唯一可脚本化的控件面（文件选择 sheet）：`AXSplitGroup, AXGroup, AXMenuButton, AXMenuButton, AXPopUpButton, AXTextField, AXButton, AXButton, AXSheet, 取消, 打开`。

## 边界 / 反例

- 这是 Craft（一个 SwiftUI 式壳）的观测结果，不能直接推广到「所有 AppKit app 都不暴露 AX」；
  Safari 的设置页就是「另一个窗口而不是 sheet」的相反案例（见 related）。
- 坐标点击不是稳定解：本例多次 `Craft window moved (-2700)`、`Craft import picker moved (-2700)`，
  坐标点击在窗口移动/切页后必错，所以每次点击后都要重新 `CGWindowListCopyWindowInfo` 取窗口几何并截图确认。
- 「AX 里没有」不等于「功能不可达」：菜单栏路径和键盘快捷键仍可用，本条否定的是「从窗口内部逐层找正文控件」。

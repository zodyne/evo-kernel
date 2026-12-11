---
id: macos-gui-scripting-locked-screen-first-check
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [macos, applescript, system-events, osascript, gui-automation, 锁屏, cgsession]
triggers:
  - "osascript / System Events 连着报 -2700（Craft page change / window moved / not ready 这类自定义断言），开始怀疑脚本逻辑"
  - "screencapture -l 或 System Events 同时在报 could not create image from window（失败信号）"
  - "同一段 GUI 脚本十分钟前还能跑，现在每条都失败，机器没重启也没改代码"
  - "long-running UI 自动化中途全线失联，要判是权限、窗口状态还是屏幕被锁"
  - "set frontmost of process to true 之后取回来还是 false（失败信号）"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a243d5-c07e-7085-8876-7d690b28ca1e
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [screencapture-l-applescript-window-id-fails, safari-settings-pane-is-separate-window-not-sheet, macos-tcc-protected-dir-empty-glob]
---

# GUI 脚本成批失败先查「屏幕是否锁定 / 本进程是否前台」，别先改脚本

## 主张

当 `osascript` 驱动 System Events 的脚本突然**每一条**都失败（本例：`Craft page changed (-2700)`、`Craft folder changed (-2700)`、
`Craft window moved (-2700)`、`Craft document changed (-2700)`、`Craft not ready (-2700)`、`Craft import picker moved (-2700)`、
`Craft did not open (-2700)`，以及 `could not create image from window`），先跑一条环境探针再动脚本：

```bash
swift -e 'import AppKit; import CoreGraphics; import Foundation
print("locked", (CGSessionCopyCurrentDictionary() as? [String:Any])?["CGSSessionScreenIsLocked"] ?? false,
      "front", NSWorkspace.shared.frontmostApplication?.localizedName ?? "-")'
```

锁屏期间前台应用是 `loginwindow`，System Events 拿不到目标 app 的窗口，任何断言/点击都必然失败；此时继续调
`delay`、改断言条件、换 UI 路径都是纯返工。解锁后同一批脚本立刻恢复（本例解锁后同一条
`if not frontmost or name of window 1 is not "所有文档" ...` 直接吐出 `所有文档` + 截图路径）。

## 为什么

`-2700` 是 `-1719/-1728` 同一族的 Apple Event 层错误：脚本里自己写的中文错误串（`error "Craft page changed" number -2700`）
会让人以为是「页面变了，逻辑没跟上」，但真正的前置条件是**脚本根本没有可见的前台窗口可读**。
`activationPolicy`/`isActive` 也一样骗人：本例 `open -a Craft` 之后 `NSWorkspace` 打印
`[(false, false, true, 25318)]`（isActive=false），`set frontmost of process "Craft" to true` 之后
`{frontmost, ...}` 仍是 `false,,,`——锁屏状态下这两条路都不可能把 app 变成前台。

判据差别很清楚：锁屏时探针是 `CGSSessionScreenIsLocked 1 ... Front app: loginwindow`；
解锁后是 `Locked: false Craft front: true`，紧随其后的脚本就出 `所有文档 /tmp/pcf-craft-ui.YtjjF9.png`。

## 证据（切片命令 ↔ 结果）

- 探针：`swift -e '... CGSessionCopyCurrentDictionary() ... ["CGSSessionScreenIsLocked" ...]'` →
  `CGSSessionScreenIsLocked 1 kCGSSessionOnConsoleKey 1 kCGSessionLoginDoneKey 1 Front app: loginwindow Rex`。
- 同一时段的失败面：`osascript ...` → `✗ 287:307: execution error: Craft window moved (-2700)`、
  `✗ 235:255: ... Craft did not open (-2700)`、`✗ 1, 2, true, 所有文档 could not create image from window`。
- 解锁后复测：`... print("Locked:",info["CGSSessionScree...` → `Locked: false Craft front: true true, 所有文档, 所有文档, 8, 52, 372, 148, 1694, 1052`，
  紧接着 `osascript -e 'tell application "System Events" ... name of window 1 is not "所有文档" ...'` → `所有文档 /tmp/pcf-craft-ui.YtjjF9.png`。
- 恢复路径也不是「再 activate 一次」：真正把窗口拿回来的是 `open -a Craft` 配合 AppleScript 里的
  `tell application "Craft" to reopen`，之后才出现 `所有文档` 窗口与正常截图。

## 边界 / 反例

- 本条不主张所有 `-2700` 都等于锁屏。解锁后仍有零星 `Craft window moved (-2700)`、`-1719 Can't get window 1 of process "Craft" Invalid index`，
  那是 app 自己切页/换窗造成的真状态漂移，要靠 `CGWindowListCopyWindowInfo` 重取窗口号。
- 只看到 `frontmost false` 不能直接断言锁屏：app 可能只是没被激活（本例 `open -a Craft` 单独跑就不够）。
  两个探针要一起读：`CGSSessionScreenIsLocked` 判锁屏，`frontmostApplication` 判前台归属。
- 有显示器但会话是 SSH/无 GUI 时，现象类似而根因不同（没有 WindowServer 会话）；本条只覆盖「有 GUI 会话但屏幕被锁」。

## 来源

同会话里后续还出现 `Craft needs a document-list window (-2700)`、`Craft new window unavailable (-2700)` 等变体，
说明这些错误串是脚本作者自造的断言，不能按字面当作 app 的真实回应来诊断。

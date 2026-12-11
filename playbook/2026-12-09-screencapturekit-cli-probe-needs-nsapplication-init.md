---
id: screencapturekit-cli-probe-needs-nsapplication-init
type: lesson
status: validated
scope: global
domain: macos
tags: [screencapturekit, swift, nsapplication, cginitialization, 窗口截图, 探针]
triggers:
  - "命令行 swift 探针里调 ScreenCaptureKit / SCShareableContent，进程直接 abort（失败信号）"
  - "报 Assertion failed: (did_initialize), function CGS_REQUIRE_INIT, file CGInitialization.c, line 44，怀疑屏幕录制权限没给"
  - "CGPreflightScreenCaptureAccess() 已经是 true，但一进 capture 就崩"
  - "想用 swift - <<'SWIFT' 写一段临时窗口抓屏脚本做验证"
  - "把同样的抓屏代码从 stdin 挪到 .swift 文件跑，仍然 Stack dump"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25888-80d3-7772-8110-f07136988cb3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [menu-bar-visual-tool-verify-by-on-off-pixel-diff, screencapture-l-applescript-window-id-fails]
---

# 命令行 ScreenCaptureKit 探针先初始化 NSApplication，否则 CGS_REQUIRE_INIT 断言崩

## 主张

用 `swift -` 写一次性抓屏探针时，进 `ScreenCaptureKit` 之前必须先建 AppKit 应用对象：

```swift
import AppKit
let app = NSApplication.shared          // 关键
app.setActivationPolicy(.accessory)    // 让无窗口进程也能参与 CG 会话
```

不写这两行，进程会在 CoreGraphics 初始化阶段直接 abort（`CGS_REQUIRE_INIT`），表象像「没有屏幕录制权限 / API 不能用」，实际权限探针返回的是 `true`。

## 证据（切片命令 ↔ 结果）

- 崩溃版（只 import + 权限检查，无 NSApplication）：

  `$ swift - <<'SWIFT'` … `import AppKit` / `import ScreenCaptureKit` / `if !CGPreflightScreenCaptureAccess() { print("No existing Screen Recording authorization"); e…`
  → `✗ Assertion failed: (did_initialize), function CGS_REQUIRE_INIT, file CGInitialization.c, line 44. Stack dump without symb`

  注意它**没有**打印那句 "No existing Screen Recording authorization" —— 说明 `CGPreflightScreenCaptureAccess()` 已为真，崩的不是权限。
- 同一段代码存成文件再跑，照样崩：`$ swift /tmp/notch-opaque.2k6DE5/SnapshotProbe.swift` → `✗ Stack dump: 0. Program arguments: /Applications/Xcode.app/…/swift`。所以变量不是 stdin/heredoc 这种喂代码方式。
- 加上初始化后同一件事就成：

  `$ swift - <<'SWIFT'` … `let app = NSApplication.shared` / `app.setActivationPolicy(.accessory)` / `print("ready", NSScreen.scr…`
  → `ready 1 true about to capture 78976 success 3420 86 true Optional(0.0) about to capture 15 success 316 86 true Optional(…`

  （`ready 1 true` = 屏数 1、权限 true；随后按窗口 id 抓到了 3420×86 的图。）

## 为什么

`CGS_REQUIRE_INIT` 是 WindowServer 连接未建立时的守卫：ScreenCaptureKit 的目录/流对象要挂在一个已注册的 NSApplication 上。纯脚本进程没有 GUI 生命周期，CG 连接没初始化，断言直接 abort —— 而且 abort 发生在权限判断之后，所以「权限 true」和「立刻崩」可以同时成立，很容易把排查方向带偏到 TCC。

## 边界 / 反例

- 本机只在 macOS 15.7.8（arm64, Xcode toolchain）验证；没做「只 `NSApplication.shared` 不设 activationPolicy」的对照，两行是一起加的。
- 反过来也不成立：加了 NSApplication 不等于抓得到图，锁屏/显示器休眠时照样失败（见相关条目）。这条只解释「一进 CG 就 assert 崩」。
- 若进程确实是 .app bundle 里跑的（`@main` / NSApplicationMain），这一步天然已完成，不需要补。

## 失败信号

- `Assertion failed: (did_initialize), function CGS_REQUIRE_INIT, file CGInitialization.c, line 44`。
- 权限探针 true、但任何 `SCShareableContent` / `CGWindowListCreateImage` 调用都不返回结果而是 Stack dump。
- 换个喂代码的方式（stdin → 文件）崩溃不变，说明要动的不是脚本装载方式。

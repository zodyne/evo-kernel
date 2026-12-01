---
id: safari-settings-pane-is-separate-window-not-sheet
type: lesson
status: candidate
scope: global
domain: macos-tooling
tags: [macos, safari, applescript, system-events, ui-automation]
triggers:
  - "用 System Events 操作 Safari 设置页，点完分栏按钮后还在 `sheet 1 of window 1` 里找控件（失败信号：找不到）"
  - "脚本点了 Safari 设置工具栏的 Advanced/Privacy 等按钮后，找不到设置控件在哪"
  - "想脚本化打开 Safari 的 Allow JavaScript from Apple Events 开关"
  - "AppleScript 点 Safari 设置按钮报 execution error，但界面上设置页确实开了"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:170882de-b80f-4812-9e61-ad720e998ac7
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
related: [macos-tcc-protected-dir-empty-glob]
---

# Safari 设置的分栏是独立 window（名叫 Advanced），不是 sheet

**主张**
在 System Events 里点 Safari 设置工具栏的分栏按钮（如 `Advanced`），打开的是一个新的顶层 window（窗口名就是 `Advanced`），不是当前窗口的 sheet：`get name of every window` 会多出 `Advanced`，并且能直接对 `window "Advanced"` 枚举控件。脚本要按窗口名取窗口，不要等 sheet。

**为什么**
Safari 26 的设置界面把每个分栏做成了独立窗口，`click button "Advanced" of toolbar 1 of window "Websites"` 本身还会报 `execution error`，但窗口已经开出来了——只看 AppleScript 的返回值会以为失败并重试。判断是否成功要看窗口列表，而不是看 click 的返回。

**证据（切片命令 ↔ 结果）**
- `click button "Advanced" of toolbar 1 of window "Websites"` → `✗ Exit code 1 button Advanced of toolbar 1 of window Websites of application process Safari 70:87: execution error: System`（命令报错）。
- 紧接着 `get name of every window` → `Advanced, xiaoce xu / UCM221 · GitLab`（设置分栏已作为独立窗口存在）。
- 在 `window "Advanced"` 里枚举控件 → `checkboxes:  values:  buttons: missing valuemissing valuemissing value`（能进到该窗口，但控件没有可读名字，仍需按位置/类型摸索）。

**边界 / 反例**
- 这是 Safari 26 / macOS 当前版本的行为，旧版本可能仍是 sheet；换版本要先 `get name of every window` 确认。
- 本切片没有对设置分栏单独枚举过 `sheet`（出现的空 `SHEET elements:` 是导出 PDF 那次的窗口，不是设置页），「不是 sheet」只由「它作为顶层 window 出现」推出。
- 本次只做到「进入 Advanced 窗口并枚举控件」，没有成功勾选目标 checkbox；控件无 name 时按 index 点击仍是脆的。
- 报错文本被切片截断（`execution error: System...`），未拿到完整错误码，不能断言 click 一定无效——事实上窗口开了。

**失败信号（未来命中即该想起本条）**
- 点完设置按钮，`sheet 1 of window 1` 一直是空的。
- AppleScript 返回 execution error，但屏幕上设置页已经切过去。
- 脚本反复 `click button ... of toolbar`，窗口越开越多。

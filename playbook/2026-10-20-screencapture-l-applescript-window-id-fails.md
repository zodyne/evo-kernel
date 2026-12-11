---
id: screencapture-l-applescript-window-id-fails
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [macos, screencapture, applescript, screenshot, window-capture]
triggers:
  - "用 screencapture -l <id> 截指定窗口，报 could not create image from window 且没生成文件（失败信号）"
  - "AppleScript 拿到浏览器/应用窗口 id，准备喂给 screencapture -l"
  - "要在 macOS 上截单个窗口而不是整屏做文档配图"
  - "screencapture -x 全屏能出图，但加 -l 指定窗口就失败"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:170882de-b80f-4812-9e61-ad720e998ac7
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [macos-screenshot-narrow-nbsp-filename, macos-tcc-protected-dir-empty-glob, node-playwright-global-node-path]
---

# `screencapture -l <AppleScript 窗口 id>` 截不到窗口：同机全屏 `-x` 可用，窗口级改用裁剪或 Playwright

**主张**
在 macOS 上把 AppleScript 取到的窗口 id 直接传给 `screencapture -l`，会以 `could not create image from window` 失败且不落任何文件；同一台机器上去掉 `-l` 的 `screencapture -x` 能正常出整屏 PNG。需要窗口级配图时，走「全屏截图 + PIL 按 bounds 裁剪」或「Playwright 直接截页面/元素」，不要把 AppleScript 的窗口 id 当成 `screencapture -l` 的参数。

**为什么**
`-l` 要的是窗口服务器侧的窗口编号，AppleScript 返回的 `id of window` 不一定与之对应（也可能是已失效的旧 id）；报错发生在取图阶段，`sips`/`ls` 随后只会报文件不存在，容易误判成「截图权限全没了」。全屏 `-x` 同时成功，说明基础屏幕录制权限是有的，问题只在窗口级取图这一路。

**证据（切片命令 ↔ 结果）**
- `screencapture -x -o -l 27326 /tmp/safari_window.png; sips -g pixelWidth -g pixelHeight /tmp/safari_window.png 2>/dev/null; ls -l /tmp/safari_window.png` → `✗ Exit code 1 could not create image from window ls: /tmp/safari_window.png: No such file or directory`（截图未生成）。
- 同机改为全屏：`caffeinate -u -t 30 ...; screencapture -x /tmp/gitlab_wake.png; sips -g pixelWidth -g pixelHeight ...` → `/private/tmp/gitlab_wake.png pixelWidth: 1920 pixelHeight: 1080 -rw-r--r--@ 1 zodyne wheel 51666`。
- 之后的文档配图改走 Playwright：`playwright screenshot --browser chromium --full-page --wait-for-timeout 3000 --viewport-size "1440,900" ...` → `Navigating to http://<lan-ip>:55211/... Capturing scr...`。

**边界 / 反例**
- `-l 27326` 里这个 id 的取值命令（前一条 `osascript ... get {id, bounds, visible} of window 1`）输出被 `<persisted-output>` 截断，切片里看不到完整返回值；「id 来自 AppleScript」是按上下文判断，不是逐字证据。
- 本次没有区分失败原因是「id 语义不匹配」还是「窗口捕获权限单独被拒」；全屏成功只能证明基础屏幕录制权限在。
- 全屏图包含桌面其他内容，做配图必须再按窗口 bounds 裁剪（后续会话确实用 PIL crop 取页面区域）；窗口被遮挡时全屏也拿不到完整内容。
- 若从 CGWindowList 一类接口取到真正的窗口编号，`-l` 可能可用；本条只否定「AppleScript 窗口 id 直接用」。

**失败信号（未来命中即该想起本条）**
- `could not create image from window` 且目标 png 不存在。
- 同一命令去掉 `-l` 立刻成功。
- 脚本里出现 `id of window` 的返回值被拼进 `screencapture -l`。

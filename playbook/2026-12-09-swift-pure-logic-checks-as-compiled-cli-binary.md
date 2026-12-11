---
id: swift-pure-logic-checks-as-compiled-cli-binary
type: lesson
status: validated
scope: global
domain: macos
tags: [swift, swiftc, 测试策略, 无 GUI 回归, 几何, 图层合成]
triggers:
  - "改 macOS Swift 工具的核心判定逻辑，想不开窗口、不点 UI 就回归"
  - "验收只靠截图对比，锁屏/无显示器时整批检查全红（失败信号）"
  - "要把几何/取色/图层合成这类纯计算逻辑从 NSView 里拆出来测"
  - "swift 项目没有 XCTest 目标，不想为几个断言起整套 Xcode 测试"
  - "改一个常量后不知道有没有破坏壁纸选择或遮罩几何，只能肉眼看屏幕"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25888-80d3-7772-8110-f07136988cb3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [menu-bar-visual-tool-verify-by-on-off-pixel-diff]
---

# 纯逻辑抽成源文件 + `swiftc` 编成 CLI 测试二进制，跑「N checks passed」

## 主张

把不依赖窗口的判定逻辑（壁纸 provider 选择、刘海遮罩几何、图层合成取色）放进独立 `.swift` 源文件，再和 `Tests/main.swift` 一起

```bash
swiftc Sources/<Pure>.swift Tests/main.swift -o "$tmp/<checks>" && "$tmp/<checks>"
```

编成一次性 CLI 二进制跑断言，输出形如 `6 wallpaper source checks passed`。这样每改一处几何/判定都能在秒级拿到可否，且完全不看屏幕——锁屏、合盖、没显示器都照样跑。

## 证据（切片命令 ↔ 结果）

- 最小版：`$ set -e / cd …/NotchBlack / bin_dir=$(mktemp -d) / … swiftc Sources/WallpaperSource.swift Tests/main.swift -o "$b…"` → `6 wallpaper source checks passed`。
- 加一组几何检查后同一入口继续扩：`swiftc Sources/WallpaperSource.swift Sources/DynamicNotchMask.swift …` → `6 wallpaper source checks passed 9 dynamic mask checks passed`，改完再跑变 `10 dynamic mask checks passed`（同一套断言在迭代中被加了一条并转绿）。
- 再加图层合成：`swiftc -O Sources/WallpaperSource.swift Sources/NativeMenuBar.swift …` → `6 wallpaper source checks passed 7 dynamic mask geometry checks passed 5 native layer composition checks passed`。
- 对照：同一时段依赖实时抓屏的检查是 `✗ inside full-width overlay absent`、`✗ permission true catalog ms 2329`——屏幕一锁，带 GUI 的判据就不可用，而上面这 18 条检查仍是绿的。

## 为什么

`swiftc` 把「源文件 + 一个 main」直接编成可执行文件，不需要 Xcode 工程、不需要 XCTest、不需要 app bundle，进程也不碰 WindowServer。判据是进程退出码 + 打印的 pass 计数，能进任何 build 前脚本；而 GUI 级检查要屏幕、要权限、要时序，锁屏即全员误报。把逻辑从视图里抽出来是前提——抽不出来就只能继续靠截图。

## 边界 / 反例

- 只覆盖纯函数层：真正「屏幕上有没有变黑」仍需像素对比（见 `menu-bar-visual-tool-verify-by-on-off-pixel-diff`），CLI 检查绿不等于效果对。
- `checks passed` 是自造计数，不是 golden 比对；断言写错也会绿。本会话用「加一条检查计数从 9 变 10」间接证明计数确实跟着断言走。
- 源文件必须无 AppKit 窗口依赖；把 `NSView` / `NSApplication` 拖进来会让二进制在无 GUI 会话里崩或阻塞。

## 失败信号

- 改完逻辑只能 `./build.sh` + 手动开 app 看效果。
- 验收脚本里一出现 `screencapture` / `NSApplication.shared` 就不可在锁屏/CI 上跑。
- 测试通过数不随新增断言变化（说明计数是写死的或断言没执行）。

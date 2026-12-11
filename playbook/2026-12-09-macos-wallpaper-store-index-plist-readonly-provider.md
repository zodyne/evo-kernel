---
id: macos-wallpaper-store-index-plist-readonly-provider
type: lesson
status: validated
scope: global
domain: macos
tags: [wallpaper, plist, plistlib, 动态壁纸, 只读探测, macos]
triggers:
  - "要判定 macOS 当前壁纸是静态图还是动态航拍（aerial），不想靠截图"
  - "写壁纸/菜单栏类工具，需要知道当前 wallpaper provider 才能决定走哪条渲染路径"
  - "安装脚本改完 UI 效果，要证明没有顺手把用户的壁纸换掉（失败信号：store 的 mtime 变了）"
  - "想用 defaults read 读壁纸设置，结果读不到或读到的是缓存"
  - "多 Space 下壁纸不一样，不知道 Index.plist 里该看哪一节"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25888-80d3-7772-8110-f07136988cb3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [defaults-export-nskeyedarchiver-read-via-plistlib]
---

# 判当前壁纸类型读 wallpaper Store 的 Index.plist，且只读

## 主张

macOS 的当前壁纸 provider 落在

`~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`

的 `SystemDefault > Desktop > Content` 数组里。本机读到 `['com.apple.wallpaper.choice.aerials']`，即动态航拍壁纸；同一个文件里还有 `Spaces/…` 一节存按 Space 的覆盖值。判定「是不是动态壁纸」用 plistlib/plutil 读这一节即可，不需要截屏；读的时候只读不写，并把「store 未被改动」作为安装/切换模式的验收断言。

## 证据（切片命令 ↔ 结果）

- 先确认文件存在与结构：
  `$ store="$HOME/Library/Application Support/com.apple.wallpaper/Store/Index.plist"; if [[ -r "$store" ]]; then stat -f '%Sm %N' "$store"; plutil -p "$sto…`
  → `Dec  9 10:07:53 2026 /Users/zodyne/Library/Application Support/com.apple.wallpaper/Store/Index.plist`，`plutil -p` 打出 `3:    "Idle" => { 5…`。
- 再用 plistlib 取 provider：
  `$ python3 - <<'PY'` … `p=Path.home()/'Library/Application Support/com.apple.wallpaper/Store/Index.plist'` …
  → `Store modified 1796783376.8072557 SystemDefault/Desktop/Content ['com.apple.wallpaper.choice.aerials'] Spaces//Default/D…`
- 应用侧读同一字段，结果一致：`$ … ./build.sh … Wallpaper provider: com.apple.wallpaper.choice.aerials`。
- 安装脚本把「store 未变」写成断言并通过：`$ … app=/Applications/NotchBlack.app … store="$HOME/Library/Application Support/com.apple.wallpaper/Store/Index.plist" …`
  → `52759 NotchBlack dynamic-notch Native bar: 1710.0 × 43.0 pt; aligned notch mask: 209.0 × 38.0 pt Wallpaper store unchang…`

## 为什么

壁纸是 WindowServer 的状态，`defaults read` 那一层读不到 provider；截图又受锁屏、动画中间态、多显示器影响（同会话里实时抓屏在锁屏时直接失效）。Index.plist 是落盘真相，一次读取拿到 provider 字符串，能直接把「动态壁纸 / 静态图」分支定下来。反过来，这个文件是**用户资产**：程序若为了「让菜单栏变黑」去改壁纸 store，等于偷偷换用户壁纸，所以前后比对是必要的护栏。

## 边界 / 反例

- 本次是单 Space（`Spaces//Default/Desktop/…` 为空 key）；多 Space / 多显示器时每节 provider 可能不同，不能只看 `SystemDefault` 就下结论。
- provider 字符串只说明「选的是哪类壁纸」，不证明屏幕上真的显示它（航拍会随空闲切换画面）。
- 文件 mtime 会因系统自身切换壁纸而变化，断言要比对内容/关键字段，不能只比 mtime。
- 只验证了 macOS 15.7.8；更老版本路径可能不同（老版本在 `~/Library/Preferences/com.apple.desktop.plist`）。

## 失败信号

- 用 `defaults read` / 截图猜壁纸类型，得到和 Index.plist 不一致的答案。
- 安装或切模式之后 store 的 provider 字段或 `Spaces` 节被改写（用户在没同意的情况下被换了壁纸）。
- 只读 `SystemDefault` 就断言「所有屏幕都是动态壁纸」。

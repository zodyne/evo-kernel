---
id: locked-or-asleep-display-voids-live-capture-verdicts
type: lesson
status: validated
scope: global
domain: macos
tags: [锁屏, 抓屏验收, screencapturekit, 假阴性, 离线验证, 显示器休眠]
triggers:
  - "菜单栏/覆盖层改完自测报『覆盖层不存在』『空白处不是黑的』，准备回去改实现"
  - "ScreenCaptureKit 目录查询失败退出，但 CGPreflightScreenCaptureAccess() 是 true"
  - "要在无人值守/远程会话里验收一个只改屏幕像素的效果"
  - "同一段抓屏检查十分钟前能过，现在连续给出空结果（失败信号）"
  - "显示器休眠/合盖状态下跑截图类断言，结果和肉眼/离线数据对不上"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25888-80d3-7772-8110-f07136988cb3
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [macos-gui-scripting-locked-screen-first-check, menu-bar-visual-tool-verify-by-on-off-pixel-diff]
---

# 锁屏或显示器休眠时，实时抓屏的像素判据一律作废

## 主张

在锁屏 / 显示器休眠的 Mac 上，「抓一张图 → 取像素 → 判定效果有没有生效」这条链会给出**假的否定结论**：命令退出 0、图也生成了，但图里没有被测的覆盖层。凡是这类验收，跑之前先打印会话状态，跑完把状态一起记进证据：

```swift
let s = CGSessionCopyCurrentDictionary() as? [String: Any]
print("locked:", s?["CGSSessionScreenIsLocked"] ?? "?",
      "asleep:", CGDisplayIsAsleep(CGMainDisplayID()))
```

`locked=1` 或 `asleep=1` 时，只信离线/纯逻辑检查，把「屏幕上真的变了吗」留到解锁后。

## 证据（切片命令 ↔ 结果）

- 抓屏侧失败（权限探针是 true）：
  `$ swift - <<'SWIFT'` … `let app = NSApplication.shared` / `app.setActivationPolicy(.accessory)` / `let screen = NSScreen.scree…`
  → `✗ permission true catalog ms 2329`（exit 1）。
- 紧接着的状态探针：
  `$ swift - <<'SWIFT'` … `let session = CGSessionCopyCurrentDictionary() as? [String: Any] ?? [:]` / `for key in ["CGSSess…`
  → `CGSSessionScreenIsLocked Optional(1) kCGSessionOnConsoleKey nil kCGSessionLoginDoneKey Optional(1) Display 1 asleep 1 ac…`
- 同一时段的像素判据连续给出「没有覆盖层」：`✗ inside: gap RGB=0.6867899894714355,0.6342890858650208,0.7509450912475586; bright samples left=28203, right=0`、`✗ inside full-width overlay absent`。
- 改走不依赖实时抓屏的离线路径后立刻有结论：`swiftc -O Sources/NativeMenuBar.swift "$probe/offline/main.swift" …` → `Real Aerial menu layers: center 0.0,0.0,0.0, alpha 1.0; bright menu samples 1354, bright status samples 1158`。
- 解锁后同一探针变 `locked: 0 display active: 1`。
- 会话收尾也承认没法当场验证显示效果：末条 assistant「…Mac 现在处于锁屏休眠，我会先安装；解锁并授权后，新模式才能实际显示。」

## 为什么

锁屏时 WindowServer 不把 overlay/普通窗口合成进可捕获的帧（休眠更进一步，显示器根本没有有效帧缓冲）。`screencapture` 与 `ScreenCaptureKit` 仍能返回「成功 + 一张图」，于是判据从「实现错了」和「取样环境错了」两件事里只能看见前者，这条岔路会让人反复改已经正确的图层代码。把 `CGSSessionScreenIsLocked` / `CGDisplayIsAsleep` 与像素结论绑在一起记录，才能事后区分真假阴性。

## 边界 / 反例

- 与 `macos-gui-scripting-locked-screen-first-check` 不是同一条：那条是 AX/AppleScript **显式报错**（-2700 / could not create image）；本条是抓屏**成功但内容无意义**，失败方向相反（假阴性 vs 报错）。
- 本会话没有做「解锁前后跑同一条像素检查」的受控 A/B，因此只能主张「锁屏期间的这类判据不可采信」，不能断言每次空结果都由锁屏引起。
- 有外接屏且只在主屏休眠时情况更复杂，需按 `CGMainDisplayID()` 与各屏 `NSScreen` 分别看。
- 离线路径（读真实壁纸图层再合成）不依赖屏幕状态，是锁屏期间唯一可用的替代判据。

## 失败信号

- 抓屏命令 exit 0、图有尺寸，但取样区域全是背景色/透明，和代码改动无关地反复出现。
- `permission true` 与 capture 失败同时出现（说明不是 TCC）。
- 已经有 `locked: 1` / `asleep: 1` 的记录，还在拿同一时段的像素结果下「实现没生效」的结论。

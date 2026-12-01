---
id: macos-font-visibility-without-pyobjc
type: lesson
status: validated
scope: global
domain: macos
tags: [macos, font, osascript, jxa, appkit]
triggers:
  - "字体文件明明在磁盘上，GUI app 却认不到/下拉框里没有（失败信号）"
  - "想确认某个字体家族对某个 mac app 是否可见，但没装 pyobjc"
  - "python3 里 import objc / CoreText 报 ModuleNotFoundError"
  - "要判断装的字体到底注册成了什么家族名"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309b-07cd-760a-a354-1b6219b363ae
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [matplotlib-cjk-verify-font-before-plot]
---

macOS 上判断某字体是否被 GUI 进程"看见"（而不只是文件存在），没装 pyobjc 时用 `osascript -l JavaScript` 走 ObjC 桥查 `NSFontManager.sharedFontManager.availableFontFamilies`，不要用 `ls 字体目录` 代替。

为什么：本机 pyobjc 缺席（`python3 -c "import objc, CoreText, Quartz"` → `ModuleNotFoundError: No module named 'objc'`），但系统自带 JXA 的 AppKit 桥可用：一条 `ObjC.import("AppKit")` 脚本即可列出进程可见家族，实测返回 `{"familyVisible":true,"members":["Sarasa-Mono-SC-Regular | Regular", ...]}`，直接证明 Sarasa Mono SC 已注册且对 app 可见。

边界：`availableFontFamilies` 只回答"家族名可见"，不保证 app 真的在用（还要写对配置键并回读，参见 rex-terminal-prefs-in-defaults-workspace-keys）；`atsutil fonts -list` 更轻、能列系统注册家族（实测含 `Sarasa Mono SC` / `Sarasa Mono SC S84` / `Sarasa Mono SC S88`），但不区分进程可见性，也不给 face 与字重的对应关系。家族名大小写/连字符与配置文件里要写的字符串不必相同，以这里返回的家族名为准。

证据：`osascript -l JavaScript -e 'ObjC.import("AppKit"); ... availableFontFamilies ...'` 输出 `{"familyVisible":true,"members":[...]}`；对照 `atsutil fonts -list | rg -i "sarasa mono"` 列出 8 个 Sarasa Mono 家族。

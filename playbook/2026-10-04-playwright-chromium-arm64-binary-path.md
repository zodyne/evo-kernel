---
id: playwright-chromium-arm64-binary-path
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [playwright, chromium, apple-silicon, arm64, headless, 截图, 路径]
triggers:
  - "要用 Playwright 缓存里的 Chromium 做 headless 截图/出图，脚本里硬拼 chrome-mac/Chromium.app 路径"
  - "ls 的路径 glob 返回空、命令 exit 1，但 ~/Library/Caches/ms-playwright 下明明有 chromium-* 目录（失败信号）"
  - "在 Apple Silicon 上要找 Chromium 可执行文件的确切位置"
  - "机器上装过多个 Playwright 版本，需要在 chromium-<build> 之间挑一个可用/最新的"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0f181-5636-72c4-96c3-65b9feb865c1
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [qlmanage-epub-thumbnail-hangs, epub-mathml-render-probe-via-headless-chrome]
---

# Apple Silicon 上 Playwright 的 Chromium 在 chrome-mac-arm64/「Google Chrome for Testing.app」下，不是 chrome-mac/Chromium.app

## 主张

在 arm64 Mac 上想拿 Playwright 缓存的 Chromium 出图，拼路径时必须用：

```
~/Library/Caches/ms-playwright/chromium-<build>/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing
```

按 Intel 时代的 `chromium-*/chrome-mac/Chromium.app/Contents/MacOS/Chromium` 去 glob 会得到**空变量**，脚本还会带着空路径继续往下跑。路径猜不中时别猜，直接 `find ~/Library/Caches/ms-playwright -maxdepth 3 ...` 把真实 `.app` 找出来。

## 为什么

Playwright 换了发行包（`chrome-mac-arm64` 目录 + `Google Chrome for Testing` 这个 app 名），旧写法只会静默返回空串。危险点是失败是「无声」的：`CHR=$(ls -d ...)` 赋值成功但为空，后面 `"$CHR" --version` 才炸，报错信息完全不提路径。

## 证据（切片命令 ↔ 结果）

- 旧路径 glob 失败：`CHR=$(ls -d ~/Library/Caches/ms-playwright/chromium-*/chrome-mac/Chromium.app/Contents/MacOS/Chromium 2>/dev/null | tail -1); echo "CHR=$CHR"` → `CHR= HEADLESS=` 且 `✗ Command exited with code 1`（变量为空，后续命令随之失败）。
- find 出真实路径：`find ~/Library/Caches/ms-playwright -maxdepth 3 -name "*.app" ...` → `/Users/zodyne/Library/Caches/ms-playwright/chromium-1228/chrome-mac-arm64/Google Chrome for Testing.app`。
- 缓存里并存多个构建：目录列表中同时可见 `chromium-1223 / chromium-1228 / chromium-1234`（以及 `chromium_headless_shell-1223/1228/1234`），所以取用时需要显式挑一个构建号。
- 换用新路径后成功：`CHR=".../chromium-1234/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"` → 输出 `Google Chrome for Testing 151.0.7922.34`，并写出 `406744 bytes written to file /tmp/shots/cover.png`；随后同一二进制批量截出 `t05_top.png / t05_alpha.png / t01_tbl.png / t01_nav.png`。

## 边界

- 路径样式只在本机这台 arm64 Mac + 上述 Playwright 缓存（chromium-1223/1228/1234）上验证过；`chromium_headless_shell-*` 是另一套二进制，本次未验证它能否顶替。
- 挑 build 号的方式（本次选了最大的 1234）在切片里就是「取最新」这一个口径，没有做可用性对比测试。

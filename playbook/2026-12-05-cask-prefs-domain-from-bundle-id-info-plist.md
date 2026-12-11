---
id: cask-prefs-domain-from-bundle-id-info-plist
type: lesson
status: validated
scope: global
domain: macos
tags: [defaults, cask, CFBundleIdentifier, plist, 偏好设置]
triggers:
  - "defaults read <app 名字猜出来的 domain> 报 domain does not exist，想读某个 cask 应用的偏好"
  - "要确认某个 GUI app 有没有把设置落盘 / 有没有注册开机自启"
  - "从 /Applications/<App>.app 反查它的 preferences domain 是什么"
  - "凭 app 名字猜 defaults domain（com.<app>.app 之类）结果读不到（失败信号）"
  - "brew 装的 app 找不到配置文件，不知道设置存在哪"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23abb-9407-77dd-b0e7-e42a06711173
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [rex-terminal-prefs-in-defaults-workspace-keys]
---

# 读 cask 应用的偏好：domain 取 Info.plist 的 CFBundleIdentifier，别猜 app 名

## 主张

`defaults` 的 domain 是 bundle identifier，和 app 名/厂商名可以毫无关系：TopNotch 的 domain 是 `pl.maketheweb.TopNotch`（波兰注册域名 + 作者网名），不是 `com.topnotch.*`。所以正确顺序是先 `defaults read /Applications/<App>.app/Contents/Info.plist CFBundleIdentifier` 拿到 id，再用它去 `defaults read <id>`。

## 证据（切片命令 ↔ 结果）

- `$ ls -ld /Applications/TopNotch.app; defaults read /Applications/TopNotch.app/Contents/Info.plist CFBundleIdentifier 2>/dev/null; /usr/bin/codesign -dv …` → `drwxr-xr-x@ 3 zodyne admin 96 Jun 26 2023 /Applications/TopNotch.app` + `pl.maketheweb.TopNotch` + `Identifier=pl.maketheweb.…`。
- `$ defaults read pl.maketheweb.TopNotch 2>/dev/null | head -30 || echo "(no prefs yet)"` → `{ "LaunchAtLogin__hasMigrated" = 1; SULastCheckTime = "2026-12-03 07:25:16 +0000"; SUUpdateGroupIdentifier = …`（用上一步拿到的 id 直接读到了字典）。

## 为什么

`defaults` 既不接受 app 路径也不做名字模糊匹配：domain 串错一个字符就是「domain does not exist」，而这个报错和「这个 app 真的没写过配置」长得一模一样，很容易得出「没配置 / 没开自启」的错误结论。bundle id 是唯一权威来源，且 `Info.plist` 与 `codesign -dv` 的 `Identifier=` 两处可互校。

## 边界 / 反例

- 这条只验证了非沙盒的 cask app；沙盒应用的偏好落在自己的 container 里，`defaults read <bundle-id>` 可能为空——空输出不等于「没配置」，别据此下结论。
- 有些 app 的设置在 `~/Library/Application Support/<App>/` 或自定义 JSON/plist 文件里，不在 defaults 域中。
- 本次没有对比「猜错 domain」的报错原文（切片里没有成功与失败的成对输出），只有「先用 Info.plist 取 id 再读成功」这一条正例。

## 失败信号

- `defaults read com.<app>.app` 返回 `The domain/default pair of (…) does not exist`，随后准备写「该 app 未配置」。
- 拿 app 名、厂商名、网站域名拼 domain，拼出来的字符串与 `Info.plist` 里的 `CFBundleIdentifier` 不一致。

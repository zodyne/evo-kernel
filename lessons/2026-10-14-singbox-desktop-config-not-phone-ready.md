---
id: singbox-desktop-config-not-phone-ready
type: lesson
status: candidate
scope: global
domain: network
tags: [sing-box, config-migration, phone, app-import, macos, launchd]
triggers:
  - "想把桌面上跑着的 sing-box 配置直接拷到手机 sing-box App 里用"
  - "用户问『怎么把当前 sing-box 配置配到手机上』"
  - "准备把 ~/.sing-box/config.json 原样发给手机端或贴进手机 App 导入（失败信号：未经按端改写）"
  - "手机导入 sing-box 配置后不生效/连不上，且配置是从桌面原样拷来的（失败信号）"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:aad5192b-d99d-459d-a7ac-db6afa49a18d
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [pi-ts-net-gateway-http-proxy-sing-box, privoxy-share-mac-vpn-to-lan, singbox-config-doc-validate-with-real-check]
---

# 桌面版 sing-box 配置不能原样拷到手机 App：需按手机端改写后再导入

**一句话主张**：给手机配 sing-box 时，不能把桌面（macOS）上正在用的配置原样拷过去；本次会话在检查本机配置后给出的结论是「不能把当前配置原样拷到手机上用，要改三处。改完导入手机上的 sing-box App 就行。」

**背景（切片可见）**：
- 用户诉求（首条 user）：「我想给我的手机配置当前的sing-box配置，需要怎样做」。
- 末条 assistant 结论：不能原样拷贝、需改三处后导入手机 App；随后给出当前配置摘要——配置文件 `~/.sing-box/config.json`，由 launchd 常驻运行（`com.zodyne.sing-box`，sing-box 1.13.19），入站为 `mixed`，监听本机回环端口。

**证据（切片命令 ↔ 结果）**：
- `which sing-box; sing-box version …; ps aux | grep …` → `/Users/zodyne/.local/bin/sing-box`，`sing-box version 1.13.19`，`go1.26.5 darwin/arm64`。
- `launchctl list | grep -i -E 'sing|box'` → `com.zodyne.sing-box` 已注册（连接 status 0）。
- 读配置的 python 片段打开 `/Users/zodyne/.sing-box/config.json`（读回时对 password/uuid 字段打码）；`cat ~/Library/LaunchAgents/com.zodyne.sing-box.plist | sed …` 确认 plist 存在且为 XML。

**边界 / 未决**：evo slice 把末条 assistant 截断到 200 字，本次「要改三处」的三处具体内容未进入切片；本条只固化「不可原样拷贝、需按手机端改写后经 App 导入」这一经会话确认的结论，具体改法需回读原会话（source）确认，不要据本条外推细节。

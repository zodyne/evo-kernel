---
id: macos-app-inventory-must-include-system-applications
type: lesson
status: candidate
scope: global
domain: macos
tags: [macos, applications, system-apps, textedit, inventory, false-negative]
triggers:
  - "被问『本机装了哪些 app / 有没有某类工具』，准备只跑 ls /Applications 就下结论"
  - "用户断言『本机没装 XX 软件』，要据此推荐替代方案或改写做法（失败信号：未核对系统自带 app 就接受该前提）"
  - "在 macOS 上盘点可用的文本编辑器 / 查看器，ls /Applications 里没看到候选"
  - "报告里要写『未安装 CotEditor / VS Code / Sublime …』这类否定清单，需要一个覆盖完整 app 目录的枚举证据"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:98aa16ed-44af-40df-80ad-28970a64e2f1
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [macos-matlab-app-bundle-not-in-path, macos-soffice-not-on-path-use-app-bundle]
---

**主张**：在 macOS 上盘点"已装了什么 app"时，只列 `/Applications`（哪怕再加 `~/Applications`）不足以支撑"没装"的结论——系统自带应用在 `/System/Applications` 下，本会话的 TextEdit 就在 `/System/Applications/TextEdit.app`；漏掉这个目录会把"其实有"判成"没装"。

**为什么**：本会话用户的前提是"当前系统没有安装默认文本查看软件"，据此要求推荐第三方文本查看 app。实际排查后 assistant 的结论是：**TextEdit 其实还在** `/System/Applications/TextEdit.app`（可能只是没设默认程序或不在 Dock 里）；已装的相关工具有 Hex Fiend、Xcode、LibreOffice、Ghostty；未装的是 CotEditor / BBEdit / VS Code / Sublime / TextMate。也就是说，"没装默认文本查看器"这个出发点本身是错的——错因是检索面只覆盖了用户级/第三方 app 目录。

**怎么做**：
1. 盘点 app 时把三个目录一起列，缺一不可：`/Applications`、`/System/Applications`、`~/Applications`。
2. 输出要保证**完整**：本会话的列表带了 `head -80`，切片里止于 `... Keynote.app Libre`，属于被截断的片段（且没有看到 `=== ~/Applications ===` 之后的输出）。**截断的列表不能当作"某 app 不存在"的证据**，做否定结论前先确认列表跑完。
3. 先确认有没有系统自带候选，再谈"未安装 / 需要另装"；否定清单（"未装 CotEditor / VS Code …"）要在完整枚举之后才写。

**证据（切片原文）**：
- 首条 user：「搜索mac下比较好的文本查看app 给我推荐几款，当前系统没有安装默认文本查看软件」
- 执行命令：`echo "=== /Applications ==="; ls -1 /Applications 2>/dev/null | head -80; echo; echo "=== ~/Applications ==="; ls -1 ~/Applications 2>/dev/null | head`
- 结果（节选）：`=== /Applications === Battery.app Claude.app Docker.app draw.io.app Ghostty.app Hex Fiend.app IINA.app Keynote.app Libre`
- 末条 assistant：「**TextEdit 其实还在**：`/System/Applications/TextEdit.app`（可能只是没设默认程序或不在 Dock 里）」+ 已装/未装清单。

**边界（诚实标注）**：本切片只保留了 1 条命令↔结果，且列表被 `head -80` 截断；`/System/Applications/TextEdit.app` 的存在只是当轮 assistant 的结论文字，**切片内没有对应的命令输出复查**——所以 `verified_by` 标 human 而非 command。人工复核时先跑一次 `ls -d /System/Applications/TextEdit.app /System/Applications/*.app | head`，再决定是否固化。本条不覆盖"哪些第三方文本查看器好用"（会话里没有实测证据）。

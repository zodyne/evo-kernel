---
id: macos-login-item-removal-needs-gui-ax-not-sfltool
type: playbook
status: validated
scope: global
domain: macos
tags: [macos, login-item, sfltool, btm, accessibility, uninstall]
triggers:
  - "要移除某个 macOS 应用的『登录时打开 / 后台项』，先想找一条 CLI 命令直接删掉"
  - "sfltool 的子命令只有 csinfo、dumpbtm、archive、clear、resetbtm、resetlist、list、list-info，没有 remove/delete（失败信号：想用 CLI 删单个登录项）"
  - "sfltool resetbtm 打印 Successfully reset All approval status for <bundle id>，想据此说登录项已移除"
  - "删了 /Applications/<App>.app，System Settings 的 Login Items & Extensions 里那条记录还在"
  - "用 System Events / AX 遍历登录项面板只拿到 AXGroup / AXToolbar，找不到那一行的删除按钮（失败信号）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25969-8c8e-7638-b41f-3f63ccd48fcd
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [launchd-agent-retire-bootout-archive-remove-plist]
---
macOS 15 上**没有 CLI 能删掉单个登录项/后台项（BTM 记录）**：`sfltool` 只提供 `dumpbtm`（枚举）与 `resetbtm`（重置审批状态，输出 `Successfully reset All approval status for <bundle id>`，**不等于删除条目**）；条目必须走 System Settings → Login Items & Extensions 面板删除，可脚本化的路径是**用 AX API 点那一行的按钮**。

**可跑的步骤（本会话实测）**
1. 枚举：`sfltool dumpbtm 2>&1 | awk 'BEGIN{RS="\n[[:space:]]*\n"; ORS="\n\n"} tolower($0) ~ /<bundle id>|<App>\.app/ {print}'` → 命中带 `#24: UUID: ...` 的记录块，说明条目确实注册在 BTM。
2. 打开面板（不抢焦点）：`open -g 'x-apple.systempreferences:com.apple.LoginItems-Settings.extension'` → 窗口标题为 `["Login Items & Extensions"]`。
3. 定位行：从 AX 树 `window → AXGroup…(s) → AXScrollArea → 行内 button`（本会话里行内按钮是 `button 3`，同级还有 `["Item",…]` / `["Kind",…]` 这类表头）——**不要指望顶层拿到一个 AXButton，列表在 AXScrollArea 里**。用 `swift -e 'import ApplicationServices … AXUIElementCopyAttributeValue …'` 遍历即可，前提是调用进程已有辅助功能授权。
4. 点掉按钮 → 脚本输出 `Removed NotchBlack from Open at Login`。
5. 收尾验收：再跑一次 `dumpbtm` 的块过滤，输出 `No NotchBlack login/background records` 才算完。

**边界**
- `resetbtm` 只重置审批状态：`Successfully reset All approval status for …` 这句不能当"已删除"的凭据。
- AX 点击比坐标点击稳（不依赖窗口位置），但同样依赖面板真的打开：先按窗口标题确认面板在位再遍历。
- 与 `launchd-agent-retire-bootout-archive-remove-plist` 的分工：那条走 `launchctl bootout` + 删 `~/Library/LaunchAgents/*.plist`，管的是 **LaunchAgent**；登录项/BTM 记录不走 launchctl，删 plist 也不会消失。

**证据**（均出自本会话切片的「命令 ↔ 结果」段）：`sfltool` 的 usage 行、`#24: UUID: F46FF7C1-…` 记录块、AX 面板标题与 `button 3` 遍历输出、`Removed NotchBlack from Open at Login`、以及最后的 `No NotchBlack login/background records`。

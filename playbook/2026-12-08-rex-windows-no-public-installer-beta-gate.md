---
id: rex-windows-no-public-installer-beta-gate
type: lesson
status: validated
scope: global
domain: doc-fetching
tags: [rex, windows, install, beta, discord, winget, download]
triggers:
  - "想给 Windows 机器装 Rex Server，去官网/文档找 msi / zip / winget 链接"
  - "winget.superlogical.com 或 /rex/downloads 返回 404（失败信号）"
  - "文档写 Windows server 对测试者开放，但整站翻不到任何安装包地址"
  - "打算用 strings / Info.plist / Sparkle 缓存里挖出 Rex 的下载 URL"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23433-b91c-7591-9f39-a6accae09a02
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [rex-ssh-transport-needs-remote-rex, rex-docs-llms-full-txt-and-md-suffix, rex-cli-no-version-flag]
---

# 截至 2026-12，Rex 的 Windows 端没有公开安装包：发行走 Discord beta 报名，站上/howto 全是 404

## 主张

Rex 处在 beta 准入期：Windows server 的二进制**没有公开下载通道**。可核对的判据是三连空——`winget.superlogical.com`、`www.superlogical.com/rex/downloads`、`dl.superlogical.com` 全部 `404`；`blob.superlogical.com/public/changelog` 只有 15 字节的 `Blob not found`；文档只写"应用对报名的测试者开放，见 Discord"，官网首页写 `Rex is now in beta` + `Join waitlist`。所以"给这台 Windows 机装 Rex"在当前阶段不是找链接的问题，而是**先拿到 beta 准入**；在那之前继续挖 URL 是纯浪费。

## 为什么

beta 产品的分发面通常挂在私有/登录后的渠道，站点只留 waitlist 表单（本次首页只有 `id="email-signup"` / `id="mailing-list"` 这类表单锚点，没有 form action、没有 API 端点）。`llms-full.txt` 里讲 Windows 安装的那几段只描述"装完之后怎么配服务/开机启动"，不提从哪里取包——这本身就是"包不在公开面"的强信号，但容易被读成"文档不全，再找找"。

## 证据（切片命令 ↔ 结果）

- `for u in https://winget.superlogical.com https://www.superlogical.com/rex/winget https://www.superlogical.com/rex/downloads https://dl.superlogical.com; do curl -sIL …`
  → `404 text/plain; charset=utf-8`（逐条）。
- `curl -sIL https://blob.superlogical.com/public/changelog` → 307 重定向；落地取回 `15 rex-changelog.txt`，内容 `Blob not found`。
- `curl https://www.superlogical.com/rex/docs/windows/installation.md` → 正文写 `account. You can configure the Rex server to start at boot or at sign-in…`，安装来源一句不提；`…/reference/mac-actions.md` 里 `Open Onboarding Session…` 是 macOS 客户端动作，也没有下载入口。
- `curl https://www.superlogical.com/ -o home.html` → `Rex is now in beta.` / `Join waitlist`；`rg -o 'action=|https://[^"]*form[^"]*'` 无 form action。
- 文档原文：`applications are available to testers who enroll. See Discord for enrollment`（`beta/community-mcp.md` 一带）。
- 反面对照（说明"本站文档确实给得出具体地址"时会怎么写）：`windows/installation.md` 给的是 `administrators_authorized_keys` 这类可执行片段，不是下载链接。

## 边界 / 反例

- 时间敏感：本条只对 `rex 0.1.0-preview.25`（built 2026-11-25）/ 站点 2026-12 的状态成立；GA 后 winget/公开 msi 很可能出现，届时先重跑上面三条 404 探针再采信本条。
- 登录侧有同一道闸门：会话末条 assistant 在解释 `Your Discord account is not a member of the required server.`——把它读成"你的 Discord 账号不在 Rex beta 服务器里"，**不是**"Windows server 需要单独申请"（该文本来自用户侧报错，本切片无对应命令，故不作命令级证据）。
- 公众号式的"测试者报名"信息只在文档正文里，别指望 `llms-full.txt` 的安装章节给链接；找不到包不等于漏看了某页。

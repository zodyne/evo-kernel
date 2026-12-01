---
id: macos-soffice-not-on-path-use-app-bundle
type: fact
status: validated
scope: global
domain: macos
tags: [macos, libreoffice, soffice, path, pptx, fontconfig]
triggers:
  - "macOS 脚本里调 soffice 报 command not found"
  - "装了 LibreOffice.app 但 which soffice 找不到（失败信号）"
  - "pptx 转图片/PDF、skill 校验脚本需要 soffice"
  - "要在 macOS 上固定 soffice 的调用路径而不是靠 PATH"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a0a7b714-6ca2-4a03-9138-47e68ff09c08
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
---

# macOS：装了 LibreOffice.app 也不会有 soffice 在 PATH，要用 App bundle 内路径

## 主张

macOS 上即使装了 LibreOffice.app，`soffice` 也不在 PATH：本次 `which python3 pip3 node soffice pdftoppm` 的输出里 python3/pip3/node 都命中，`soffice` 是 `not foun…`（截断）；给 PATH 加上 App bundle 目录后用 `/Applications/LibreOffice.app/Contents/MacOS/soffice` 调用成功（输出 `Fontconfig warning: adding <cachedir>/usr/local/var/cache/fontcon…`，随后 PPT 转图/校验流程继续跑）。

## 证据（本会话命令 ↔ 结果）

- `which python3 pip3 node soffice pdftoppm 2>&1; …` → `/opt/homebrew/opt/python@3.14/bin/python3 /opt/homebrew/opt/python@3.14/bin/pip3 /opt/homebrew/bin/node soffice not foun…`。
- `export PATH="/Applications/Libr…`（pptx skill 环境下）→ `/Applications/LibreOffice.app/Contents/MacOS/soffice Fontconfig warning: adding <cachedir>/usr/local/var/cache/fontcon…`。

## 边界 / 反例

- 本条只记录本机观测：`soffice` 不在默认 PATH；未展示「没装 LibreOffice」时的行为，也没有展示将路径固化进 shell rc 的验证。
- 同一会话里另有一次 skill 调起的 soffice 输出 Python traceback，随后查看的 skill 脚本自述是 `Helper for running LibreOffice (soffice) in environments where AF_UNIX sockets may be blocked (e.g., sandboxed VMs)`；切片未展示「改用该 helper 后成功」的完整因果，若在沙箱中遇到 socket 类失败，可优先看这个 helper，但别把本条当它的证据。

## 失败信号（未来命中即该想起本条）

- `soffice: command not found`，但机器上确实有 `/Applications/LibreOffice.app`。
- 依赖 PATH 的转换/校验脚本只在某些终端里能跑（登录 shell 与脚本环境 PATH 不一致）。

---
id: brew-cask-timeout-not-installed
type: lesson
status: validated
scope: global
domain: macos
tags: [homebrew, cask, libreoffice, timeout, install-verify]
triggers:
  - "brew install --cask 拉大体积 app（LibreOffice 等）时报 Command timed out after 600 seconds"
  - "cask 安装命令超时后，准备直接调用 /Applications/<App>.app/Contents/MacOS/<bin>"
  - "要确认某个 .app 是真装好了，而不是只看 brew 有没有报错"
  - "需要 soffice 做 pptx/pdf 转换，但不确定 LibreOffice 装到了哪一步（失败信号：test -x 返回非 0）"
  - "安装命令被超时打断，犹豫该重跑安装还是换渲染/转换方案"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f32-5018-72e5-a4dc-80e5550205bd
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [macos-soffice-not-on-path-use-app-bundle, homebrew-ghcr-bottle-unreachable-cn]
---

# `brew install --cask` 被 600s 超时打断 ≠ 装好了：先 `test -x` 看 app bundle 里的二进制

## 主张

`brew install --cask` 在下载阶段被单命令超时打断时，app 并没有装完。超时之后必须用 `test -x /Applications/<App>.app/Contents/MacOS/<bin>`（或等价检查）确认 bundle 内二进制是否存在，再决定续装还是换方案；不要因为「命令跑过」就直接调用该二进制，也不要因为「超时」就断定包坏了/装不上。

## 为什么

超时只截断了等待，安装进度条之后的 `&& /Applications/.../soffice` 根本没机会执行；`brew` 的 exit code 也被工具超时覆盖，看输出无法区分「装好但启动慢」与「压根没下完」。本会话里 600s 超时发生在 `==> Fetching downloads for: libreoffice`，随后独立检查直接得到 `No executable at /Applications/LibreOffice.app/Contents/MacOS/soffice`——证明安装未完成，而不是 soffice 调不通。

## 证据（切片命令 ↔ 结果，逐字）

- `HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 brew install --cask libreoffice && /Applications/LibreOffice.app/Contents/MacOS/soffice --head…` → `✗ ==> Fetching downloads for: libreoffice   Command timed out after 600 seconds`。
- `if [ -x /Applications/LibreOffice.app/Contents/MacOS/soffice ]; then /Applications/LibreOffice.app/Contents/MacOS/soffice --headless --version; else p…` → `No executable at /Applications/LibreOffice.app/Contents/MacOS/soffice`。

## 边界 / 反例

- 只有一次观测；切片没展示重跑安装或改走其它转换路径后的结果，所以本条不主张「LibreOffice 在此机器上装不上」，只主张「超时后必须先验证二进制存在」。
- 600s 是执行器对单条命令的上限，不是 brew 自身的超时行为；换执行器/放宽超时后同一命令可能正常完成，这不算反例。
- 与本条易混淆的是 `homebrew-ghcr-bottle-unreachable-cn`（bottle 源不可达、速度极低）与 `macos-soffice-not-on-path-use-app-bundle`（已装但不在 PATH）；本条讲的是「装没装成」这一前置判定。

## 失败信号（未来命中即该想起本条）

- `Command timed out after N seconds` 前后一行的最后动作是 `Fetching downloads` / `Downloading`。
- 超时后调用 app bundle 内二进制报 `No such file or directory`，却误判为软件本身缺陷。

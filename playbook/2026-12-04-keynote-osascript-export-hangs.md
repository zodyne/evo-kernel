---
id: keynote-osascript-export-hangs
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [keynote, osascript, applescript, pptx, 导出, 超时]
triggers:
  - "想用 osascript 驱动 Keynote 打开 pptx 并导出 PDF，做成自动化转换"
  - "osascript 调 Keynote 十五秒内没有任何输出、命令被超时杀掉"
  - "Keynote 报 execution error: Can't make missing value into type alias"
  - "macOS 上没有 PowerPoint，想找一个能脚本化的 pptx→PDF 转换器"
  - "把 GUI 应用（Keynote / Quick Look）放进带超时的批处理流程"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239ca-ce74-75ce-8eef-5d181559f30f
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [qlmanage-epub-thumbnail-hangs, macos-soffice-not-on-path-use-app-bundle]
---

# 别把 Keynote 当无头 pptx 转换器：osascript 打开/导出实测 15s 超时 + Can't make missing value

## 主张

在非交互、带超时的脚本里，`osascript` 驱动 Keynote 打不开也导不出 pptx：一次 `osascript - <file.pptx>`（`tell application` 内 `POSIX file ... as alias` + 导出 PDF）直接吃满预算，输出 `✗ Command timed out after 15 seconds`；另一次同一套流程在 AppleScript 侧就报 `390:416: execution error: Keynote got an error: Can't make missin…`。要脚本化地把 pptx 转成 PDF/图，不要排 Keynote 这条路。

## 证据（切片命令 ↔ 结果）

- 超时：`osascript - "$PWD/.ppt-review.NiBv1D/baseline.pptx" <<'APPLESCRIPT' on run argv / set pptFile to POSIX file (item 1 of argv) as alias / tell applicati…` → `✗ Command timed out after 15 seconds`。
- 报错：`scratch=$(mktemp -d "$PWD/.ppt-review.XXXXXX") && cp -p 'Natalie_I_Can_Help_Speech.pptx' "$scratch/baseline.pptx" …` → `✗ Scratch: /Users/zodyne/Desktop/糖糖比赛/.ppt-review.NiBv1D 390:416: execution error: Keynote got an error: Can’t make missin…`。
- 探测本身能连上 Keynote，但拿不到有用信息：`osascript <<'APPLESCRIPT' tell application id "com.apple.iWork.Keynote" return {name of every document, name of every window} …` 的返回里没有文档名，随后一条 `open -g -a /Applications/Keynote.app … && osascript - …` 只回了空行。
- 前置探测是花过成本的：`ls -l /usr/bin/sdef /Applications/Keynote.app/Contents/Resources/Keynote.sdef; ps -axo comm | rg -i 'Keynote|...'` → sdef 80924 B 存在，但进程列表里没有 Keynote 在跑。

## 为什么

AppleScript 的 `alias` 解析和文档打开都发生在 GUI 应用的主线程里，首次打开 21MB 的 pptx 还要走导入器；超时预算（本次 15s）先到，命令被杀，于是脚本里表现为「静默挂住 + 什么都没产出」。而 `Can't make missing value into type alias` 说明那条路径的 `alias` 解析拿到的不是文件对象——这类错误在无人值守会话里更难复现和定位。

## 边界 / 反例

- 15 秒可能对 21MB 的 pptx 本来就太短：本条**不主张 Keynote 打不开这个文件**，只主张「不要把 Keynote 排进带超时的自动化链路」。
- 反例方向：若有人坐在机器前手动点，Keynote 导出通常是可行的；本条只覆盖脚本/无人值守场景。
- 本次也没能证明 Keynote 有 GUI 会话可用（`ls` 到了 sdef，但过程序列表里没有 Keynote 常驻），失败归因在此无法进一步拆开。

## 失败信号

- `osascript` 对 Keynote 的命令长时间无输出，外层 timeout 先触发。
- AppleScript 报 `Can't make missing value into type alias` / `Can't make missing value`。
- 脚本跑完「成功」但目标 PDF 不存在或 0 字节。

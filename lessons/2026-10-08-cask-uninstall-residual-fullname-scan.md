---
id: cask-uninstall-residual-fullname-scan
type: lesson
status: candidate
scope: global
domain: macos-cleanup
tags: [macos, homebrew, cask, uninstall, residual, cleanup, scan]
triggers:
  - "用 brew uninstall --cask --zap 卸载 macOS 应用后，要确认本机是否还有残留文件"
  - "按固定路径（PATH、~/.config、~/Library/Preferences 等）逐点核对没发现问题，准备在报告里写『已清理干净』（失败信号：全程没有做过一次以应用名为目标的扫描）"
  - "用户要求把某个应用从本机彻底移除（『本机不需要它了』）"
  - "在非标准位置发现应用痕迹：旧仓库目录、Downloads 里的图标、CrashReporter 元数据、Colors 配色（失败信号：前几轮按固定路径检查都漏掉）"
  - "卸载收尾要统计『还剩 N 处残留 / 已删除 N 处』时"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11926-4035-7778-b6fb-8e161d4bc6f7
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [scope-creep-criterion-promotion-question-substitution, cleanup-untracked-via-trash-not-rm]
---

# 卸载 macOS 应用：固定路径核对会漏残留，收尾必须补一轮全机名称扫描

**主张**：`brew uninstall --cask <app> --zap` 之后，逐点核对常用路径（PATH、brew、`~/.config`、`~/Library/Preferences`、`~/Library/Application Support` 等）并不能证明"无残留"；再补一轮以应用名/包 id 为目标的全机名称扫描，本次一轮就翻出 6 处先前按固定路径检查漏掉的残留。

**为什么**：固定路径清单只覆盖"应用应该在哪里"，但残留常由别的来源产生——用户历史上把仓库/图标放进了 Documents、Downloads，系统把崩溃元数据写进 CrashReporter，Homebrew 缓存按包名落盘，配色文件在 `~/Library/Colors`。以名称为目标的扫描不依赖对路径的预判。

**证据（本会话命令 ↔ 结果）**：
- 前半程已按固定路径核对：`which -a emacs`、`brew list --cask`、`ls -ld ~/.emacs* ~/.config/emacs ~/.config/doom`、`ls -ld ~/Library/Application\ Support/Emacs ~/Library/Preferences/org.gnu.Emacs.plist ...` 等；输出显示 PATH 与常规配置目录已处理，但覆盖不到 Documents/Downloads/Colors 等位置。
- 末条 assistant 明说：「删备份后我又做了一轮**全机名称扫描**，翻出 6 处先前按固定路径检查时漏掉的残留」，并附逐项表格。
- 对应的发现 ↔ 删除命令与回显：`rm -rf ~/Documents/04_工作备份/Repository/emacs.git`、`rm -f ~/Downloads/Emacs.icns`、`rm -f ~/Library/Application\ Support/CrashReporter/...`（崩溃元数据），核对输出 `已删除: .../emacs.git`、`已删除: .../Emacs.icns`；最后一轮还翻出 `~/Library/Caches/Homebrew/Cask/emacs-app--31.1.dmg`（符号链接）与 `~/Library/Colors/Emacs.clr`。

**边界/反例**：扫描目标必须限定为待清理对象的名字（本次 emacs / Emacs / org.gnu.Emacs），不是遍历无关目录去"找垃圾"——后者是另一个任务、需单独授权（见 `scope-creep-criterion-promotion-question-substitution`）。本条目只保证补扫描能发现更多残留，不保证清零：可再生系统文件（.DS_Store 一类）不在此列。

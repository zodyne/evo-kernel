---
id: brew-zap-residue-lies-in-trash
type: lesson
status: candidate
scope: global
domain: macos-cleanup
tags: [macos, homebrew, cask, zap, uninstall, trash, plist]
triggers:
  - "brew uninstall --cask --zap 卸载后，在 ~/Library/Preferences 等常规位置找不到该应用的配置，准备判定『配置已清除』"
  - "用户要求卸载后不留下任何配置/数据"
  - "要解释应用卸载后配置文件为什么还占着磁盘，或在废纸篓里翻卸载残留（失败信号：ls ~/.Trash 里出现 org.<vendor>.<App>.plist 这类文件）"
  - "卸载收尾统计废纸篓条目数/占用，准备一并清理"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11926-4035-7778-b6fb-8e161d4bc6f7
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [cleanup-untracked-via-trash-not-rm, cask-uninstall-residual-fullname-scan]
---

# brew cask 卸载的残留可能躺在 ~/.Trash 里：核对清单必须包含废纸篓

**主张**：cask 卸载的关联文件不保证被永久删除——本次 `brew uninstall --cask emacs-app --zap` 之后，`org.gnu.Emacs.plist` 实际出现在 `~/.Trash` 里（mtime 仍是 3 月写入时间），只有再手动 `rm -f ~/.Trash/org.gnu.Emacs.plist` 才真正归零。卸载后的残留核对若只查 Library 各目录，会得出错误的"无残留"结论。

**为什么**：对用户级文件，删除动作可能采用"移入废纸篓"而非销毁；废纸篓是残留的第二存放点，也是磁盘占用的延续。检查"文件应该在的地方"（Preferences/Caches）与检查"被删除文件最后停留的地方"（Trash）是两件事。

**证据（本会话命令 ↔ 结果）**：
- 卸载命令输出：`==> Backing up App 'Emacs.app' to '/opt/homebrew/Caskroom/emacs-app/31.1/Emacs.app'`（cask zap 过程）。
- `ls -la ~/.Trash | rg -i 'emacs|org.gnu'` → `-rw-------@ ... Mar 9 2026 org.gnu.Emacs.plist`，命令标题标注「废纸篓里的残留（brew zap 放进去的）」。
- `rm -f "$HOME/.Trash/org.gnu.Emacs.plist"` → 核对输出 `已删除: ~/Trash/org.gnu.Emacs.plist`；`废纸篓剩余条目数: 32（删除前 33）`。

**边界/反例**：本会话只直接证实 emacs-app 这一个 cask 的 plist 落在废纸篓，不能反推"所有 cask 的 zap 文件都走废纸篓"；核对时把 `~/.Trash` 加进清单即可，不必假设机制。另一方面，若目标是保留可恢复性，"移入废纸篓"本身是优点（见 `cleanup-untracked-via-trash-not-rm`）；此处要防的是在"彻底清理"任务里把它漏掉。

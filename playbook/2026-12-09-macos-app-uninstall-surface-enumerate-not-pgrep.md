---
id: macos-app-uninstall-surface-enumerate-not-pgrep
type: lesson
status: validated
scope: global
domain: macos
tags: [macos, uninstall, pkill, preferences, btm, app-bundle]
triggers:
  - "要卸载一个不是用 brew/installer 装的 macOS app（直接拷 .app 或从本地仓库构建产物装的）"
  - "pgrep -xl <App> 没有输出，准备据此说『它已经不在了 / 已经清干净』"
  - "用户要求『彻底移除，别留配置』，需要先列出散落在哪几处，再动手删"
  - "仓库里还有构建产物副本（build.sh 产出的 .app / bundle），不确定算不算卸载范围（失败信号：只删了 /Applications 那一份）"
  - "卸载后发现它自写的设置键里有一项指向应用生成的文件（如壁纸、导出目录）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25969-8c8e-7638-b41f-3f63ccd48fcd
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [cask-uninstall-residual-fullname-scan, brew-zap-residue-lies-in-trash, launchd-agent-retire-bootout-archive-remove-plist]
---
**进程不在 ≠ 已卸载。** 从本地仓库构建、直接拷贝安装的 macOS app，卸载面至少四处，必须逐处枚举后再删：① 仓库里的构建副本（`git rev-parse --show-toplevel` + `rg --files` 定位）；② `/Applications` 与 `~/Applications` 下的 bundle（两个目录都要 `test -d`，别只查前者）；③ prefs domain（`UserDefaults.standard.persistentDomain(forName: "<bundle id>")` 打出真实键名，本机实测键为 `cornerRadius/enabled/fadeFullScreen/hideIcons/hideMenus/notchMode/originals`）；④ 登录项 / 后台项（`sfltool dumpbtm` 有记录）。

**证据链（同一会话）**：
- 盘点时 `pgrep -xl NotchBlack` **无输出**，但紧接着的路径检查打印 `drwxr-xr-x@ 3 zodyne staff 96 … /Applications/NotchBlack.app`——进程清单为空而 bundle 仍在，这条对照就是"pgrep 空不能当已卸载"的硬证据。
- prefs 键是通过 `persistentDomain(forName:)` 打的，不是猜 `defaults read`；键里 `originals` 这类名字说明配置里还存着应用自己管理的文件路径（本会话收尾把应用设置与生成的文件一并删了）。
- 删除脚本用 `set -euo pipefail` + `[[ "$repo" == '/Users/zodyne/Dev/NotchBlack' ]]` 断言工作目录，输出 `Permanently deleted: /Applications/NotchBlack.app …`；**永久删除而不是 `mv ~/.Trash`**，否则残留会以废纸篓形式回来（见 related 的 brew-zap 残留在废纸篓）。

**边界**：本条只管"删哪里"；"登录项怎么真删"见 `macos-login-item-removal-needs-gui-ax-not-sfltool`，"怎么判读 dumpbtm"见 `sfltool-dumpbtm-filter-blocks-not-context-lines`。隐私授权（TCC）属于另一条通道，本会话只在收尾陈述里提到清过，切片里没有对应命令输出，故不列为可复现步骤。

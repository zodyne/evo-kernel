---
id: macos-case-insensitive-path-same-inode
type: lesson
status: candidate
scope: global
domain: filesystem
tags: [macos, apfs, case-insensitive, inode, path-identity]
triggers:
  - "macOS 上同时看到 /path/Repo 与 /path/repo，想判断它们是同一目录还是两份副本"
  - "mkdir 一个只差大小写的新目录失败，或 pwd 显示的大小写与输入不一致（失败信号）"
  - "准备按路径字符串判断两个目录是否同一个仓库/同一份数据，先要用 inode 核对"
  - "仓库/数据目录只改大小写后 mv 或 git status 行为异常，怀疑文件系统没区分"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd8eaae9-6e4c-46f2-bd90-40ab490ef27c
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [cross-session-sibling-clone-identity-check]
---

# macOS 默认大小写不敏感：不同大小写的路径可能是同一个 inode

**主张**：macOS 默认 APFS 卷大小写不敏感，`/Users/.../SPC865` 与 `/Users/.../spc865` 可能指向同一个目录；判断两个路径是不是同一份副本，不能看 `pwd`/`ls` 的字符串，要看 `stat -f '%d:%i'` 的 device:inode 是否相同。

**为什么**：大小写不敏感的文件系统会把不同大小写解析到同一个目录项，`pwd` 可能保留你输入的大小写，`ls` 也照常列出内容，看起来像“另一个新目录”。如果据此认为已经创建/切换到一个独立目录，后续的文件修改、数据统计、git 操作都会落在同一个仓库上，结论和实际不符。

**证据（本会话命令 ↔ 结果）**
- `pwd` → `/Users/zodyne/Dev/spc865`；同一批 SPC865 数据也在 `/Users/zodyne/Dev/SPC865` 路径下被引用。
- `stat -f '%d:%i %N' /Users/zodyne/Dev/SPC865 /Users/zodyne/Dev/spc865` → 两行都是 `16777230:19601486`（同一个 device:inode）。
- `ls -la /Users/zodyne/Dev/spc865` 看到与 `SPC865` 相同的 `data` 软链和批次目录内容（切片里的 “new dir” 实际不是新目录）。

**边界 / 反例**
- 只在大小写不敏感的卷上成立（macOS APFS 默认；Linux ext4 或显式 case-sensitive 的 APFS 上两个路径会是不同目录）。
- 文件硬链接也会共享 inode，但本条针对目录：目录 inode 相同即可判定为同一目录。
- `realpath` 可能保留输入的大小写，不能单独作为“路径不同”的证据；用 `stat` 比对 device:inode 更直接。

**失败信号**
- `mkdir` 一个只差大小写的新目录失败，或创建后 `ls` 里出现的是已有内容。
- `pwd` 显示的大小写与刚 `cd` 的路径不一致，但文件操作却正常。
- 两个“不同”路径的 `git status` / 数据文件数完全一样。

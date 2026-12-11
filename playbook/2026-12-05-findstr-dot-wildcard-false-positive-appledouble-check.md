---
id: findstr-dot-wildcard-false-positive-appledouble-check
type: lesson
status: validated
scope: global
domain: windows-remote
tags: [findstr, regex, cmd, appledouble, verification, macos]
triggers:
  - "Windows 上删完 `._*` 后用 `dir /b /s | findstr /i \"._\"` 复查，仍列出一堆正常文件（失败信号：以为 AppleDouble 没删干净）"
  - "把 `.` 当字面量写进 findstr 模式"
  - "要确认 macOS 传来的目录树里没有 ._ 伴生文件"
  - "findstr 过滤路径清单几乎全命中，怀疑模式写错"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [macos-tar-copyfile-disable-appledouble, cmd-exe-pipe-breaks-powershell-command-over-ssh]
---

# `findstr` 默认按正则解释：`"._"` 会命中任何「任意字符+下划线」，不能用来复查 AppleDouble 残留

## 主张

`findstr /i "._"` 里的 `.` 是正则的任意字符，不是字面点。`dir /b /s` 输出完整路径，`export_templates` 这类含 `_` 的正常路径会全部命中；于是 `del /s /q ._*` 之后仍看到一屏"残留"，其实 `._*` 已经清干净。复查要用按文件名前缀的字面判定（本次 `pathlib.Path.name.startswith('._')` 返回 `[]`），不要用 `findstr "._"`。

## 为什么

`findstr` 默认把搜索串当正则（本次未验证 `/L` 字面量开关），`._` 等价于"任意单字符后跟一个下划线"。`dir /b /s` 的每一行都含盘符、目录和文件名，路径里带 `_` 的概率极高（`export_templates` 就含 `t_`），所以几乎全命中。误读的代价是继续删、继续重传、怀疑 macOS tar——而实际文件已经没了，字面前缀检查返回的是 `[]`。

## 证据（切片命令 ↔ 结果，逐字）

- 删除 + 复查：`R=replay-r21-20261205-1141 && ssh afm761-win "cd /d C:\Users\lycan\Desktop\$R && del /s /q ._* 2>nul & dir /b /s | findstr /i \"._\" & echo CLEAN_…"` → `C:\Users\lycan\Desktop\replay-r21-20261205-1141\tools\export_templates\awr2x44p\makefile C:\Users\lycan\Desktop\replay-r…`（列出的都是正常源码路径）。
- 字面前缀复查：`R=… && ssh afm761-win "… C:\Python314\python.exe -c \"import pathlib;print([str(p) for p…"` → `[]`（没有任何 `._` 开头的文件）。
- 清理结果被下游接受：同一目录下 `… verify_host_sources …` → `OK`。

## 边界 / 反例

- 本条只证明 `findstr /i "._"` 这种写法不可靠；`findstr /l /c:"._"` 之类的字面量写法本次**没有验证**，别当成已证结论。
- 本例删除动作用的是 cmd 通配 `del /s /q ._*`；`._*` 本身才是"点+下划线前缀"的字面语义，`findstr` 的 `.` 与它不是一回事。
- 要 grep 路径里的 `._`，先拆出文件名再按前缀判断，或改用 Python / PowerShell 的字面匹配；不要把正则模式直接套在完整路径上。

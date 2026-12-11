---
id: windows-powershell-getcontent-utf8-mojibake
type: lesson
status: validated
scope: global
domain: windows-remote
tags: [powershell, get-content, encoding, gbk, utf-8, 乱码]
triggers:
  - "从 Windows 远端 dump UTF-8 中文文件，得到「涓婄綉」这类乱码（失败信号）"
  - "PowerShell 脚本开头已经设了 [Console]::OutputEncoding=UTF8，文件内容还是乱码"
  - "经 SSH 读 Windows 上的中文 README / 日志 / 配置，要判断乱码发生在读取侧还是输出侧"
  - "决定 PowerShell 读中文文本文件该给 Get-Content 传什么编码"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3ce6c19e-95ee-464a-a74f-e64b07b58eb1
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [cmd-builtin-stdout-gbk-mojibake-not-corruption]
---

# `[Console]::OutputEncoding=UTF8` 治不了 `Get-Content` 的 UTF-8 中文乱码

**主张**：Windows 自带 PowerShell 下 `Get-Content` 默认按本地 ANSI 代码页（中文系统为 GBK）解码文件字节，读 UTF-8 中文文件会输出 `涓婄綉` 式乱码；在脚本开头设置 `[Console]::OutputEncoding = [Text.Encoding]::UTF8` 只影响输出侧，无法修复它——读取侧要显式指定编码（`Get-Content -Encoding UTF8`）。

**为什么**：乱码发生在「文件字节 → 字符串」的解码步骤，`OutputEncoding` 只决定「字符串 → 终端字节」的编码。UTF-8 的中文多字节序列被按 GBK 两字节切分，就会得到 `涓婄綉闅ч亾` 这种典型模式；看到它可直接判定是读取侧 Unicode/ANSI 错配，不必先怀疑传输通道或远端文件本身坏了。

**证据（session 3ce6c19e，命令 ↔ 结果）**
- `/tmp/readmd.ps1` 首行即 `[Console]::OutputEncoding = [Text.Encoding]::UTF8`，随后遍历 dump `C:\Users\lycan\vm-internet-tunnel` 下的 README.md，输出为 `########## README.md ########## # VM 涓婄綉闅ч亾锛堢粡 <gitlab-host>锛? 鏈櫣鎷??`。
- 同一链路的另一处输出 `--- stderr --- ������̫����`（中文报错被 GBK 编码的字节流）印证两端默认代码页是 GBK。

**边界/反例**
- 切片只验证了失败侧：脚本设了 `OutputEncoding` 仍乱码；`Get-Content -Encoding UTF8` 的对照运行没在切片里出现，这一步是标准做法但未经本会话 A/B。
- 本条观察来自 Windows 自带的 PowerShell 行为；若对端换用 PowerShell 7+，默认编码不同，需在本机复验后再套用。

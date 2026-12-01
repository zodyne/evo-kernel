---
id: cmd-exe-pipe-breaks-powershell-command-over-ssh
type: lesson
status: validated
scope: global
domain: windows-remote
tags: [windows, ssh, cmd, powershell, quoting, findstr]
triggers:
  - "ssh 到 Windows 跑 powershell -NoProfile -Command '...'，报 'ERROR' 不是内部或外部命令（失败信号：单行脚本里含 | ）"
  - "要在远端 Windows 过滤日志，想用 Select-String -Pattern 'A|B' 这类交替正则，经 cmd.exe 执行"
  - "powershell -Command 的一行脚本里带管道（| Select-Object / | ConvertFrom-Json / | Select -First N）"
  - "远端 Windows 上没有 PowerShell 仍想按字面量过滤文本：换成 findstr /c:'<字面量>'"
  - "要经 ssh 给 Windows 跑稍复杂的 PowerShell（含管道/中文/引号），纠结落 .ps1 还是内联"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230c4-69ed-71a5-b3b8-8ce44fc93286
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [powershell-over-ssh-stdin-pipe, cmd-exe-set-quoted-value-trailing-space, windows-powershell-getcontent-utf8-mojibake]
---

# ssh→Windows 上把 `powershell -Command "…|…"` 内联时，`|` 先被 cmd.exe 吃掉：换成 `findstr /c:` 或把脚本落成 .ps1

## 主张（一句话）

ssh 落到 Windows 上的命令是由 **cmd.exe** 解析的，不是 bash/PowerShell；把含 `|` 的一行 PowerShell 内联进 `powershell -NoProfile -Command "..."` 时，cmd 会按 `|` 把这条字符串切成两段命令，`-Command` 收到的是被截断的半条（引号不配对），后半截被当成可执行文件名——本次报的就是 `'ERROR' 不是内部或外部命令`。判据不在 PowerShell 侧，而在 cmd 的切分上。

## 为什么

三层引号叠在一起：本地 shell 的单引号 → cmd.exe → PowerShell 的双引号 → 正则自己的引号。cmd.exe 只看得到第二层，`|` 一旦落在它认作「命令分隔」的位置就先执行了。因此报错文本里出现的是模式的后半段（`ERROR`）、而不是「语法错误」，容易顺着 PowerShell 语法去查，白绕一圈。同会话内另一条带 `| ConvertFrom-Json` 的一行脚本也解析失败（`所在位置 行:1 字符: 48`），是同一根因的另一种表现。

## 证据（切片命令 ↔ 结果）

- 失败：`ssh afm761-win 'cd /d C:\Users\lycan\Desktop\replay-20261201-165202 && powershell -NoProfile -Command "Select-String -Path t1d-flash.log -Pattern \"ST…'`
  → `'ERROR' <GBK 乱码串>`（解码即 `'ERROR' 不是内部或外部命令，也不是可运行的程序或批处理文件`）——被当成命令执行的是模式里 `|` 之后那半截。
- 失败：`… && powershell -NoProfile -Command "$c = Get-Content t1d-m1-db3\config.json -Raw | ConvertFrom-Json; $c.hel…'`
  → PowerShell 解析错 `所在位置 行:1 字符: 48`，上下文行显示 `… | ConvertFrom-Json; …` 被留在字符串外。
- 改法后成功：`… && findstr /c:"[STATUS]" t1d-flash.log` → `[STATUS] SUCCESS !!!` 共 4 行。
- 同一批里改走外部解释器也成功：`… && C:\Python314\python.exe -X utf8 -c "import json,os;p="t1d-m1-db3";c=json.load…"` → `cli ['cfarRangeThreshCfg -1 1 40 80 12.0 9.0 7.0 8.0 5.0 4.0'] pair 1 first 300 sidecar 9608f80…`。

## 边界 / 反例

- 只含 `|` 之外复杂度的短命令（`dir /b`、`type x.cfg`、`Get-Item x).Length`）内联完全可用；本次这些都是一次成功的。
- `findstr /c:"<字面量>"` 只做字面量匹配，没有交替/正则能力，替代不了 `-Pattern "A|B"`；需要正则时把脚本写成 .ps1 上传再执行（或走 stdin 管道），别硬拼内联。
- 报错是 GBK 字节流，在 UTF-8 终端上是乱码；看不懂报错时先按「解码后是什么中文」判断，不要当成编码 bug 处理。
- 上面第二例也可能是 `\"` 转义被 cmd 破坏所致，与 `|` 同属「多层引号」一类；归因时至少要能指出是层间转义还是 cmd 切分。
